import 'package:flutter/material.dart';

class EmptyState extends StatelessWidget {
  final String message;
  final String? cta;
  final VoidCallback? onTap;
  const EmptyState({super.key, required this.message, this.cta, this.onTap});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.chat_bubble_outline, size: 72, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (cta != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onTap, child: Text(cta!)),
          ],
        ],
      ),
    );
  }
}
