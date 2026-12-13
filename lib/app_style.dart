import 'package:flutter/material.dart';

const Color kOrange = Color(0xFFFF6A00);
const Color kSoftOrange = Color(0xFFFFE8D6);
const Color kBackground = Color(0xFFFFF8F2);
const Color kDarkText = Color(0xFF3A2A20);

const int kYearlyDayOff = 20; // default when a new employee is added

const List<String> kWeekDays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
const List<String> kDayNames = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
];

String todayText() {
  return DateTime.now().toIso8601String().split('T')[0];
}

String nowText() {
  return DateTime.now().toString().substring(0, 16);
}

String show(dynamic value) {
  if (value == null || value.toString().isEmpty) return '-';
  return value.toString();
}

MaterialColor statusColor(String status) {
  if (status == 'Completed' || status == 'Approved' || status == 'Seen') {
    return Colors.green;
  }
  if (status == 'Declined' || status == 'Cannot Finish') return Colors.red;
  if (status == 'Pending' || status == 'New') return Colors.orange;
  return Colors.blue;
}

Widget statusBadge(String status) {
  final color = statusColor(status);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.shade50,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.shade200),
    ),
    child: Text(
      status,
      style: TextStyle(
        color: color.shade800,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
    ),
  );
}

Widget emptyState(IconData icon, String text) {
  return Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 64, color: kOrange),
        const SizedBox(height: 12),
        Text(text, style: const TextStyle(fontSize: 16, color: Colors.grey)),
      ],
    ),
  );
}

// ---------- day-off helpers ----------
String endOf(Map<String, dynamic> r) {
  final end = (r['day_off_end'] ?? '').toString();
  if (end.isEmpty) return r['day_off_date'];
  return end;
}

String dateText(Map<String, dynamic> r) {
  if (endOf(r) == r['day_off_date']) return r['day_off_date'];
  return '${r['day_off_date']} to ${endOf(r)}';
}

int daysBetween(String start, String end) {
  final a = DateTime.tryParse('${start}T00:00:00Z');
  final b = DateTime.tryParse('${end}T00:00:00Z');
  if (a == null || b == null) return 1;
  return b.difference(a).inDays + 1;
}

int requestDays(Map<String, dynamic> r) {
  return daysBetween(r['day_off_date'], endOf(r));
}

// The yearly day-off days of one employee (20 if the column is empty)
int allowanceOf(Map<String, dynamic> staff) {
  final value = staff['day_off_allowance'];
  if (value == null) return kYearlyDayOff;
  return value as int;
}

// Days still free this year for one employee (only Approved requests count)
int daysLeftFor(List<Map<String, dynamic>> requests, int employeeId, int allowance) {
  final year = DateTime.now().year.toString();
  int used = 0;
  for (final r in requests) {
    if (r['employee_id'] == employeeId &&
        r['status'] == 'Approved' &&
        r['day_off_date'].toString().startsWith(year)) {
      used = used + requestDays(r);
    }
  }
  return allowance - used;
}

// ---------- task helper ----------
bool isOverdue(Map<String, dynamic> t) {
  final d = (t['deadline'] ?? '').toString();
  if (d.isEmpty) return false;
  if (t['status'] == 'Completed') return false;
  return d.compareTo(todayText()) < 0;
}
