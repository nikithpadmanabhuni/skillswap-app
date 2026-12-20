import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

/// Conversation list — one thread per session, using the denormalised
/// last-message fields on the session doc (same as the web app).
class MessagesScreen extends ConsumerWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myProfileProvider).valueOrNull;
    final sessionsAsync = ref.watch(mySessionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: sessionsAsync.when(
        loading: () => const LoadingView(),
        error: (_, __) => ErrorView(
          message: 'Could not load conversations.',
          onRetry: () => ref.invalidate(mySessionsProvider),
        ),
        data: (sessions) {
          if (me == null) return const LoadingView();
          final threads = sessions.where((s) => const {'accepted','scheduled','completed','reviewed'}.contains(s.status)).toList();
          if (threads.isEmpty) {
            return const EmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'No conversations yet',
              subtitle: 'Send a request from Explore. After the other student accepts, your chat appears here.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: threads.length,
            separatorBuilder: (_, __) => const Divider(indent: 84),
            itemBuilder: (context, i) {
              final s = threads[i];
              final other = s.otherName(me.id);
              return ListTile(
                leading: UserAvatar(name: other, size: 52),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(other,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                    Text(timeAgo(s.lastMessageAt),
                        style: const TextStyle(fontSize: 12, color: AppColors.hint)),
                  ],
                ),
                subtitle: Text(
                  '${s.lastMessageIsSystem ? '' : (s.lastMessageSenderId == me.id ? 'You: ' : '')}${s.lastMessageText}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: s.lastMessageIsSystem ? AppColors.hint : AppColors.inkMuted,
                    fontStyle: s.lastMessageIsSystem ? FontStyle.italic : FontStyle.normal,
                  ),
                ),
                onTap: () => context.push('/messages/${s.id}'),
              );
            },
          );
        },
      ),
    );
  }
}
