import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'app_providers.dart';

class RequestsScreen extends ConsumerWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider);
    final svc = ref.watch(callServiceProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Requests')),
      body: StreamBuilder<List<CallRequest>>(
        stream: svc.watchRequests(me.id),
        builder: (context, snap) {
          final items = snap.data ?? const <CallRequest>[];
          if (items.isEmpty) {
            return const Center(child: Text('No pending requests'));
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final r = items[i];
              return ListTile(
                title: Text('${r.memberId} • ${r.scheduledFor}'),
                subtitle: Text('${r.status} — ${r.note}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: r.status == 'pending'
                          ? () async {
                              try {
                                await svc.updateStatus(r.id, 'approved');
                                await svc.createOrGetRoom(r.id);
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Error: $e')),
                                  );
                                }
                              }
                            }
                          : null,
                      child: const Text('Approve'),
                    ),
                    TextButton(
                      onPressed: r.status == 'pending'
                          ? () async {
                              await svc.updateStatus(
                                r.id,
                                'declined',
                                reason: 'Not available',
                              );
                            }
                          : null,
                      child: const Text('Decline'),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
