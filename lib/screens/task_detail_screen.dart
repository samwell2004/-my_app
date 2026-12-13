import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';

class TaskDetailScreen extends StatefulWidget {
  final int taskId;
  final String authorName; // 'Manager' or the employee's name
  const TaskDetailScreen({super.key, required this.taskId, required this.authorName});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  final StaffQueries sq = StaffQueries();
  final commentCtrl = TextEditingController();

  Map<String, dynamic>? task;
  String employeeName = '';
  List<Map<String, dynamic>> comments = [];

  Future<void> loadData() async {
    final rows = await sq.selectTaskById(widget.taskId);
    if (!mounted) return;
    if (rows.isEmpty) {
      Navigator.pop(context);
      return;
    }
    final staffRows = await sq.selectStaffById(rows.first['employee_id']);
    final data = await sq.selectCommentsByTask(widget.taskId);
    if (!mounted) return;
    setState(() {
      task = rows.first;
      employeeName = staffRows.isEmpty
          ? 'Unknown'
          : '${staffRows.first['first_name']} ${staffRows.first['last_name']}';
      comments = data;
    });
  }

  Future<void> sendComment() async {
    final text = commentCtrl.text.trim();
    if (text.isEmpty) return;
    await sq.insertComment({
      'task_id': widget.taskId,
      'author': widget.authorName,
      'comment_text': text,
      'created_at': nowText(),
    });
    commentCtrl.clear();
    await loadData();
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = task;
    if (t == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: Text(t['title'])),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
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
                                employeeName,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            statusBadge(t['status']),
                          ],
                        ),
                        if (show(t['description']) != '-') Text(t['description']),
                        const SizedBox(height: 6),
                        Text('Priority: ${show(t['priority'])}'),
                        Text('Deadline: ${show(t['deadline'])}'),
                        if (isOverdue(t))
                          const Text(
                            'OVERDUE',
                            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                          ),
                        Text('Progress: ${t['progress'] ?? 0}%'),
                        if (show(t['decline_reason']) != '-')
                          Text(
                            'Reason: ${t['decline_reason']}',
                            style: const TextStyle(color: Colors.red),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Comments',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (comments.isEmpty) const Text('No comments yet.'),
                for (final c in comments)
                  Card(
                    child: ListTile(
                      title: Text(
                        c['author'],
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c['comment_text']),
                          const SizedBox(height: 4),
                          Text(
                            show(c['created_at']),
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: commentCtrl,
                    decoration: InputDecoration(
                      hintText: 'Write a comment',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: kOrange),
                  onPressed: sendComment,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
