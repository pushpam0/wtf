import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';
import 'chat_screen.dart';
import 'requests_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: App()));
}

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, __) => const Home()),
        GoRoute(path: '/chat', builder: (_, __) => const ChatScreen()),
        GoRoute(path: '/requests', builder: (_, __) => const RequestsScreen()),
      ],
    );
    return MaterialApp.router(
      routerConfig: router,
      title: 'Trainer — Aarav',
      theme: buildAppTheme(const Color(0xFFE50914)),
    );
  }
}

class Home extends StatelessWidget {
  const Home({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Trainer • Aarav',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),
          const Card(
            child: ListTile(
              title: Text('Members'),
              subtitle: Text('Manage your members'),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              title: const Text('Chats'),
              subtitle: const Text('Recent conversations'),
              onTap: () => context.push('/chat'),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              title: const Text('Requests'),
              subtitle: const Text('Approve or decline call requests'),
              onTap: () => context.push('/requests'),
            ),
          ),
          const SizedBox(height: 8),
          const Card(
            child: ListTile(
              title: Text('Sessions'),
              subtitle: Text('View and manage session logs'),
            ),
          ),
        ],
      ),
    );
  }
}
