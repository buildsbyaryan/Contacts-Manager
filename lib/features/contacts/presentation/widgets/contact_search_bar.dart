import 'package:flutter/material.dart';

class ContactSearchBar extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const ContactSearchBar({super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: 'Search by name or email...',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          suffixIcon: IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              // Search field clearing is handled in the screen.
            },
          ),
        ),
      ),
    );
  }
}
