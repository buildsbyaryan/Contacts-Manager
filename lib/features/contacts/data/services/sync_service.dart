import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../datasources/contact_local_data_source.dart';
import '../datasources/contact_remote_data_source.dart';

class SyncService {
  final ContactLocalDataSource local;
  final ContactRemoteDataSource remote;

  bool _isSyncing = false;

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  SyncService({required this.local, required this.remote});

  // Start automatic sync when internet becomes available.
  void startAutoSync() {
    // Sync existing pending operations on app startup.
    syncPendingOperations();

    _subscription ??= Connectivity().onConnectivityChanged.listen((results) {
      final isConnected = results.any(
        (result) => result != ConnectivityResult.none,
      );

      if (isConnected) {
        syncPendingOperations();
      }
    });
  }

  // Stop connectivity listener.
  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  // Main sync function.
  Future<void> syncPendingOperations() async {
    if (_isSyncing) return;

    _isSyncing = true;

    try {
      final operations = await local.getPendingOperations();

      for (final operation in operations) {
        final queueId = operation['id'] as String;

        try {
          // Check retry time.
          final retryAt = operation['next_retry_at'] as String?;

          if (retryAt != null &&
              DateTime.parse(retryAt).isAfter(DateTime.now())) {
            continue;
          }

          final contactId = operation['contact_id'] as String;

          final type = operation['operation'] as String;

          final payload =
              jsonDecode(operation['payload'] as String)
                  as Map<String, dynamic>;

          switch (type) {
            // CREATE
            case 'create':
              final result = await remote.createContact(payload);

              final serverId = result['id'] as int;

              await local.updateServerId(contactId, serverId);

              break;

            // UPDATE
            case 'update':
              final serverId = await _getServerId(contactId);

              if (serverId == null) {
                throw Exception('Server ID missing for update');
              }

              await remote.updateContact(serverId, payload);

              break;

            // DELETE
            case 'delete':
              final serverId = await _getServerId(contactId);

              if (serverId != null) {
                await remote.deleteContact(serverId);
              }

              break;

            default:
              throw Exception('Unknown operation: $type');
          }

          // Mark operation successful.
          await local.markOperationSynced(queueId);
        } catch (error) {
          // Retry failed operation.
          final attempts = (operation['attempts'] as int) + 1;

          // Exponential backoff:
          // 2, 4, 8, 16 ... maximum 3600 seconds.
          final exponent = attempts.clamp(1, 12);

          final seconds = (2 * (1 << (exponent - 1))).clamp(2, 3600).toInt();

          final nextRetry = DateTime.now().add(Duration(seconds: seconds));

          await local.markOperationFailed(
            queueId,
            error.toString(),
            attempts,
            nextRetry,
          );
        }
      }
    } finally {
      _isSyncing = false;
    }
  }

  // Get server ID, including soft-deleted contacts.
  Future<int?> _getServerId(String contactId) async {
    final contact = await local.getContactById(contactId);

    if (contact != null) {
      return contact.serverId;
    }

    final contacts = await local.getAllContactsIncludingDeleted();

    for (final item in contacts) {
      if (item.id == contactId) {
        return item.serverId;
      }
    }

    return null;
  }
}
