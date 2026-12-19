import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:contacts_manager/features/contacts/data/datasources/contact_local_data_source.dart';
import 'package:contacts_manager/features/contacts/data/models/contact_model.dart';

void main() {
  late Database database;
  late ContactLocalDataSource localDataSource;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE contacts (
              id TEXT PRIMARY KEY,
              server_id INTEGER,
              first_name TEXT NOT NULL,
              last_name TEXT NOT NULL,
              email TEXT NOT NULL,
              phone TEXT NOT NULL,
              image TEXT,
              sync_status TEXT NOT NULL DEFAULT 'synced',
              is_deleted INTEGER NOT NULL DEFAULT 0,
              updated_at TEXT NOT NULL
            )
          ''');

          await db.execute('''
            CREATE TABLE sync_queue (
              id TEXT PRIMARY KEY,
              contact_id TEXT NOT NULL,
              operation TEXT NOT NULL,
              payload TEXT NOT NULL,
              status TEXT NOT NULL DEFAULT 'pending',
              attempts INTEGER NOT NULL DEFAULT 0,
              next_retry_at TEXT,
              last_error TEXT,
              created_at TEXT NOT NULL,
              FOREIGN KEY (contact_id)
                REFERENCES contacts(id)
                ON DELETE CASCADE
            )
          ''');
        },
      ),
    );

    localDataSource = ContactLocalDataSource(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  ContactModel makeContact({
    String id = 'contact-1',
    String firstName = 'Aryan',
    String lastName = 'Sharma',
    String email = 'aryan@example.com',
    String phone = '9876543210',
    int? serverId = 1,
    String syncStatus = 'synced',
    bool isDeleted = false,
  }) {
    return ContactModel(
      id: id,
      serverId: serverId,
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
      syncStatus: syncStatus,
      isDeleted: isDeleted,
      updatedAt: DateTime.now().toIso8601String(),
    );
  }

  test('insertContact and getAllContacts work', () async {
    final contact = makeContact();

    await localDataSource.insertContact(contact);

    final result = await localDataSource.getAllContacts();

    expect(result.length, 1);
    expect(result.first.id, 'contact-1');
    expect(result.first.firstName, 'Aryan');
  });

  test('getContactById returns the correct contact', () async {
    await localDataSource.insertContact(makeContact());

    final result = await localDataSource.getContactById('contact-1');

    expect(result, isNotNull);
    expect(result!.email, 'aryan@example.com');
  });

  test('getContactById returns null for unknown ID', () async {
    final result = await localDataSource.getContactById('unknown-id');

    expect(result, isNull);
  });

  test('searchContacts finds matching contacts', () async {
    await localDataSource.insertContact(makeContact());
    await localDataSource.insertContact(
      makeContact(
        id: 'contact-2',
        firstName: 'Rahul',
        email: 'rahul@example.com',
      ),
    );

    final result = await localDataSource.searchContacts('Aryan');

    expect(result.length, 1);
    expect(result.first.firstName, 'Aryan');
  });

  test('updateContact updates an existing contact', () async {
    await localDataSource.insertContact(makeContact());

    final updated = makeContact(
      firstName: 'Updated Aryan',
      email: 'updated@example.com',
    );

    await localDataSource.updateContact(updated);

    final result = await localDataSource.getContactById('contact-1');

    expect(result!.firstName, 'Updated Aryan');
    expect(result.email, 'updated@example.com');
  });

  test('deleteContact soft deletes a contact', () async {
    await localDataSource.insertContact(makeContact());

    await localDataSource.deleteContact('contact-1');

    final visibleContacts = await localDataSource.getAllContacts();

    final allContacts = await localDataSource.getAllContactsIncludingDeleted();

    expect(visibleContacts, isEmpty);
    expect(allContacts.length, 1);
    expect(allContacts.first.isDeleted, true);
    expect(allContacts.first.syncStatus, 'pending');
  });

  test('createContact inserts contact and sync queue operation', () async {
    await localDataSource.createContact(makeContact(syncStatus: 'pending'));

    final contacts = await localDataSource.getAllContacts();

    final operations = await localDataSource.getPendingOperations();

    expect(contacts.length, 1);
    expect(operations.length, 1);
    expect(operations.first['operation'], 'create');
    expect(operations.first['status'], 'pending');
  });

  test('saveUpdatedContact creates an update queue operation', () async {
    await localDataSource.insertContact(makeContact());

    await localDataSource.saveUpdatedContact(
      makeContact(firstName: 'Updated Aryan', syncStatus: 'pending'),
    );

    final operations = await localDataSource.getPendingOperations();

    expect(operations.length, 1);
    expect(operations.first['operation'], 'update');
  });

  test('markOperationSynced marks queue operation as synced', () async {
    await localDataSource.createContact(makeContact(syncStatus: 'pending'));

    final operations = await localDataSource.getPendingOperations();

    final queueId = operations.first['id'] as String;

    await localDataSource.markOperationSynced(queueId);

    final remaining = await localDataSource.getPendingOperations();

    final contact = await localDataSource.getContactById('contact-1');

    expect(remaining, isEmpty);
    expect(contact!.syncStatus, 'synced');
  });

  test('markOperationFailed stores error and retry information', () async {
    await localDataSource.createContact(makeContact(syncStatus: 'pending'));

    final operations = await localDataSource.getPendingOperations();

    final queueId = operations.first['id'] as String;
    final retryTime = DateTime.now().add(const Duration(seconds: 10));

    await localDataSource.markOperationFailed(
      queueId,
      'Network error',
      1,
      retryTime,
    );

    final allOperations = await localDataSource.getPendingOperations();

    final contact = await localDataSource.getContactById('contact-1');

    expect(allOperations.first['status'], 'failed');
    expect(allOperations.first['attempts'], 1);
    expect(allOperations.first['last_error'], 'Network error');
    expect(contact!.syncStatus, 'failed');
  });

  test('updateServerId updates the server ID', () async {
    await localDataSource.insertContact(makeContact(serverId: null));

    await localDataSource.updateServerId('contact-1', 101);

    final result = await localDataSource.getContactById('contact-1');

    expect(result!.serverId, 101);
  });
}
