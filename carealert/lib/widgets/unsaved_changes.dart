import 'package:flutter/material.dart';

Future<bool> confirmDiscardChanges(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        key: const Key('unsaved_dialog'),
        title: const Text('Discard changes?'),
        content: const Text('You have unsaved changes. Leave this page anyway?'),
        actions: [
          TextButton(
            key: const Key('unsaved_stay'),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            key: const Key('unsaved_leave'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
