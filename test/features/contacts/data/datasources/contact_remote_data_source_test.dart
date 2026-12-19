import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:contacts_manager/features/contacts/data/datasources/contact_remote_data_source.dart';

void main() {
  group('ContactRemoteDataSource Tests', () {
    test('Should fetch contacts successfully', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, '/users');
        expect(request.url.queryParameters['limit'], '20');
        expect(request.url.queryParameters['skip'], '0');

        return http.Response(
          jsonEncode({
            'users': [
              {
                'id': 1,
                'firstName': 'Aryan',
                'lastName': 'Sharma',
                'email': 'aryan@example.com',
              },
            ],
          }),
          200,
        );
      });

      final dataSource = ContactRemoteDataSource(client: mockClient);

      final result = await dataSource.fetchContacts();

      expect(result.length, 1);
      expect(result.first['firstName'], 'Aryan');
    });

    test('Should search contacts successfully', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, '/users/search');
        expect(request.url.queryParameters['q'], 'Aryan');

        return http.Response(
          jsonEncode({
            'users': [
              {'id': 1, 'firstName': 'Aryan', 'lastName': 'Sharma'},
            ],
          }),
          200,
        );
      });

      final dataSource = ContactRemoteDataSource(client: mockClient);

      final result = await dataSource.searchContacts('Aryan');

      expect(result.length, 1);
      expect(result.first['firstName'], 'Aryan');
    });

    test('Should throw exception when fetching fails', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Server Error', 500);
      });

      final dataSource = ContactRemoteDataSource(client: mockClient);

      expect(() => dataSource.fetchContacts(), throwsException);
    });

    test('Should create contact successfully', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/users/add');

        final body = jsonDecode(request.body);

        expect(body['firstName'], 'Aryan');

        return http.Response(
          jsonEncode({'id': 101, 'firstName': 'Aryan'}),
          201,
        );
      });

      final dataSource = ContactRemoteDataSource(client: mockClient);

      final result = await dataSource.createContact({
        'first_name': 'Aryan',
        'last_name': 'Sharma',
        'email': 'aryan@example.com',
        'phone': '9876543210',
      });

      expect(result['id'], 101);
    });

    test('Should update contact successfully', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.path, '/users/101');

        return http.Response(jsonEncode({'id': 101}), 200);
      });

      final dataSource = ContactRemoteDataSource(client: mockClient);

      await expectLater(
        dataSource.updateContact(101, {
          'first_name': 'Updated',
          'last_name': 'Sharma',
          'email': 'updated@example.com',
          'phone': '9876543210',
        }),
        completes,
      );
    });

    test('Should delete contact successfully', () async {
      final mockClient = MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(request.url.path, '/users/101');

        return http.Response('', 200);
      });

      final dataSource = ContactRemoteDataSource(client: mockClient);

      await expectLater(dataSource.deleteContact(101), completes);
    });
  });
}
