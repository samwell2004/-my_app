import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';
import 'manager_home_screen.dart';
import 'manager_signup_screen.dart';

class ManagerLoginScreen extends StatefulWidget {
  const ManagerLoginScreen({super.key});

  @override
  State<ManagerLoginScreen> createState() => _ManagerLoginScreenState();
}

class _ManagerLoginScreenState extends State<ManagerLoginScreen> {
  final StaffQueries sq = StaffQueries();
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  Future<void> login() async {
    final email = emailCtrl.text.trim().toLowerCase();
    final pass = passCtrl.text.trim();
    if (email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write your email and password')),
      );
      return;
    }

    final rows = await sq.selectManagerByEmail(email);
    if (!mounted) return;
    if (rows.isEmpty || rows.first['password'] != pass) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wrong email or password')),
      );
      return;
    }

    final manager = rows.first;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ManagerHomeScreen(
          managerId: manager['id'],
          managerName: manager['full_name'],
        ),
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
      appBar: AppBar(title: const Text('Manager Login')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.work_outline, size: 64, color: kOrange),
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
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ManagerSignUpScreen()),
              );
            },
            child: const Text('New manager? Create an account'),
          ),
        ],
      ),
    );
  }
}
