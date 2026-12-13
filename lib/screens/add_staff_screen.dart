import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';

class AddStaffScreen extends StatefulWidget {
  final int? departmentId;
  final Map<String, dynamic>? staff; // NEW: when given, we are editing
  final int managerId;
  const AddStaffScreen({
    super.key,
    required this.managerId,
    this.departmentId,
    this.staff,
  });

  @override
  State<AddStaffScreen> createState() => _AddStaffScreenState();
}

class _AddStaffScreenState extends State<AddStaffScreen> {
  final StaffQueries sq = StaffQueries();
  final formKey = GlobalKey<FormState>();

  final firstCtrl = TextEditingController();
  final lastCtrl = TextEditingController();
  final jobCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final classCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  final allowanceCtrl = TextEditingController(text: '20');

  List<Map<String, dynamic>> departments = [];
  int? departmentId;
  String gender = 'Male';
  DateTime? birthDate;
  String workStart = '';
  String workEnd = '';
  List<bool> dayChecked = [false, false, false, false, false, false, false];

  Future<void> loadDepartments() async {
    final d = await sq.selectDepartments(widget.managerId);
    if (!mounted) return;
    setState(() {
      departments = d;
      departmentId =
          widget.staff == null ? widget.departmentId : widget.staff!['department_id'];
    });
  }

