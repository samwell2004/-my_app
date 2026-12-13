import 'package:flutter/material.dart';
import '../dbQueries.dart';

// The manager gives an employee a new password (when the employee forgot it)
Future<void> resetEmployeePassword(
    BuildContext context, Map<String, dynamic> staff) async {
  final sq = StaffQueries();
  final passCtrl = TextEditingController();

  await showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Reset password for ${staff['first_name']}'),
      content: TextField(
        controller: passCtrl,
        decoration: const InputDecoration(labelText: 'New password'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            final newPass = passCtrl.text.trim();
            if (newPass.length < 4) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(content: Text('At least 4 characters')),
              );
              return;
            }
            await sq.updateStaffPassword(staff['id'], newPass);
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('New password saved. Tell ${staff['first_name']}.')),
              );
            }
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}
