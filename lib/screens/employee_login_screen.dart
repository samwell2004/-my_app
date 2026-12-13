import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';
import 'employee_home_screen.dart';

class EmployeeLoginScreen extends StatefulWidget {
  const EmployeeLoginScreen({super.key});

  @override
  State<EmployeeLoginScreen> createState() => _EmployeeLoginScreenState();
}

class _EmployeeLoginScreenState extends State<EmployeeLoginScreen> {
  final StaffQueries sq = StaffQueries();
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> login() async {
    final email = emailCtrl.text.trim().toLowerCase();
    final pass = passCtrl.text.trim();
    if (email.isEmpty || pass.isEmpty) {
      message('Write your email and password');
      return;
    }

    final rows = await sq.selectStaffByEmail(email);
    if (!mounted) return;
    if (rows.isEmpty) {
      message('Wrong email or password');
      return;
    }

    final employee = rows.first;
    final saved = (employee['password'] ?? '').toString();
    if (saved.isEmpty) {
      message('Ask your manager to set your password');
      return;
    }
    if (saved != pass) {
      message('Wrong email or password');
      return;
    }
    if (employee['manager_id'] == null) {
      message('This account is old. Ask your manager to add you again.');
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => EmployeeHomeScreen(staffId: employee['id']),
      ),
    );
  }

  @override
  void dispose() {
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Employee Login')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.person_outline, size: 64, color: kOrange),
          const SizedBox(height: 24),
          TextField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: passCtrl,
            obscureText: true,
            decoration: InputDecoration(
              labelText: 'Password',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: login,
              child: const Text('Log In', style: TextStyle(fontSize: 18)),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Your manager gives you your email and password.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
