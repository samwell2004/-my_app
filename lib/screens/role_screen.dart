import 'package:flutter/material.dart';
import '../app_style.dart';
import 'employee_login_screen.dart';
import 'manager_login_screen.dart';

class RoleScreen extends StatelessWidget {
  const RoleScreen({super.key});

  Widget roleCard(BuildContext context, String title, String subtitle,
      IconData icon, Widget screen) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: kSoftOrange,
          child: Icon(icon, color: kOrange),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => screen),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Who are you?')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          roleCard(
            context,
            'I am a manager',
            'Log in or create your account. Manage your departments, employees, tasks and requests.',
            Icons.work_outline,
            const ManagerLoginScreen(),
          ),
          const SizedBox(height: 8),
          roleCard(
            context,
            'I am an employee',
            'Log in with the email and password your manager gave you.',
            Icons.person_outline,
            const EmployeeLoginScreen(),
          ),
        ],
      ),
    );
  }
}
