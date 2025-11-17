import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'app_providers.dart';

class CallScreen extends ConsumerStatefulWidget {
  const CallScreen({super.key});
  @override
  ConsumerState<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends ConsumerState<CallScreen> {
  bool _joining = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider);
    // These providers will be added shortly in app_providers.dart
    final callClient = ref.watch(callClientProvider);
    final hms = ref.watch(hmsApiProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Video Call')),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<CallState>(
              stream: callClient.state$,
              initialData: const CallState(
                joined: false,
                micOn: true,
                camOn: true,
                participants: [],
              ),
              builder: (context, snap) {
                final s = snap.data!;
                if (!s.joined) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Ready to join? Check mic and camera.'),
                        const SizedBox(height: 12),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                            ),
                            child: Text(
                              _error!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.mic, color: Colors.black54),
                            SizedBox(width: 8),
                            Icon(Icons.videocam, color: Colors.black54),
                          ],
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: _joining
                              ? null
                              : () async {
                                  setState(() {
                                    _joining = true;
                                    _error = null;
                                  });
                                  try {
                                    final token = await hms.fetchToken(
                                      userId: me.id,
                                      role: me.role,
                                    );
                                    await callClient.init();
                                    final ok = await callClient.join(
                                      token: token,
                                      userName: me.name,
                                    );
                                    if (!ok) {
                                      setState(() => _error = 'Failed to join');
                                    }
                                  } catch (e) {
                                    setState(() => _error = 'Cannot join: $e');
                                  } finally {
                                    setState(() => _joining = false);
                                  }
                                },
                          child: _joining
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Join Call'),
                        ),
                      ],
                    ),
                  );
                }
                // In-call minimal UI (stub)
                return Column(
                  children: [
                    const SizedBox(height: 12),
                    Text('Participants: ${s.participants.join(', ')}'),
                    const SizedBox(height: 12),
                    Expanded(
                      child: GridView.count(
                        crossAxisCount: 2,
                        children: s.participants
                            .map((p) => Card(child: Center(child: Text(p))))
                            .toList(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            onPressed: () => callClient.toggleMic(),
                            icon: Icon(s.micOn ? Icons.mic : Icons.mic_off),
                          ),
                          IconButton(
                            onPressed: () => callClient.toggleCam(),
                            icon: Icon(
                              s.camOn ? Icons.videocam : Icons.videocam_off,
                            ),
                          ),
                          IconButton(
                            onPressed: () async {
                              await callClient.leave();
                              if (context.mounted) Navigator.pop(context);
                            },
                            icon: const Icon(Icons.call_end, color: Colors.red),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
