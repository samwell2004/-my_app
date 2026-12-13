import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';
import 'add_staff_screen.dart';
import 'confirm_dialog.dart';
import 'reset_password_dialog.dart';
import 'staff_tile.dart';

class DepartmentStaffScreen extends StatefulWidget {
  final int departmentId;
  final String departmentName;
  final int managerId;
  const DepartmentStaffScreen({
    super.key,
    required this.departmentId,
    required this.departmentName,
    required this.managerId,
  });

  @override
  State<DepartmentStaffScreen> createState() => _DepartmentStaffScreenState();
}

class _DepartmentStaffScreenState extends State<DepartmentStaffScreen> {
  final StaffQueries sq = StaffQueries();
  List<Map<String, dynamic>> staff = [];
  bool loading = true;

  Future<void> loadStaff() async {
    final data = await sq.selectStaffByDepartment(widget.departmentId);
    if (!mounted) return;
    setState(() {
      staff = data;
      loading = false;
    });
  }

  @override
  void initState() {
    super.initState();
    loadStaff();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.departmentName),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddStaffScreen(
                managerId: widget.managerId,
                departmentId: widget.departmentId,
              ),
            ),
          );
          loadStaff();
        },
        child: const Icon(Icons.person_add),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : staff.isEmpty
              ? emptyState(Icons.people_outline, 'No employees in this department yet.')
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: staff.length,
                  itemBuilder: (context, index) {
                    final s = staff[index];
                    return staffTile(
                      s,
                      onEdit: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                AddStaffScreen(managerId: widget.managerId, staff: s),
                          ),
                        );
                        loadStaff();
                      },
                      onReset: () => resetEmployeePassword(context, s),
                      onDelete: () async {
                        final ok = await confirmDelete(context,
                            'Delete ${s['first_name']}? Their tasks and requests are deleted too.');
                        if (ok) {
                          await sq.deleteStaff(s['id']);
                          loadStaff();
                        }
                      },
                    );
                  },
                ),
    );
  }
}
