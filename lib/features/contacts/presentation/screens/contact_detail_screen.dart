import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/contact_model.dart';
import '../providers/contact_provider.dart';
import 'contact_form_screen.dart';

class ContactDetailScreen extends ConsumerWidget {
  final ContactModel contact;

  const ContactDetailScreen({super.key, required this.contact});

  Future<void> _deleteContact(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Contact?'),
        content: Text(
          'Are you sure you want to delete '
          '${contact.firstName} ${contact.lastName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !context.mounted) return;

    try {
      await ref.read(contactsProvider.notifier).deleteContact(contact.id);

      if (!context.mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Contact deleted successfully')),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fullName = '${contact.firstName} ${contact.lastName}'.trim();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contact Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit Contact',
            onPressed: () async {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => ContactFormScreen(contact: contact),
                ),
              );

              if (result == true && context.mounted) {
                Navigator.pop(context);
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete Contact',
            onPressed: () => _deleteContact(context, ref),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 30),

            CircleAvatar(
              radius: 55,
              backgroundImage:
                  contact.image != null && contact.image!.isNotEmpty
                  ? NetworkImage(contact.image!)
                  : null,
              child: contact.image == null || contact.image!.isEmpty
                  ? Text(
                      contact.firstName.isNotEmpty
                          ? contact.firstName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(fontSize: 35),
                    )
                  : null,
            ),

            const SizedBox(height: 20),

            Text(
              fullName.isEmpty ? 'Unknown Contact' : fullName,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 30),

            _detailTile(Icons.email_outlined, 'Email', contact.email),

            _detailTile(Icons.phone_outlined, 'Phone', contact.phone),

            _detailTile(Icons.badge_outlined, 'Contact ID', contact.id),

            _detailTile(Icons.sync, 'Sync Status', contact.syncStatus),
          ],
        ),
      ),
    );
  }

  Widget _detailTile(IconData icon, String title, String value) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 7),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(value.isEmpty ? 'Not available' : value),
      ),
    );
  }
}
