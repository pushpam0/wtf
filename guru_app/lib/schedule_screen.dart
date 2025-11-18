import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'app_providers.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key});

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  DateTime? _selected;
  final _noteCtrl = TextEditingController();

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  List<DateTime> _generateSlots() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day, 9); // 9:00 AM today
    final endHour = 21; // 9:00 PM

    final slots = <DateTime>[];
    for (int d = 0; d < 3; d++) {
      final day = start.add(Duration(days: d));
      for (int h = 9; h < endHour; h++) {
        final base = DateTime(day.year, day.month, day.day, h);
        final s1 = base;
        final s2 = base.add(const Duration(minutes: 30));
        if (s1.isAfter(now)) slots.add(s1);
        if (s2.isAfter(now)) slots.add(s2);
      }
    }
    return slots;
  }

  String _fmt(DateTime dt) {
    final hh = ((dt.hour % 12) == 0 ? 12 : dt.hour % 12).toString().padLeft(
      2,
      '0',
    );
    final mm = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.month}/${dt.day} $hh:$mm $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider);
    final trainer = ref.watch(peerUserProvider);
    final callSvc = ref.watch(callServiceProvider);

    final slots = _generateSlots();

    return Scaffold(
      appBar: AppBar(title: const Text('Schedule a Call')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pick a time (next 3 days)',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 3.5,
                ),
                itemCount: slots.length,
                itemBuilder: (_, i) {
                  final dt = slots[i];
                  final selected = _selected == dt;
                  return ChoiceChip(
                    label: Text(_fmt(dt)),
                    selected: selected,
                    onSelected: (_) => setState(() => _selected = dt),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteCtrl,
              maxLength: 140,
              decoration: const InputDecoration(
                labelText: 'Note to trainer (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  final dt = _selected;
                  if (dt == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please pick a time slot')),
                    );
                    return;
                  }
                  if (dt.isBefore(DateTime.now())) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Cannot pick a past time')),
                    );
                    return;
                  }
                  final req = CallRequest(
                    id: '',
                    memberId: me.id,
                    trainerId: trainer.id,
                    requestedAt: DateTime.now(),
                    scheduledFor: dt,
                    note: _noteCtrl.text,
                    status: 'pending',
                  );
                  await callSvc.createRequest(req);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Call requested. Waiting for trainer approval.',
                        ),
                      ),
                    );
                    Navigator.pop(context);
                  }
                },
                child: const Text('Request Call'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
