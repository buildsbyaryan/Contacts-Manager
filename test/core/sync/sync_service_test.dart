import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:contacts_manager/core/sync/sync_service.dart';
import 'package:contacts_manager/features/contacts/data/datasources/contact_local_data_source.dart';
import 'package:contacts_manager/features/contacts/data/datasources/contact_remote_data_source.dart';
import 'package:contacts_manager/features/contacts/data/models/contact_model.dart';

class MockLocalDataSource extends Mock implements ContactLocalDataSource {}

class MockRemoteDataSource extends Mock implements ContactRemoteDataSource {}

class MockConnectivity extends Mock implements Connectivity {}

class FakeDateTime extends Fake implements DateTime {}

void main() {
  late MockLocalDataSource localDataSource;
  late MockRemoteDataSource remoteDataSource;
  late MockConnectivity connectivity;
  late SyncService syncService;

  final contact = ContactModel(
    id: 'contact-1',
    serverId: 1,
    firstName: 'Aryan',
    lastName: 'Sharma',
    email: 'aryan@example.com',
    phone: '9876543210',
    syncStatus: 'pending',
    updatedAt: DateTime.now().toIso8601String(),
  );

  Map<String, dynamic> createOperation({
    String type = 'create',
    String contactId = 'contact-1',
    String queueId = 'queue-1',
    int attempts = 0,
    String? nextRetryAt,
  }) {
    return {
      'id': queueId,
      'contact_id': contactId,
      'operation': type,
      'payload': jsonEncode({
        'first_name': 'Aryan',
        'last_name': 'Sharma',
        'email': 'aryan@example.com',
        'phone': '9876543210',
      }),
      'status': 'pending',
      'attempts': attempts,
      'next_retry_at': nextRetryAt,
    };
  }

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
    registerFallbackValue(FakeDateTime());
  });

  setUp(() {
    localDataSource = MockLocalDataSource();
    remoteDataSource = MockRemoteDataSource();
    connectivity = MockConnectivity();

    syncService = SyncService(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
      connectivity: connectivity,
    );

    when(
      () => localDataSource.getPendingOperations(),
    ).thenAnswer((_) async => []);

    when(
      () => localDataSource.markOperationSynced(any()),
    ).thenAnswer((_) async {});

    when(
      () => localDataSource.markOperationFailed(any(), any(), any(), any()),
    ).thenAnswer((_) async {});

    when(
      () => localDataSource.updateServerId(any(), any()),
    ).thenAnswer((_) async {});

    when(
      () => localDataSource.getAllContactsIncludingDeleted(),
    ).thenAnswer((_) async => [contact]);

    when(
      () => remoteDataSource.createContact(any()),
    ).thenAnswer((_) async => {'id': 101});

    when(
      () => remoteDataSource.updateContact(any(), any()),
    ).thenAnswer((_) async => {});

    when(() => remoteDataSource.deleteContact(any())).thenAnswer((_) async {});
  });

  tearDown(() async {
    await syncService.dispose();
  });

  test('Create operation syncs successfully', () async {
    when(
      () => localDataSource.getPendingOperations(),
    ).thenAnswer((_) async => [createOperation()]);

    await syncService.syncPendingOperations();

    verify(() => remoteDataSource.createContact(any())).called(1);
    verify(() => localDataSource.updateServerId('contact-1', 101)).called(1);
    verify(() => localDataSource.markOperationSynced('queue-1')).called(1);
  });

  test('Update operation syncs successfully', () async {
    when(
      () => localDataSource.getPendingOperations(),
    ).thenAnswer((_) async => [createOperation(type: 'update')]);

    await syncService.syncPendingOperations();

    verify(() => remoteDataSource.updateContact(1, any())).called(1);
    verify(() => localDataSource.markOperationSynced('queue-1')).called(1);
  });

  test('Delete operation syncs successfully', () async {
    when(
      () => localDataSource.getPendingOperations(),
    ).thenAnswer((_) async => [createOperation(type: 'delete')]);

    await syncService.syncPendingOperations();

    verify(() => remoteDataSource.deleteContact(1)).called(1);
    verify(() => localDataSource.markOperationSynced('queue-1')).called(1);
  });

  test('Failed API operation is marked as failed', () async {
    when(
      () => localDataSource.getPendingOperations(),
    ).thenAnswer((_) async => [createOperation()]);

    when(
      () => remoteDataSource.createContact(any()),
    ).thenThrow(Exception('Network error'));

    await syncService.syncPendingOperations();

    verify(
      () => localDataSource.markOperationFailed('queue-1', any(), 1, any()),
    ).called(1);

    verifyNever(() => localDataSource.markOperationSynced('queue-1'));
  });

  test('Operation is skipped when retry time is in the future', () async {
    final futureTime = DateTime.now()
        .add(const Duration(hours: 1))
        .toIso8601String();

    when(
      () => localDataSource.getPendingOperations(),
    ).thenAnswer((_) async => [createOperation(nextRetryAt: futureTime)]);

    await syncService.syncPendingOperations();

    verifyNever(() => remoteDataSource.createContact(any()));
    verifyNever(() => localDataSource.markOperationSynced('queue-1'));
  });

  test('Sync stops processing after an operation fails', () async {
    when(() => localDataSource.getPendingOperations()).thenAnswer(
      (_) async => [
        createOperation(queueId: 'queue-1'),
        createOperation(queueId: 'queue-2', contactId: 'contact-2'),
      ],
    );

    when(
      () => remoteDataSource.createContact(any()),
    ).thenThrow(Exception('Network error'));

    await syncService.syncPendingOperations();

    verify(
      () => localDataSource.markOperationFailed('queue-1', any(), 1, any()),
    ).called(1);

    verifyNever(() => localDataSource.markOperationSynced('queue-2'));
  });

  test('No pending operations means no API calls', () async {
    await syncService.syncPendingOperations();

    verify(() => localDataSource.getPendingOperations()).called(1);
    verifyNever(() => remoteDataSource.createContact(any()));
  });
}
