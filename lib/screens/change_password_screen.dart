import 'package:flutter/material.dart';
import '../dbQueries.dart';

class ChangePasswordScreen extends StatefulWidget {
  final int accountId;
  final bool isManager; // true = manager account, false = employee
  const ChangePasswordScreen({
    super.key,
    required this.accountId,
    required this.isManager,
  });

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final StaffQueries sq = StaffQueries();
  final oldCtrl = TextEditingController();
  final newCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();

  void say(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> save() async {
    final oldPass = oldCtrl.text.trim();
    final newPass = newCtrl.text.trim();

    // read the saved password
    final rows = widget.isManager
        ? await sq.selectManagerById(widget.accountId)
        : await sq.selectStaffById(widget.accountId);
    if (!mounted) return;
    if (rows.isEmpty) {
      say('Account not found');
      return;
    }
    if (rows.first['password'] != oldPass) {
      say('Old password is wrong');
      return;
    }
    if (newPass.length < 4) {
      say('New password must be at least 4 characters');
      return;
    }
    if (newPass != confirmCtrl.text.trim()) {
      say('The new passwords do not match');
      return;
    }

    if (widget.isManager) {
      await sq.updateManagerPassword(widget.accountId, newPass);
    } else {
      await sq.updateStaffPassword(widget.accountId, newPass);
    }
    if (!mounted) return;
    say('Password changed');
    Navigator.pop(context);
  }

  @override
  void dispose() {
    oldCtrl.dispose();
    newCtrl.dispose();
    confirmCtrl.dispose();
    super.dispose();
  }

  Widget box(String label, TextEditingController c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        obscureText: true,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change Password')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          box('Old password', oldCtrl),
          box('New password', newCtrl),
          box('Confirm new password', confirmCtrl),
          const SizedBox(height: 8),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: save,
              child: const Text('Save', style: TextStyle(fontSize: 18)),
            ),
          ),
        ],
      ),
    );
  }
}
