import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../../features/contacts/data/datasources/contact_local_data_source.dart';
import '../../features/contacts/data/datasources/contact_remote_data_source.dart';

class SyncService {
  final ContactLocalDataSource localDataSource;
  final ContactRemoteDataSource remoteDataSource;
  final Connectivity connectivity;

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  bool _isSyncing = false;
  bool _disposed = false;

  SyncService({
    required this.localDataSource,
    required this.remoteDataSource,
    Connectivity? connectivity,
  }) : connectivity = connectivity ?? Connectivity();

  // Start automatic connectivity monitoring.
  Future<void> start() async {
    if (_subscription != null || _disposed) return;

    _subscription = connectivity.onConnectivityChanged.listen((results) {
      if (_hasConnection(results)) {
        syncPendingOperations();
      }
    });

    final currentStatus = await connectivity.checkConnectivity();

    if (_hasConnection(currentStatus)) {
      await syncPendingOperations();
    }
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  // Sync all pending operations.
  Future<void> syncPendingOperations() async {
    if (_isSyncing || _disposed) return;

    _isSyncing = true;

    try {
      final operations = await localDataSource.getPendingOperations();

      for (final operation in operations) {
        if (_disposed) break;

        final nextRetryAt = operation['next_retry_at'];

        // Check retry time.
        if (nextRetryAt != null) {
          final retryTime = DateTime.tryParse(nextRetryAt.toString());

          if (retryTime != null && retryTime.isAfter(DateTime.now())) {
            continue;
          }
        }

        final success = await _processOperation(operation);

        // Preserve queue order if an operation fails.
        if (!success) {
          break;
        }
      }
    } catch (e) {
      // Pending operations remain saved locally.
    } finally {
      _isSyncing = false;
    }
  }

  // Process one queue operation.
  Future<bool> _processOperation(Map<String, dynamic> operation) async {
    final String queueId = operation['id'].toString();

    final String contactId = operation['contact_id'].toString();

    final String type = operation['operation'].toString();

    try {
      final payload =
          jsonDecode(operation['payload'].toString()) as Map<String, dynamic>;

      switch (type) {
        case 'create':
          await _createContact(contactId, payload);
          break;

        case 'update':
          await _updateContact(contactId, payload);
          break;

        case 'delete':
          await _deleteContact(contactId);
          break;

        default:
          throw Exception('Unknown operation: $type');
      }

      await localDataSource.markOperationSynced(queueId);

      return true;
    } catch (e) {
      final int attempts = (operation['attempts'] as int? ?? 0) + 1;

      // Exponential backoff: 2, 4, 8, 16... up to 1 hour.
      final int seconds = (2 * (1 << (attempts - 1))).clamp(2, 3600);

      final DateTime nextRetry = DateTime.now().add(Duration(seconds: seconds));

      await localDataSource.markOperationFailed(
        queueId,
        e.toString(),
        attempts,
        nextRetry,
      );

      return false;
    }
  }

  // CREATE operation.
  Future<void> _createContact(
    String contactId,
    Map<String, dynamic> payload,
  ) async {
    final response = await remoteDataSource.createContact(payload);

    final serverIdValue = response['id'];

    if (serverIdValue == null) {
      throw Exception('Server did not return contact ID');
    }

    final int serverId = (serverIdValue as num).toInt();

    await localDataSource.updateServerId(contactId, serverId);
  }

  // UPDATE operation.
  Future<void> _updateContact(
    String contactId,
    Map<String, dynamic> payload,
  ) async {
    final contacts = await localDataSource.getAllContactsIncludingDeleted();

    final matchingContacts = contacts.where(
      (contact) => contact.id == contactId,
    );

    if (matchingContacts.isEmpty) {
      throw Exception('Contact not found: $contactId');
    }

    final contact = matchingContacts.first;

    if (contact.serverId == null) {
      throw Exception('Server ID missing for update');
    }

    await remoteDataSource.updateContact(contact.serverId!, payload);
  }

  // DELETE operation.
  Future<void> _deleteContact(String contactId) async {
    final contacts = await localDataSource.getAllContactsIncludingDeleted();

    final matchingContacts = contacts.where(
      (contact) => contact.id == contactId,
    );

    if (matchingContacts.isEmpty) {
      return;
    }

    final contact = matchingContacts.first;

    // Contact was created locally and has no server ID.
    if (contact.serverId == null) {
      return;
    }

    await remoteDataSource.deleteContact(contact.serverId!);
  }

  // Dispose connectivity listener.
  Future<void> dispose() async {
    _disposed = true;

    await _subscription?.cancel();

    _subscription = null;
  }
}