  Future<void> pickBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => birthDate = picked);
    }
  }

  Future<void> pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: isStart ? 9 : 17, minute: 0),
    );
    if (picked != null) {
      final text =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() {
        if (isStart) {
          workStart = text;
        } else {
          workEnd = text;
        }
      });
    }
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    if (departmentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a department')),
      );
      return;
    }

    // Build the work days text, for example "Mon, Tue, Wed"
    String days = '';
    for (int i = 0; i < 7; i++) {
      if (dayChecked[i]) {
        final name = kDayNames[i].substring(0, 3);
        days = days.isEmpty ? name : '$days, $name';
      }
    }
    if (days.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose at least one work day')),
      );
      return;
    }
    if (workStart.isEmpty || workEnd.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose the work start and end time')),
      );
      return;
    }

    try {
      final Map<String, dynamic> data = {
        'department_id': departmentId,
        'first_name': firstCtrl.text.trim(),
        'last_name': lastCtrl.text.trim(),
        'job_title': jobCtrl.text.trim(),
        'email': emailCtrl.text.trim().toLowerCase(),
        'phone': phoneCtrl.text.trim(),
        'gender': gender,
        'date_of_birth': birthDate == null
            ? ''
            : birthDate!.toIso8601String().split('T')[0],
        'work_class': classCtrl.text.trim(),
        'work_start': workStart,
        'work_end': workEnd,
        'work_days': days,
        'day_off_allowance': int.tryParse(allowanceCtrl.text.trim()) ?? kYearlyDayOff,
        'manager_id': widget.managerId,
      };
      // When editing, an empty password field means: keep the old password
      final pass = passCtrl.text.trim();
      if (widget.staff == null || pass.isNotEmpty) {
        data['password'] = pass;
      }
      if (widget.staff == null) {
        await sq.insertStaff(data);
      } else {
        await sq.updateStaff(widget.staff!['id'], data);
      }
      firstCtrl.clear();
      lastCtrl.clear();
      jobCtrl.clear();
      emailCtrl.clear();
      phoneCtrl.clear();
      classCtrl.clear();
      passCtrl.clear();
      allowanceCtrl.clear();

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      final text = e.toString().contains('UNIQUE')
          ? 'This email is already used'
          : 'Error: $e';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(text)),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    final s = widget.staff;
    if (s != null) {
      firstCtrl.text = s['first_name'] ?? '';
      lastCtrl.text = s['last_name'] ?? '';
      jobCtrl.text = s['job_title'] ?? '';
      emailCtrl.text = s['email'] ?? '';
      phoneCtrl.text = s['phone'] ?? '';
      classCtrl.text = s['work_class'] ?? '';
      workStart = s['work_start'] ?? '';
      workEnd = s['work_end'] ?? '';
      allowanceCtrl.text = allowanceOf(s).toString();
      final days = (s['work_days'] ?? '').toString().toLowerCase();
      final everyDay =
          days.contains('every') || days.contains('all') || days.contains('daily');
      for (int i = 0; i < 7; i++) {
        if (everyDay || days.contains(kWeekDays[i])) {
          dayChecked[i] = true;
        }
      }
      if (s['gender'] == 'Male' || s['gender'] == 'Female') {
        gender = s['gender'];
      }
      birthDate = DateTime.tryParse(s['date_of_birth'] ?? '');
    }
    loadDepartments();
  }

  @override
  void dispose() {
    firstCtrl.dispose();
    lastCtrl.dispose();
    jobCtrl.dispose();
    emailCtrl.dispose();
    phoneCtrl.dispose();
    classCtrl.dispose();
    passCtrl.dispose();
    allowanceCtrl.dispose();
    super.dispose();
  }

  Widget field(String label, TextEditingController c,
      {bool required = false, TextInputType? type}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        validator: (value) {
          if (required && (value == null || value.trim().isEmpty)) {
            return 'Required';
          }
          return null;
        },
      ),
    );
  }

  Widget timeBox(String label, String value, bool isStart) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        InkWell(
          onTap: () => pickTime(isStart),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(value.isEmpty ? 'Choose' : value),
                const Icon(Icons.access_time),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final departmentItems = <DropdownMenuItem<int>>[];
    for (final d in departments) {
      departmentItems.add(
        DropdownMenuItem<int>(value: d['id'] as int, child: Text(d['name'])),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.staff == null ? 'Add Employee' : 'Edit Employee'),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButton<int>(
                value: departmentId,
                hint: const Text('Department'),
                isExpanded: true,
                underline: const SizedBox(),
                items: departmentItems,
                onChanged: (v) => setState(() => departmentId = v),
              ),
            ),
            field('First name', firstCtrl, required: true),
            field('Last name', lastCtrl, required: true),
            field('Job title', jobCtrl),
            TextFormField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email (the employee logs in with it)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              validator: (value) {
                if (value == null || !value.contains('@')) {
                  return 'Enter a valid email';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            field('Phone', phoneCtrl, type: TextInputType.phone),
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButton<String>(
                value: gender,
                isExpanded: true,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem<String>(value: 'Male', child: Text('Male')),
                  DropdownMenuItem<String>(value: 'Female', child: Text('Female')),
                ],
                onChanged: (v) => setState(() => gender = v!),
              ),
            ),
            InkWell(
              onTap: pickBirthDate,
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(birthDate == null
                        ? 'Date of birth'
                        : birthDate!.toIso8601String().split('T')[0]),
                    const Icon(Icons.calendar_today),
                  ],
                ),
              ),
            ),
            field('Work class', classCtrl),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: timeBox('Work start', workStart, true)),
                const SizedBox(width: 12),
                Expanded(child: timeBox('Work end', workEnd, false)),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Work days', style: TextStyle(fontWeight: FontWeight.bold)),
            Row(
              children: [
                for (int i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      children: [
                        Checkbox(
                          value: dayChecked[i],
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          onChanged: (v) => setState(() => dayChecked[i] = v!),
                        ),
                        Text(
                          kDayNames[i].substring(0, 3),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: allowanceCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Day-off days per year',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              validator: (value) {
                final n = int.tryParse((value ?? '').trim());
                if (n == null || n < 0 || n > 365) {
                  return 'Enter a number from 0 to 365';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: passCtrl,
              decoration: InputDecoration(
                labelText: widget.staff == null
                    ? 'Password (give it to the employee)'
                    : 'New password (leave empty to keep the old one)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (widget.staff != null && text.isEmpty) return null;
                if (text.length < 4) return 'At least 4 characters';
                return null;
              },
            ),
            const SizedBox(height: 12),
            const SizedBox(height: 8),
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: save,
                child: const Text('Save Employee', style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
