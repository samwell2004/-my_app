import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';

class ScheduleScreen extends StatefulWidget {
  final int managerId;
  const ScheduleScreen({super.key, required this.managerId});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final StaffQueries sq = StaffQueries();
  List<Map<String, dynamic>> staff = [];
  List<Map<String, dynamic>> requests = [];
  Map<int, String> deptNames = {};
  bool loading = true;

  Future<void> loadData() async {
    final s = await sq.selectAllStaff(widget.managerId);
    final d = await sq.selectDepartments(widget.managerId);
    final r = await sq.selectDayOffRequests(widget.managerId);
    final names = <int, String>{};
    for (final x in d) {
      names[x['id'] as int] = x['name'] as String;
    }
    if (!mounted) return;
    setState(() {
      staff = s;
      requests = r;
      deptNames = names;
      loading = false;
    });
  }

  // True if an approved day off covers today
  bool isOffToday(int staffId) {
    final today = todayText();
    for (final r in requests) {
      if (r['employee_id'] == staffId && r['status'] == 'Approved') {
        if (today.compareTo(r['day_off_date']) >= 0 &&
            today.compareTo(endOf(r)) <= 0) {
          return true;
        }
      }
    }
    return false;
  }

  // True if today's weekday name is inside work_days (for example "Mon, Tue")
  bool worksToday(Map<String, dynamic> s) {
    final days = (s['work_days'] ?? '').toString().toLowerCase();
    if (days.contains('every') || days.contains('all') || days.contains('daily')) {
      return true;
    }
    return days.contains(kWeekDays[DateTime.now().weekday - 1]);
  }

  List<Widget> section(String title, List<Map<String, dynamic>> list, MaterialColor color) {
    final items = <Widget>[];
    items.add(
      Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(
          '$title (${list.length})',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
    if (list.isEmpty) {
      items.add(const Text('Nobody.', style: TextStyle(color: Colors.grey)));
    }
    for (final s in list) {
      items.add(
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: color.shade50,
              child: Icon(Icons.person, color: color),
            ),
            title: Text('${s['first_name']} ${s['last_name']}'),
            subtitle: Text(
              '${deptNames[s['department_id']] ?? ''} · ${show(s['work_start'])} - ${show(s['work_end'])}',
            ),
          ),
        ),
      );
    }
    return items;
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  Widget build(BuildContext context) {
    final working = <Map<String, dynamic>>[];
    final off = <Map<String, dynamic>>[];
    final rest = <Map<String, dynamic>>[];
    for (final s in staff) {
      if (isOffToday(s['id'])) {
        off.add(s);
      } else if (worksToday(s)) {
        working.add(s);
      } else {
        rest.add(s);
      }
    }

    final children = <Widget>[];
    children.add(
      Text(
        '${kDayNames[DateTime.now().weekday - 1]}, ${todayText()}',
        style: const TextStyle(fontSize: 16, color: kDarkText),
      ),
    );
    children.addAll(section('Working today', working, Colors.green));
    children.addAll(section('On day off', off, Colors.red));
    children.addAll(section('Not scheduled today', rest, Colors.grey));

    return Scaffold(
      appBar: AppBar(title: const Text("Today's Schedule")),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : staff.isEmpty
              ? emptyState(Icons.calendar_month, 'No employees yet.')
              : ListView(padding: const EdgeInsets.all(16), children: children),
    );
  }
}
