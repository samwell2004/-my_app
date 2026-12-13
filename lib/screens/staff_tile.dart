import 'package:flutter/material.dart';
import '../app_style.dart';

Widget staffTile(
  Map<String, dynamic> s, {
  String departmentName = '',
  VoidCallback? onEdit,
  VoidCallback? onDelete,
  VoidCallback? onReset,
}) {
  String v(String key) => (s[key] ?? '').toString().isEmpty ? '-' : s[key].toString();

  return Card(
    child: ExpansionTile(
      leading: const CircleAvatar(
        backgroundColor: kSoftOrange,
        child: Icon(Icons.person, color: kOrange),
      ),
      title: Text('${s['first_name']} ${s['last_name']}'),
      subtitle: Text(v('job_title')),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (departmentName.isNotEmpty) Text('Department: $departmentName'),
        Text('Email: ${v('email')}'),
        Text('Phone: ${v('phone')}'),
        Text('Gender: ${v('gender')}'),
        Text('Date of birth: ${v('date_of_birth')}'),
        Text('Work class: ${v('work_class')}'),
        Text('Work hours: ${v('work_start')} - ${v('work_end')}'),
        Text('Work days: ${v('work_days')}'),
        if (onEdit != null || onDelete != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (onReset != null)
                TextButton.icon(
                  onPressed: onReset,
                  icon: const Icon(Icons.lock_reset),
                  label: const Text('Reset'),
                ),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit),
                label: const Text('Edit'),
              ),
              TextButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete, color: Colors.red),
                label: const Text('Delete', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
      ],
    ),
  );
}
