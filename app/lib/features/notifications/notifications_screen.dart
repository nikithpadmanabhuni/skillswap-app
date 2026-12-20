import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/push_service.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myProfileProvider).valueOrNull;
    final notifsAsync = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (me != null)
            TextButton(
              onPressed: () =>
                  ref.read(firestoreServiceProvider).markAllNotificationsRead(me.id),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.notifications_active_outlined),
                label: const Text('Turn on notifications'),
                onPressed: () async {
                  final ok = await PushService.enable();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok
                            ? 'Notifications on — requests, accepts and chats will alert you.'
                            : 'Notifications not allowed. Enable them in phone Settings.')));
                  }
                },
              ),
            ),
          ),
          Expanded(child: notifsAsync.when(
        loading: () => const LoadingView(),
        error: (_, __) => ErrorView(
          message: 'Could not load notifications.',
          onRetry: () => ref.invalidate(notificationsProvider),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'All quiet',
              subtitle: 'Swap requests, session updates and reviews will appear here.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(indent: 76),
            itemBuilder: (context, i) {
              final n = list[i];
              final icon = switch (n.kind) {
                'swap' => Icons.swap_horiz_rounded,
                'session' => Icons.event_note_outlined,
                'mesh' => Icons.hub_outlined,
                _ => Icons.notifications_outlined,
              };
              return ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: (n.read ? AppColors.elevated : AppColors.brand.withValues(alpha: 0.12)),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: n.read ? AppColors.hint : AppColors.brand, size: 22),
                ),
                title: Text(n.title,
                    style: TextStyle(
                        fontWeight: n.read ? FontWeight.w600 : FontWeight.w800, color: AppColors.ink)),
                subtitle: Text(n.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: Text(timeAgo(n.timestamp),
                    style: const TextStyle(fontSize: 12, color: AppColors.hint)),
                onTap: () async {
                  if (!n.read) {
                    await ref.read(firestoreServiceProvider).markNotificationRead(n.id);
                  }
                  if (n.href != null && context.mounted) {
                    context.push(n.href!);
                  }
                },
              );
            },
          );
        },
          )),
        ],
      ),
    );
  }
}