import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';

class ReportsScreen extends StatefulWidget {
  final int managerId;
  const ReportsScreen({super.key, required this.managerId});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final StaffQueries sq = StaffQueries();
  List<Map<String, dynamic>> reports = [];
  Map<int, String> staffNames = {};
  bool loading = true;
  int filter = 0; // 0 = today, 1 = all

  Future<void> loadReports() async {
    final data = await sq.selectAllReports(widget.managerId);
    final staff = await sq.selectAllStaff(widget.managerId);
    final names = <int, String>{};
    for (final s in staff) {
      names[s['id'] as int] = '${s['first_name']} ${s['last_name']}';
    }
    if (!mounted) return;
    setState(() {
      reports = data;
      staffNames = names;
      loading = false;
    });
  }

  // Opening a New report marks it as Seen
  Future<void> openReport(Map<String, dynamic> r) async {
    if (r['status'] == 'New') {
      await sq.markReportSeen(r['id']);
      await loadReports();
    }
  }

  @override
  void initState() {
    super.initState();
    loadReports();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = <Map<String, dynamic>>[];
    for (final r in reports) {
      if (filter == 1 || r['report_date'] == todayText()) {
        filtered.add(r);
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Daily Reports')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Today'),
                        selected: filter == 0,
                        onSelected: (_) => setState(() => filter = 0),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('All'),
                        selected: filter == 1,
                        onSelected: (_) => setState(() => filter = 1),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? emptyState(Icons.description, 'No reports here.')
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final r = filtered[index];
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                              child: ListTile(
                                onTap: () => openReport(r),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        staffNames[r['employee_id']] ?? 'Unknown',
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    statusBadge(r['status']),
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(r['report_text']),
                                    const SizedBox(height: 4),
                                    Text(
                                      show(r['created_at']),
                                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                                    ),
                                  ],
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
