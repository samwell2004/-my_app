import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';
import 'add_staff_screen.dart';
import 'confirm_dialog.dart';
import 'reset_password_dialog.dart';
import 'staff_tile.dart';

class AllStaffScreen extends StatefulWidget {
  final int managerId;
  const AllStaffScreen({super.key, required this.managerId});

  @override
  State<AllStaffScreen> createState() => _AllStaffScreenState();
}

class _AllStaffScreenState extends State<AllStaffScreen> {
  final StaffQueries sq = StaffQueries();
  List<Map<String, dynamic>> staff = [];
  Map<int, String> deptNames = {};
  bool loading = true;

  Future<void> loadData() async {
    final s = await sq.selectAllStaff(widget.managerId);
    final d = await sq.selectDepartments(widget.managerId);
    if (!mounted) return;
    setState(() {
      staff = s;
      deptNames = {for (final x in d) x['id'] as int: x['name'] as String};
      loading = false;
    });
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Employees'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddStaffScreen(managerId: widget.managerId),
            ),
          );
          loadData();
        },
        child: const Icon(Icons.person_add),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : staff.isEmpty
              ? emptyState(Icons.people_outline, 'No employees yet.')
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: staff.length,
                  itemBuilder: (context, index) {
                    final s = staff[index];
                    return staffTile(
                      s,
                      departmentName: deptNames[s['department_id']] ?? '',
                      onEdit: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                AddStaffScreen(managerId: widget.managerId, staff: s),
                          ),
                        );
                        loadData();
                      },
                      onReset: () => resetEmployeePassword(context, s),
                      onDelete: () async {
                        final ok = await confirmDelete(context,
                            'Delete ${s['first_name']}? Their tasks and requests are deleted too.');
                        if (ok) {
                          await sq.deleteStaff(s['id']);
                          loadData();
                        }
                      },
                    );
                  },
                ),
    );
  }
}
