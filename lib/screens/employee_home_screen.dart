import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';
import 'add_report_screen.dart';
import 'change_password_screen.dart';
import 'confirm_dialog.dart';
import 'requestoff_screen.dart';
import 'task_detail_screen.dart';

class EmployeeHomeScreen extends StatefulWidget {
  final int staffId;
  const EmployeeHomeScreen({super.key, required this.staffId});

  @override
  State<EmployeeHomeScreen> createState() => _EmployeeHomeScreenState();
}

class _EmployeeHomeScreenState extends State<EmployeeHomeScreen> {
  final StaffQueries sq = StaffQueries();
  final reasonCtrl = TextEditingController();

  Map<String, dynamic>? staff;
  String departmentName = '';
  List<Map<String, dynamic>> tasks = [];
  List<Map<String, dynamic>> requests = [];
  Map<String, dynamic>? todayReport;

  Future<void> loadData() async {
    final rows = await sq.selectStaffById(widget.staffId);
    if (!mounted) return;
    // The manager may have deleted this employee
    if (rows.isEmpty) {
      Navigator.pop(context);
      return;
    }
    final myTasks = await sq.selectTasksByEmployee(widget.staffId);
    final myRequests = await sq.selectRequestsByEmployee(widget.staffId);
    final reports = await sq.selectReportByDate(widget.staffId, todayText());

    final me = rows.first;
    final deptRows = await sq.selectDepartmentById(me['department_id']);
    final name = deptRows.isEmpty ? '' : deptRows.first['name'] as String;

    if (!mounted) return;
    setState(() {
      staff = me;
      departmentName = name;
      tasks = myTasks;
      requests = myRequests;
      todayReport = reports.isEmpty ? null : reports.first;
    });
  }

  Future<void> acceptTask(int taskId) async {
    await sq.updateTaskStatus(taskId, 'Accepted', 0);
    await loadData();
  }

  Future<void> setProgress(int taskId, int progress) async {
    final status = progress == 100 ? 'Completed' : 'In Progress';
    await sq.updateTaskStatus(taskId, status, progress);
    await loadData();
  }

  // Edit a day-off request that is still Pending
  Future<void> editRequest(Map<String, dynamic> r) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RequestOffScreen(
          staffId: widget.staffId,
          managerId: staff!['manager_id'],
          request: r,
        ),
      ),
    );
    loadData();
  }

  // Cancel a day-off request that is still Pending
  Future<void> cancelRequest(Map<String, dynamic> r) async {
    final ok = await confirmDelete(
      context,
      'Cancel your request for ${dateText(r)}?',
      yesText: 'Yes, cancel it',
      noText: 'No',
    );
    if (!ok) return;
    final count = await sq.deleteDayOffRequest(r['id']);
    if (!mounted) return;
    if (count == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This request was already answered')),
      );
    }
    await loadData();
  }

  // Asks the reason, then saves "Declined" or "Cannot Finish"
  void askReason(int taskId, String status, int progress) {
    reasonCtrl.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(status == 'Declined'
            ? 'Why do you decline?'
            : "Why can't you finish?"),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(labelText: 'Reason'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (reasonCtrl.text.trim().isEmpty) return;
              await sq.updateTaskWithReason(
                  taskId, status, progress, reasonCtrl.text.trim());
              reasonCtrl.clear();
              if (ctx.mounted) Navigator.pop(ctx);
              loadData();
            },
            child: const Text('Send to manager'),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    reasonCtrl.dispose();
    super.dispose();
  }

  Widget taskButtons(Map<String, dynamic> t) {
    final status = t['status'];
    if (status == 'Pending') {
      return Row(
        children: [
          ElevatedButton(
            onPressed: () => acceptTask(t['id']),
            child: const Text('Accept'),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => askReason(t['id'], 'Declined', 0),
            child: const Text('Decline'),
          ),
        ],
      );
    }
    if (status == 'Declined' || status == 'Cannot Finish') {
      return const Text('Sent to the manager. Waiting for reassignment.');
    }
    if (status == 'Completed') {
      return const SizedBox();
    }
    // Accepted or In Progress
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final p in [20, 50, 80, 100])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => setProgress(t['id'], p),
                    child: Text('$p%'),
                  ),
                ),
              ),
          ],
        ),
        TextButton(
          onPressed: () =>
              askReason(t['id'], 'Cannot Finish', t['progress'] ?? 0),
          child: const Text(
            "I can't finish this",
            style: TextStyle(color: Colors.red),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = staff;
    if (me == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final allowance = allowanceOf(me);
    final daysLeft = daysLeftFor(requests, widget.staffId, allowance);
    final reportSent = todayReport != null;

    return Scaffold(
      appBar: AppBar(
        title: Text('${me['first_name']} ${me['last_name']}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.lock_outline),
            tooltip: 'Change password',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChangePasswordScreen(
                    accountId: widget.staffId,
                    isManager: false,
                  ),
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: kSoftOrange,
                child: Icon(Icons.apartment, color: kOrange),
              ),
              title: Text(
                departmentName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('Your department · ${show(me['job_title'])}'),
            ),
          ),
          Card(
            color: reportSent ? Colors.green.shade50 : Colors.red.shade50,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reportSent
                        ? "Today's report was sent."
                        : "You have not sent today's report yet.",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: reportSent ? Colors.green : Colors.red,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.description),
                    label: Text(reportSent
                        ? "Edit today's report"
                        : "Send today's report"),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              AddReportScreen(
                              staffId: widget.staffId,
                              managerId: me['manager_id'],
                            ),
                        ),
                      );
                      loadData();
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.event_busy),
              label: const Text('Request a day off'),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        RequestOffScreen(
                      staffId: widget.staffId,
                      managerId: me['manager_id'],
                    ),
                  ),
                );
                loadData();
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Day-off balance: $daysLeft of $allowance days left this year',
            style: const TextStyle(fontWeight: FontWeight.bold, color: kDarkText),
          ),
          const SizedBox(height: 24),
          const Text(
            'My day-off requests',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (requests.isEmpty) const Text('You have not asked for a day off.'),
          for (final r in requests)
            Card(
              child: ListTile(
                title: Row(
                  children: [
                    Expanded(child: Text(dateText(r))),
                    statusBadge(r['status']),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Reason: ${r['reason']}'),
                    if (r['status'] != 'Pending')
                      Text('Manager: ${show(r['manager_reply'])}'),
                    if (r['status'] == 'Pending')
                      Row(
                        children: [
                          TextButton(
                            onPressed: () => editRequest(r),
                            child: const Text('Edit'),
                          ),
                          TextButton(
                            onPressed: () => cancelRequest(r),
                            child: const Text(
                              'Cancel request',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 24),
          const Text(
            'My tasks',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (tasks.isEmpty) const Text('No tasks assigned to you yet.'),
          for (final t in tasks)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            t['title'],
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        statusBadge(t['status']),
                      ],
                    ),
                    if (show(t['description']) != '-') Text(t['description']),
                    Text(
                      'Priority: ${show(t['priority'])} · Deadline: ${show(t['deadline'])} · ${t['progress'] ?? 0}%',
                    ),
                    if (isOverdue(t))
                      const Text(
                        'OVERDUE',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    const SizedBox(height: 8),
                    taskButtons(t),
                    TextButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TaskDetailScreen(
                              taskId: t['id'],
                              authorName:
                                  '${me['first_name']} ${me['last_name']}',
                            ),
                          ),
                        );
                        loadData();
                      },
                      child: const Text('Comments'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
