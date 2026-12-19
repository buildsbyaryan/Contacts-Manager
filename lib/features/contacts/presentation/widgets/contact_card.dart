import 'package:flutter/material.dart';
import '../../data/models/contact_model.dart';

class ContactCard extends StatelessWidget {
  final ContactModel contact;
  final VoidCallback onTap;

  const ContactCard({super.key, required this.contact, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fullName = '${contact.firstName} ${contact.lastName}'.trim();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          radius: 26,
          backgroundImage: contact.image != null && contact.image!.isNotEmpty
              ? NetworkImage(contact.image!)
              : null,
          child: contact.image == null || contact.image!.isEmpty
              ? Text(
                  contact.firstName.isNotEmpty
                      ? contact.firstName[0].toUpperCase()
                      : '?',
                )
              : null,
        ),
        title: Text(
          fullName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(contact.email, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(contact.phone),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
