import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';
import 'add_task_screen.dart';
import 'confirm_dialog.dart';
import 'task_detail_screen.dart';

class TasksScreen extends StatefulWidget {
  final int managerId;
  const TasksScreen({super.key, required this.managerId});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final StaffQueries sq = StaffQueries();
  List<Map<String, dynamic>> tasks = [];
  Map<int, String> staffNames = {};
  bool loading = true;
  int filter = 0;
  final labels = ['All', 'Waiting', 'Active', 'Problem', 'Done', 'Late'];

  Future<void> loadTasks() async {
    final data = await sq.selectAllTasks(widget.managerId);
    final staff = await sq.selectAllStaff(widget.managerId);
    final names = <int, String>{};
    for (final s in staff) {
      names[s['id'] as int] = '${s['first_name']} ${s['last_name']}';
    }
    if (!mounted) return;
    setState(() {
      tasks = data;
      staffNames = names;
      loading = false;
    });
  }

  bool matches(Map<String, dynamic> t) {
    final s = t['status'];
    if (filter == 1) return s == 'Pending';
    if (filter == 2) return s == 'Accepted' || s == 'In Progress';
    if (filter == 3) return s == 'Declined' || s == 'Cannot Finish';
    if (filter == 4) return s == 'Completed';
    if (filter == 5) return isOverdue(t);
    return true;
  }

  // The manager picks another employee for a declined / unfinished task
  Future<void> showReassignDialog(Map<String, dynamic> t) async {
    final staffList = await sq.selectAllStaff(widget.managerId);
    if (!mounted) return;

    final items = <DropdownMenuItem<int>>[];
    for (final s in staffList) {
      if (s['id'] != t['employee_id']) {
        items.add(
          DropdownMenuItem<int>(
            value: s['id'] as int,
            child: Text('${s['first_name']} ${s['last_name']}'),
          ),
        );
      }
    }
    int? newId;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reassign Task'),
        content: DropdownButtonFormField<int>(
          decoration: const InputDecoration(labelText: 'New employee'),
          items: items,
          onChanged: (val) => newId = val,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (newId == null) return;
              String note = (t['description'] ?? '').toString();
              final progress = t['progress'] ?? 0;
              if (progress > 0) {
                note = '$note\n(Reassigned: $progress% already done)';
              }
              await sq.reassignTask(t['id'], newId!, note.trim());
              if (ctx.mounted) Navigator.pop(ctx);
              loadTasks();
            },
            child: const Text('Reassign'),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    loadTasks();
  }

  @override
  Widget build(BuildContext context) {
    final shown = <Map<String, dynamic>>[];
    for (final t in tasks) {
      if (matches(t)) shown.add(t);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Tasks')),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddTaskScreen(managerId: widget.managerId),
            ),
          );
          loadTasks();
        },
        child: const Icon(Icons.add),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                SizedBox(
                  height: 56,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.all(8),
                    children: [
                      for (int i = 0; i < labels.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(labels[i]),
                            selected: filter == i,
                            onSelected: (_) => setState(() => filter = i),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? emptyState(Icons.task_alt, 'No tasks here.')
                      : ListView.builder(
                          itemCount: shown.length,
                          itemBuilder: (context, index) {
                            final t = shown[index];
                            final status = t['status'];
                            final needsNewPerson =
                                status == 'Declined' || status == 'Cannot Finish';
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              child: ListTile(
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => TaskDetailScreen(
                                        taskId: t['id'],
                                        authorName: 'Manager',
                                      ),
                                    ),
                                  );
                                  loadTasks();
                                },
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        t['title'],
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    statusBadge(status),
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(staffNames[t['employee_id']] ?? 'Unknown'),
                                    if (show(t['description']) != '-')
                                      Text(t['description']),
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
                                    if (show(t['decline_reason']) != '-')
                                      Text(
                                        'Reason: ${t['decline_reason']}',
                                        style: const TextStyle(color: Colors.red),
                                      ),
                                    if (needsNewPerson)
                                      TextButton(
                                        onPressed: () => showReassignDialog(t),
                                        child: const Text('Reassign to another employee'),
                                      ),
                                  ],
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () async {
                                    final ok = await confirmDelete(
                                        context, 'Delete this task and its comments?');
                                    if (ok) {
                                      await sq.deleteTask(t['id']);
                                      loadTasks();
                                    }
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
