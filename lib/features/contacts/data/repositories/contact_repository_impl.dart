import 'package:uuid/uuid.dart';

import '../datasources/contact_local_data_source.dart';
import '../datasources/contact_remote_data_source.dart';
import '../models/contact_model.dart';
import '../../domain/repositories/contact_repository.dart';

class ContactRepositoryImpl implements ContactRepository {
  final ContactLocalDataSource localDataSource;
  final ContactRemoteDataSource remoteDataSource;

  ContactRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
  });

  // Convert API JSON maps into ContactModel objects.
  List<ContactModel> _convertApiContacts(List<Map<String, dynamic>> contacts) {
    return contacts.map((json) => ContactModel.fromApiJson(json)).toList();
  }

  @override
  Future<List<ContactModel>> fetchContacts({
    int limit = 20,
    int skip = 0,
  }) async {
    try {
      final apiResponse = await remoteDataSource.fetchContacts(
        limit: limit,
        skip: skip,
      );

      final contacts = _convertApiContacts(apiResponse);

      await localDataSource.upsertRemoteContacts(contacts);
    } catch (e) {
      // If API fails, use locally stored contacts.
    }

    return localDataSource.getContactsPage(limit: limit, offset: skip);
  }

  @override
  Future<List<ContactModel>> searchContacts(String query) async {
    try {
      final apiResponse = await remoteDataSource.searchContacts(query);

      final contacts = _convertApiContacts(apiResponse);

      await localDataSource.upsertRemoteContacts(contacts);
    } catch (e) {
      // Offline search will use SQLite.
    }

    return localDataSource.searchContacts(query);
  }

  @override
  Future<void> createContact(ContactModel contact) async {
    final newContact = ContactModel(
      id: const Uuid().v4(),
      serverId: null,
      firstName: contact.firstName,
      lastName: contact.lastName,
      email: contact.email,
      phone: contact.phone,
      image: contact.image,
      syncStatus: 'pending',
      updatedAt: DateTime.now().toIso8601String(),
    );

    await localDataSource.createContact(newContact);
  }

  @override
  Future<void> updateContact(ContactModel contact) async {
    final updatedContact = ContactModel(
      id: contact.id,
      serverId: contact.serverId,
      firstName: contact.firstName,
      lastName: contact.lastName,
      email: contact.email,
      phone: contact.phone,
      image: contact.image,
      syncStatus: 'pending',
      updatedAt: DateTime.now().toIso8601String(),
    );

    await localDataSource.saveUpdatedContact(updatedContact);
  }

  @override
  Future<void> deleteContact(String id) async {
    await localDataSource.deleteContact(id);
  }
}
