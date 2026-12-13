import 'package:flutter/material.dart';
import '../app_style.dart';
import '../dbQueries.dart';

class RequestOffScreen extends StatefulWidget {
  final int staffId;
  final int managerId;
  final Map<String, dynamic>? request; // when given, we are editing this request
  const RequestOffScreen({
    super.key,
    required this.staffId,
    required this.managerId,
    this.request,
  });

  @override
  State<RequestOffScreen> createState() => _RequestOffScreenState();
}

class _RequestOffScreenState extends State<RequestOffScreen> {
  final StaffQueries sq = StaffQueries();
  final TextEditingController reasonCtrl = TextEditingController();
  DateTime? selectedDate;
  DateTime? endDate; // last day off (optional)
  bool isSaving = false;
  int allowance = kYearlyDayOff;
  int daysLeft = kYearlyDayOff;
  List<Map<String, dynamic>> myRequests = [];

  Future<void> loadBalance() async {
    final mine = await sq.selectRequestsByEmployee(widget.staffId);
    final staffRows = await sq.selectStaffById(widget.staffId);
    if (!mounted) return;
    final limit = staffRows.isEmpty ? kYearlyDayOff : allowanceOf(staffRows.first);
    setState(() {
      myRequests = mine;
      allowance = limit;
      daysLeft = daysLeftFor(mine, widget.staffId, limit);
    });
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));
    final start = (selectedDate != null && selectedDate!.isAfter(now))
        ? selectedDate!
        : tomorrow;
    final picked = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        selectedDate = picked;
        endDate = null;
      });
    }
  }

  Future<void> pickEndDate() async {
    if (selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick the first day first')),
      );
      return;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: endDate ?? selectedDate!,
      firstDate: selectedDate!,
      lastDate: selectedDate!.add(const Duration(days: 60)),
    );
    if (picked != null) {
      setState(() => endDate = picked);
    }
  }

  Future<void> submitRequest() async {
    if (selectedDate == null || reasonCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick a date and write a reason')),
      );
      return;
    }

    final start = selectedDate!.toIso8601String().split('T')[0];
    final end = endDate == null ? start : endDate!.toIso8601String().split('T')[0];
    final days = daysBetween(start, end);

    // Block a request that overlaps an older Pending or Approved request
    for (final old in myRequests) {
      if (old['status'] == 'Declined') continue;
      // When editing, do not compare the request with itself
      if (widget.request != null && old['id'] == widget.request!['id']) continue;
      final startsBeforeOldEnds = start.compareTo(endOf(old)) <= 0;
      final oldStartsBeforeEnd = old['day_off_date'].compareTo(end) <= 0;
      if (startsBeforeOldEnds && oldStartsBeforeEnd) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('You already have a request for ${dateText(old)} (${old['status']})'),
          ),
        );
        return;
      }
    }

    // Day-off balance check
    if (days > daysLeft) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You asked for $days days but only $daysLeft are left')),
      );
      return;
    }

    setState(() => isSaving = true);
    try {
      final Map<String, dynamic> data = {
        'employee_id': widget.staffId,
        'manager_id': widget.managerId,
        'day_off_date': start,
        'day_off_end': end,
        'reason': reasonCtrl.text.trim(),
      };

      String message = 'Request submitted successfully!';
      if (widget.request == null) {
        await sq.insertDayOffRequest(data);
      } else {
        final changed = await sq.updateDayOffRequest(widget.request!['id'], data);
        message = changed == 0
            ? 'This request was already answered, so it was not changed'
            : 'Request updated';
      }

      reasonCtrl.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    final r = widget.request;
    if (r != null) {
      selectedDate = DateTime.tryParse(r['day_off_date']);
      if (endOf(r) != r['day_off_date']) {
        endDate = DateTime.tryParse(endOf(r));
      }
      reasonCtrl.text = r['reason'] ?? '';
    }
    loadBalance();
  }

  @override
  void dispose() {
    reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.request == null ? 'Request a Day Off' : 'Edit Day-Off Request'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Text(
            'You have $daysLeft of $allowance days left this year',
            style: const TextStyle(fontWeight: FontWeight.bold, color: kDarkText),
          ),
          const SizedBox(height: 16),
          const Text('Day you want off', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          InkWell(
            onTap: pickDate,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(selectedDate == null
                      ? 'No date chosen'
                      : selectedDate!.toIso8601String().split('T')[0]),
                  const Icon(Icons.calendar_today),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Last day off (leave empty for one day)',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          InkWell(
            onTap: pickEndDate,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(endDate == null
                      ? 'Same day'
                      : endDate!.toIso8601String().split('T')[0]),
                  const Icon(Icons.calendar_today),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text('Reason', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          TextField(
            controller: reasonCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Why do you need this day off?',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: isSaving ? null : submitRequest,
              child: isSaving
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(
                      widget.request == null ? 'Submit Request' : 'Save Changes',
                      style: const TextStyle(fontSize: 18),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
