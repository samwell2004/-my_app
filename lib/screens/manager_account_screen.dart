import 'package:flutter/material.dart';
import '../dbQueries.dart';
import 'change_password_screen.dart';

class ManagerAccountScreen extends StatefulWidget {
  final int managerId;
  const ManagerAccountScreen({super.key, required this.managerId});

  @override
  State<ManagerAccountScreen> createState() => _ManagerAccountScreenState();
}

class _ManagerAccountScreenState extends State<ManagerAccountScreen> {
  final StaffQueries sq = StaffQueries();
  String name = '';
  String email = '';

  Future<void> loadManager() async {
    final rows = await sq.selectManagerById(widget.managerId);
    if (!mounted || rows.isEmpty) return;
    setState(() {
      name = rows.first['full_name'] ?? '';
      email = rows.first['email'] ?? '';
    });
  }

  @override
  void initState() {
    super.initState();
    loadManager();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Account')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(email),
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChangePasswordScreen(
                      accountId: widget.managerId,
                      isManager: true,
                    ),
                  ),
                );
              },
              child: const Text('Change password'),
            ),
          ),
        ],
      ),
    );
  }
}
