import 'package:flutter_test/flutter_test.dart';
import 'package:contacts_manager/features/contacts/data/models/contact_model.dart';

void main() {
  group('ContactModel Tests', () {
    final contact = ContactModel(
      id: 'local-001',
      serverId: 101,
      firstName: 'Aryan',
      lastName: 'Sharma',
      email: 'aryan@example.com',
      phone: '9876543210',
      image: 'https://example.com/image.jpg',
      syncStatus: 'synced',
      isDeleted: false,
      updatedAt: '2026-12-19T10:00:00.000',
    );

    test('Should create ContactModel correctly', () {
      expect(contact.id, 'local-001');
      expect(contact.serverId, 101);
      expect(contact.firstName, 'Aryan');
      expect(contact.lastName, 'Sharma');
      expect(contact.email, 'aryan@example.com');
    });

    test('Should convert ContactModel to SQLite Map', () {
      final map = contact.toMap();

      expect(map['id'], 'local-001');
      expect(map['server_id'], 101);
      expect(map['first_name'], 'Aryan');
      expect(map['last_name'], 'Sharma');
      expect(map['email'], 'aryan@example.com');
      expect(map['is_deleted'], 0);
    });

    test('Should convert SQLite Map to ContactModel', () {
      final map = {
        'id': 'local-001',
        'server_id': 101,
        'first_name': 'Aryan',
        'last_name': 'Sharma',
        'email': 'aryan@example.com',
        'phone': '9876543210',
        'image': null,
        'sync_status': 'synced',
        'is_deleted': 0,
        'updated_at': '2026-12-19T10:00:00.000',
      };

      final result = ContactModel.fromMap(map);

      expect(result.id, 'local-001');
      expect(result.serverId, 101);
      expect(result.firstName, 'Aryan');
      expect(result.isDeleted, false);
    });

    test('Should preserve nullable serverId and image', () {
      final localContact = ContactModel(
        id: 'local-002',
        firstName: 'Test',
        lastName: 'User',
        email: 'test@example.com',
        phone: '1234567890',
        updatedAt: '2026-12-19',
      );

      expect(localContact.serverId, isNull);
      expect(localContact.image, isNull);
    });

    test('Should convert isDeleted true to SQLite integer 1', () {
      final deletedContact = ContactModel(
        id: 'local-003',
        firstName: 'Deleted',
        lastName: 'User',
        email: 'deleted@example.com',
        phone: '1234567890',
        isDeleted: true,
        updatedAt: '2026-12-19',
      );

      expect(deletedContact.toMap()['is_deleted'], 1);
    });

    test('Should create ContactModel from API JSON', () {
      final result = ContactModel.fromApiJson({
        'id': 25,
        'firstName': 'Rahul',
        'lastName': 'Kumar',
        'email': 'rahul@example.com',
        'phone': '9999999999',
        'image': 'https://example.com/rahul.jpg',
      });

      expect(result.serverId, 25);
      expect(result.firstName, 'Rahul');
      expect(result.lastName, 'Kumar');
      expect(result.syncStatus, 'synced');
      expect(result.id, isNotEmpty);
    });

    test('Should support Equatable comparison', () {
      final anotherContact = ContactModel(
        id: 'local-001',
        serverId: 101,
        firstName: 'Aryan',
        lastName: 'Sharma',
        email: 'aryan@example.com',
        phone: '9876543210',
        image: 'https://example.com/image.jpg',
        syncStatus: 'synced',
        isDeleted: false,
        updatedAt: '2026-12-19T10:00:00.000',
      );

      expect(contact, equals(anotherContact));
    });
  });
}
