import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';

class RequestsScreen extends StatefulWidget {
  final int managerId;
  const RequestsScreen({super.key, required this.managerId});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  final StaffQueries sq = StaffQueries();
  List<Map<String, dynamic>> requests = [];
  Map<int, String> staffNames = {};
  Map<int, int> deptOf = {};
  Map<int, int> allowances = {};
  bool loading = true;
  int filter = 0; // 0 = pending, 1 = answered

  Future<void> loadRequests() async {
    final data = await sq.selectDayOffRequests(widget.managerId);
    final staff = await sq.selectAllStaff(widget.managerId);
    final names = <int, String>{};
    final depts = <int, int>{};
    final limits = <int, int>{};
    for (final s in staff) {
      names[s['id'] as int] = '${s['first_name']} ${s['last_name']}';
      depts[s['id'] as int] = s['department_id'] as int;
      limits[s['id'] as int] = allowanceOf(s);
    }
    if (!mounted) return;
    setState(() {
      requests = data;
      staffNames = names;
      deptOf = depts;
      allowances = limits;
      loading = false;
    });
  }

  Future<void> handleAction(int id, String status) async {
    await sq.updateRequestStatus(id, status, 'Manager decision: $status');
    await loadRequests();
  }

  // How many colleagues of the same department are already off on these days
  int overlapCount(Map<String, dynamic> req) {
    int count = 0;
    for (final other in requests) {
      if (other['status'] != 'Approved') continue;
      if (other['employee_id'] == req['employee_id']) continue;
      if (deptOf[other['employee_id']] != deptOf[req['employee_id']]) continue;
      final startsBeforeOtherEnds =
          req['day_off_date'].compareTo(endOf(other)) <= 0;
      final otherStartsBeforeEnd =
          other['day_off_date'].compareTo(endOf(req)) <= 0;
      if (startsBeforeOtherEnds && otherStartsBeforeEnd) count++;
    }
    return count;
  }

  @override
  void initState() {
    super.initState();
    loadRequests();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = <Map<String, dynamic>>[];
    for (final r in requests) {
      final isPending = r['status'] == 'Pending';
      if (filter == 0 && isPending) filtered.add(r);
      if (filter == 1 && !isPending) filtered.add(r);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Day-Off Requests')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Pending'),
                        selected: filter == 0,
                        onSelected: (_) => setState(() => filter = 0),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Answered'),
                        selected: filter == 1,
                        onSelected: (_) => setState(() => filter = 1),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? emptyState(Icons.event_available, 'No requests here.')
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final req = filtered[index];
                            final isPending = req['status'] == 'Pending';
                            final overlap = isPending ? overlapCount(req) : 0;
                            final allowance = allowances[req['employee_id']] ?? kYearlyDayOff;
                            final left = daysLeftFor(requests, req['employee_id'], allowance);
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: ListTile(
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        staffNames[req['employee_id']] ?? 'Unknown',
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    statusBadge(req['status']),
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Date: ${dateText(req)} (${requestDays(req)} days)'),
                                    Text('Reason: ${req['reason']}'),
                                    if (isPending)
                                      Text('Balance: $left of $allowance days left'),
                                    if (overlap > 0)
                                      Text(
                                        'Warning: $overlap colleague(s) of this department are already off then',
                                        style: const TextStyle(
                                          color: Colors.deepOrange,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                  ],
                                ),
                                trailing: isPending
                                    ? Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.check, color: Colors.green),
                                            onPressed: () => handleAction(req['id'], 'Approved'),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.close, color: Colors.red),
                                            onPressed: () => handleAction(req['id'], 'Declined'),
                                          ),
                                        ],
                                      )
                                    : null,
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
