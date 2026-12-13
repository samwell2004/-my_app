import 'package:flutter/material.dart';
import '../dbQueries.dart';

class AddTaskScreen extends StatefulWidget {
  final int managerId;
  const AddTaskScreen({super.key, required this.managerId});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final StaffQueries sq = StaffQueries();
  final titleCtrl = TextEditingController();
  final descCtrl = TextEditingController();

  List<Map<String, dynamic>> staffList = [];
  int? selectedStaffId;
  String priority = 'Medium';
  DateTime? deadline;

  Future<void> loadStaff() async {
    final data = await sq.selectAllStaff(widget.managerId);
    if (!mounted) return;
    setState(() => staffList = data);
  }

  Future<void> pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => deadline = picked);
    }
  }

  Future<void> save() async {
    if (selectedStaffId == null || titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose an employee and write a title')),
      );
      return;
    }
    await sq.insertTask({
      'employee_id': selectedStaffId,
      'manager_id': widget.managerId,
      'title': titleCtrl.text.trim(),
      'description': descCtrl.text.trim(),
      'priority': priority,
      'deadline': deadline == null ? '' : deadline!.toIso8601String().split('T')[0],
    });
    titleCtrl.clear();
    descCtrl.clear();
    selectedStaffId = null;
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  void initState() {
    super.initState();
    loadStaff();
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final staffItems = <DropdownMenuItem<int>>[];
    for (final s in staffList) {
      staffItems.add(
        DropdownMenuItem<int>(
          value: s['id'] as int,
          child: Text('${s['first_name']} ${s['last_name']}'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assign New Task'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButton<int>(
              value: selectedStaffId,
              hint: const Text('Assign to employee'),
              isExpanded: true,
              underline: const SizedBox(),
              items: staffItems,
              onChanged: (v) => setState(() => selectedStaffId = v),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: titleCtrl,
            decoration: InputDecoration(
              labelText: 'Task title',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: descCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Description',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButton<String>(
              value: priority,
              isExpanded: true,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem<String>(value: 'Low', child: Text('Priority: Low')),
                DropdownMenuItem<String>(value: 'Medium', child: Text('Priority: Medium')),
                DropdownMenuItem<String>(value: 'High', child: Text('Priority: High')),
              ],
              onChanged: (v) => setState(() => priority = v!),
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: pickDeadline,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(deadline == null
                      ? 'Deadline (optional)'
                      : 'Deadline: ${deadline!.toIso8601String().split('T')[0]}'),
                  const Icon(Icons.calendar_today),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: save,
              child: const Text('Save Task', style: TextStyle(fontSize: 18)),
            ),
          ),
        ],
      ),
    );
  }
}
