import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/contact_model.dart';

class ContactLocalDataSource {
  final Database database;

  ContactLocalDataSource({required this.database});

  // 1. Insert contact
  Future<void> insertContact(ContactModel contact) async {
    await database.insert(
      'contacts',
      contact.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // 2. Get all contacts
  Future<List<ContactModel>> getAllContacts() async {
    final result = await database.query(
      'contacts',
      where: 'is_deleted = ?',
      whereArgs: [0],
      orderBy: 'first_name ASC',
    );

    return result.map(ContactModel.fromMap).toList();
  }

  // 3. Get contact by local ID
  Future<ContactModel?> getContactById(String id) async {
    final result = await database.query(
      'contacts',
      where: 'id = ? AND is_deleted = ?',
      whereArgs: [id, 0],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return ContactModel.fromMap(result.first);
  }

  // 4. Search contacts locally
  Future<List<ContactModel>> searchContacts(String query) async {
    final result = await database.query(
      'contacts',
      where: '''
        is_deleted = 0 AND (
          first_name LIKE ? OR
          last_name LIKE ? OR
          email LIKE ?
        )
      ''',
      whereArgs: ['%$query%', '%$query%', '%$query%'],
      orderBy: 'first_name ASC',
    );

    return result.map(ContactModel.fromMap).toList();
  }

  // 5. Update contact
  Future<void> updateContact(ContactModel contact) async {
    await database.update(
      'contacts',
      contact.toMap(),
      where: 'id = ?',
      whereArgs: [contact.id],
    );
  }

  // 6. Soft delete contact
  Future<void> deleteContact(String id) async {
    await database.update(
      'contacts',
      {
        'is_deleted': 1,
        'sync_status': 'pending',
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  // Add these methods inside ContactLocalDataSource.

  // Save API contacts without creating duplicates.
  Future<void> upsertRemoteContacts(List<ContactModel> contacts) async {
    await database.transaction((txn) async {
      for (final contact in contacts) {
        final existing = await txn.query(
          'contacts',
          where: 'server_id = ?',
          whereArgs: [contact.serverId],
          limit: 1,
        );

        if (existing.isNotEmpty) {
          final old = ContactModel.fromMap(existing.first);

          // Do not overwrite local unsynced changes.
          if (old.syncStatus != 'synced') continue;

          await txn.update(
            'contacts',
            contact.toMap()..['id'] = old.id,
            where: 'id = ?',
            whereArgs: [old.id],
          );
        } else {
          await txn.insert('contacts', contact.toMap());
        }
      }
    });
  }

  // Save a new contact and its sync operation atomically.
  Future<void> createContact(ContactModel contact) async {
    await database.transaction((txn) async {
      await txn.insert('contacts', contact.toMap());

      await txn.insert('sync_queue', {
        'id': const Uuid().v4(),
        'contact_id': contact.id,
        'operation': 'create',
        'payload': jsonEncode(contact.toMap()),
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  // Update contact and add sync operation.
  Future<void> saveUpdatedContact(ContactModel contact) async {
    await database.transaction((txn) async {
      await txn.update(
        'contacts',
        contact.toMap(),
        where: 'id = ?',
        whereArgs: [contact.id],
      );

      await txn.insert('sync_queue', {
        'id': const Uuid().v4(),
        'contact_id': contact.id,
        'operation': 'update',
        'payload': jsonEncode(contact.toMap()),
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<List<Map<String, dynamic>>> getPendingOperations() async {
    return database.query(
      'sync_queue',
      where: "status IN ('pending', 'failed')",
      orderBy: 'created_at ASC',
    );
  }

  Future<void> markOperationSynced(String queueId) async {
    await database.transaction((txn) async {
      final operation = await txn.query(
        'sync_queue',
        where: 'id = ?',
        whereArgs: [queueId],
        limit: 1,
      );

      if (operation.isEmpty) return;

      final contactId = operation.first['contact_id'] as String;

      await txn.update(
        'sync_queue',
        {'status': 'synced', 'last_error': null},
        where: 'id = ?',
        whereArgs: [queueId],
      );

      final remaining = await txn.query(
        'sync_queue',
        columns: ['id'],
        where: "contact_id = ? AND status != 'synced'",
        whereArgs: [contactId],
      );

      if (remaining.isEmpty) {
        await txn.update(
          'contacts',
          {'sync_status': 'synced'},
          where: 'id = ?',
          whereArgs: [contactId],
        );
      }
    });
  }

  Future<void> markOperationFailed(
    String queueId,
    String error,
    int attempts,
    DateTime nextRetry,
  ) async {
    await database.transaction((txn) async {
      final operation = await txn.query(
        'sync_queue',
        columns: ['contact_id'],
        where: 'id = ?',
        whereArgs: [queueId],
        limit: 1,
      );

      if (operation.isEmpty) return;

      final contactId = operation.first['contact_id'] as String;

      await txn.update(
        'sync_queue',
        {
          'status': 'failed',
          'attempts': attempts,
          'next_retry_at': nextRetry.toIso8601String(),
          'last_error': error,
        },
        where: 'id = ?',
        whereArgs: [queueId],
      );

      await txn.update(
        'contacts',
        {'sync_status': 'failed'},
        where: 'id = ?',
        whereArgs: [contactId],
      );
    });
  }

  Future<void> updateServerId(String contactId, int serverId) async {
    await database.update(
      'contacts',
      {'server_id': serverId},
      where: 'id = ?',
      whereArgs: [contactId],
    );
  }

  Future<List<ContactModel>> getAllContactsIncludingDeleted() async {
    final result = await database.query('contacts');
    return result.map(ContactModel.fromMap).toList();
  }

  Future<List<ContactModel>> getContactsPage({
    required int limit,
    required int offset,
  }) async {
    final result = await database.query(
      'contacts',
      where: 'is_deleted = ?',
      whereArgs: [0],
      orderBy: 'server_id ASC, first_name COLLATE NOCASE ASC',
      limit: limit,
      offset: offset,
    );

    return result.map((map) => ContactModel.fromMap(map)).toList();
  }
}
