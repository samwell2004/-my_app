import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';

class AddReportScreen extends StatefulWidget {
  final int staffId;
  final int managerId;
  const AddReportScreen({super.key, required this.staffId, required this.managerId});

  @override
  State<AddReportScreen> createState() => _AddReportScreenState();
}

class _AddReportScreenState extends State<AddReportScreen> {
  final StaffQueries sq = StaffQueries();
  final reportCtrl = TextEditingController();
  Map<String, dynamic>? oldReport; // today's report, if it already exists

  Future<void> loadReport() async {
    final rows = await sq.selectReportByDate(widget.staffId, todayText());
    if (!mounted) return;
    if (rows.isNotEmpty) {
      setState(() {
        oldReport = rows.first;
        reportCtrl.text = rows.first['report_text'];
      });
    }
  }

  Future<void> save() async {
    final text = reportCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write what you did today')),
      );
      return;
    }
    if (oldReport == null) {
      await sq.insertReport({
        'employee_id': widget.staffId,
        'manager_id': widget.managerId,
        'report_date': todayText(),
        'report_text': text,
        'created_at': nowText(),
      });
    } else {
      await sq.updateReport(oldReport!['id'], text, nowText());
    }
    reportCtrl.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report sent to the manager')),
    );
    Navigator.pop(context);
  }

  @override
  void initState() {
    super.initState();
    loadReport();
  }

  @override
  void dispose() {
    reportCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(oldReport == null ? "Today's Report" : "Edit Today's Report"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
            Text(
              'Date: ${todayText()}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reportCtrl,
              maxLines: 8,
              decoration: InputDecoration(
                hintText: 'What did you do today? Keep it short.',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: save,
                child: Text(
                  oldReport == null ? 'Send Report' : 'Update Report',
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ),
          ],
      ),
    );
  }
}
