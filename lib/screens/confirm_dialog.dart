import 'package:flutter/material.dart';

Future<bool> confirmDelete(BuildContext context, String message,
    {String yesText = 'Delete', String noText = 'Cancel'}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Are you sure?'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(noText),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(yesText),
        ),
      ],
    ),
  );
  return result ?? false;
}
