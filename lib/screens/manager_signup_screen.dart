import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';

class ManagerSignUpScreen extends StatefulWidget {
  const ManagerSignUpScreen({super.key});

  @override
  State<ManagerSignUpScreen> createState() => _ManagerSignUpScreenState();
}

class _ManagerSignUpScreenState extends State<ManagerSignUpScreen> {
  final StaffQueries sq = StaffQueries();
  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();

  Future<void> signUp() async {
    if (!formKey.currentState!.validate()) return;
    try {
      await sq.insertManager({
        'full_name': nameCtrl.text.trim(),
        'email': emailCtrl.text.trim().toLowerCase(),
        'password': passCtrl.text.trim(),
      });
    } catch (e) {
      if (!mounted) return;
      final text = e.toString().contains('UNIQUE')
          ? 'This email already has an account'
          : 'Error: $e';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
      return;
    }
    nameCtrl.clear();
    emailCtrl.clear();
    passCtrl.clear();
    confirmCtrl.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Account created. Please log in.')),
    );
    Navigator.pop(context);
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    passCtrl.dispose();
    confirmCtrl.dispose();
    super.dispose();
  }

  Widget field(String label, TextEditingController c,
      {bool hidden = false,
      TextInputType? type,
      String? Function(String?)? check}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        obscureText: hidden,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: check,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Manager Account')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.person_add, size: 64, color: kOrange),
            const SizedBox(height: 24),
            field('Full name', nameCtrl, check: (value) {
              if (value == null || value.trim().isEmpty) return 'Required';
              return null;
            }),
            field('Email', emailCtrl, type: TextInputType.emailAddress,
                check: (value) {
              if (value == null || !value.contains('@')) {
                return 'Enter a valid email';
              }
              return null;
            }),
            field('Password', passCtrl, hidden: true, check: (value) {
              if (value == null || value.trim().length < 4) {
                return 'At least 4 characters';
              }
              return null;
            }),
            field('Confirm password', confirmCtrl, hidden: true, check: (value) {
              if (value != passCtrl.text) return 'Passwords do not match';
              return null;
            }),
            const SizedBox(height: 12),
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: signUp,
                child: const Text('Create Account', style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
