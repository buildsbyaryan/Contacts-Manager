import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';

import '../../data/models/contact_model.dart';
import '../../domain/repositories/contact_repository.dart';

// Repository Provider
final contactRepositoryProvider = Provider<ContactRepository>((ref) {
  return GetIt.instance<ContactRepository>();
});

// Contacts Provider
final contactsProvider =
    AsyncNotifierProvider<ContactsNotifier, List<ContactModel>>(
      ContactsNotifier.new,
    );

class ContactsNotifier extends AsyncNotifier<List<ContactModel>> {
  late ContactRepository _repository;

  final int _limit = 20;

  int _skip = 0;
  bool _hasMore = true;
  bool _isLoadingMore = false;

  @override
  Future<List<ContactModel>> build() async {
    _repository = ref.read(contactRepositoryProvider);

    _skip = 0;
    _hasMore = true;

    return _repository.fetchContacts(limit: _limit, skip: 0);
  }

  // Refresh Contacts
  Future<void> refresh() async {
    _skip = 0;
    _hasMore = true;

    state = const AsyncLoading();

    state = await AsyncValue.guard(() {
      return _repository.fetchContacts(limit: _limit, skip: 0);
    });
  }

  // Load More Contacts
  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore) return;

    _isLoadingMore = true;

    final currentContacts = state.asData?.value ?? [];
    final previousSkip = _skip;
    final nextSkip = _skip + _limit;

    try {
      final nextPage = await _repository.fetchContacts(
        limit: _limit,
        skip: nextSkip,
      );

      _skip = nextSkip;
      _hasMore = nextPage.length == _limit;

      final existingIds = currentContacts.map((e) => e.id).toSet();

      final newContacts = nextPage
          .where((contact) => !existingIds.contains(contact.id))
          .toList();

      state = AsyncData([...currentContacts, ...newContacts]);
    } catch (e, stackTrace) {
      _skip = previousSkip;
      state = AsyncError(e, stackTrace);
    } finally {
      _isLoadingMore = false;
    }
  }

  // Search Contacts
  Future<void> searchContacts(String query) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      if (query.trim().isEmpty) {
        _skip = 0;
        _hasMore = true;

        return _repository.fetchContacts(limit: _limit, skip: 0);
      }

      _skip = 0;
      _hasMore = false;

      return _repository.searchContacts(query.trim());
    });
  }

  // Create Contact
  Future<void> createContact(ContactModel contact) async {
    await _repository.createContact(contact);
    await refresh();
  }

  // Update Contact
  Future<void> updateContact(ContactModel contact) async {
    await _repository.updateContact(contact);
    await refresh();
  }

  // Delete Contact
  Future<void> deleteContact(String id) async {
    await _repository.deleteContact(id);
    await refresh();
  }
}
