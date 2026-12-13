import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';
import 'all_staff_screen.dart';
import 'confirm_dialog.dart';
import 'department_staff_screen.dart';
import 'manager_account_screen.dart';
import 'reports_screen.dart';
import 'requests_screen.dart';
import 'schedule_screen.dart';
import 'tasks_screen.dart';

class ManagerHomeScreen extends StatefulWidget {
  final int managerId;
  final String managerName;
  const ManagerHomeScreen({
    super.key,
    required this.managerId,
    required this.managerName,
  });

  @override
  State<ManagerHomeScreen> createState() => _ManagerHomeScreenState();
}

class _ManagerHomeScreenState extends State<ManagerHomeScreen> {
  final StaffQueries sq = StaffQueries();
  final nameCtrl = TextEditingController();

  List<Map<String, dynamic>> departments = [];
  Map<int, int> counts = {};
  int pendingRequests = 0;
  int newReports = 0;
  bool loading = true;

  Future<void> loadDepartments() async {
    final data = await sq.selectDepartments(widget.managerId);
    final c = <int, int>{};
    for (final d in data) {
      c[d['id'] as int] = await sq.countStaffInDepartment(d['id'] as int);
    }

    final requests = await sq.selectDayOffRequests(widget.managerId);
    int pending = 0;
    for (final r in requests) {
      if (r['status'] == 'Pending') pending++;
    }

    final reports = await sq.selectAllReports(widget.managerId);
    int fresh = 0;
    for (final r in reports) {
      if (r['status'] == 'New') fresh++;
    }

    if (!mounted) return;
    setState(() {
      departments = data;
      counts = c;
      pendingRequests = pending;
      newReports = fresh;
      loading = false;
    });
  }

  Future<void> addDepartment() async {
    final name = nameCtrl.text.trim();
    if (name.isEmpty) return;
    for (final d in departments) {
      if (d['name'].toString().toLowerCase() == name.toLowerCase()) {
        nameCtrl.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This department already exists')),
        );
        return;
      }
    }
    try {
      await sq.insertDepartment(name, widget.managerId);
      nameCtrl.clear();
      await loadDepartments();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This department already exists')),
      );
    }
  }

  void showAddDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Department'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'Department name'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              nameCtrl.clear();
              Navigator.pop(ctx);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await addDepartment();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    loadDepartments();
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    super.dispose();
  }

  Widget navItem(String label, IconData icon, Widget screen, int count) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: Icon(icon, color: kOrange),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => screen),
              );
              loadDepartments();
            },
          ),
          Text(
            count > 0 ? '$label ($count)' : label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: count > 0 ? FontWeight.bold : FontWeight.normal,
              color: count > 0 ? Colors.red : kDarkText,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Departments · ${widget.managerName}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.manage_accounts),
            tooltip: 'My account',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      ManagerAccountScreen(managerId: widget.managerId),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: showAddDialog,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: kSoftOrange, width: 2)),
        ),
        child: Row(
          children: [
            navItem('Employees', Icons.people, AllStaffScreen(managerId: widget.managerId), 0),
            navItem('Schedule', Icons.calendar_month, ScheduleScreen(managerId: widget.managerId), 0),
            navItem('Tasks', Icons.task_alt, TasksScreen(managerId: widget.managerId), 0),
            navItem('Requests', Icons.event_busy, RequestsScreen(managerId: widget.managerId), pendingRequests),
            navItem('Reports', Icons.description, ReportsScreen(managerId: widget.managerId), newReports),
          ],
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : departments.isEmpty
              ? emptyState(Icons.apartment, 'No departments yet. Tap + to add one.')
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: departments.length,
                  itemBuilder: (context, index) {
                    final d = departments[index];
                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: kSoftOrange,
                          child: Icon(Icons.apartment, color: kOrange),
                        ),
                        title: Text(
                          d['name'],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('${counts[d['id']] ?? 0} employees'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () async {
                                if ((counts[d['id']] ?? 0) > 0) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Delete the employees of this department first'),
                                    ),
                                  );
                                  return;
                                }
                                final ok = await confirmDelete(
                                    context, 'Delete ${d['name']}?');
                                if (ok) {
                                  await sq.deleteDepartment(d['id']);
                                  loadDepartments();
                                }
                              },
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DepartmentStaffScreen(
                                departmentId: d['id'],
                                departmentName: d['name'],
                                managerId: widget.managerId,
                              ),
                            ),
                          );
                          loadDepartments();
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
