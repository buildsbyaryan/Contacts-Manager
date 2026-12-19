import '../../data/models/contact_model.dart';

abstract class ContactRepository {
  Future<List<ContactModel>> fetchContacts({int limit = 20, int skip = 0});

  Future<List<ContactModel>> searchContacts(String query);

  Future<void> createContact(ContactModel contact);

  Future<void> updateContact(ContactModel contact);

  Future<void> deleteContact(String id);
}
