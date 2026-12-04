import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

class SessionsScreen extends ConsumerWidget {
  const SessionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myProfileProvider).valueOrNull;
    final sessionsAsync = ref.watch(mySessionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My sessions')),
      body: sessionsAsync.when(
        loading: () => const LoadingView(),
        error: (_, __) => ErrorView(
          message: 'Could not load your sessions.',
          onRetry: () => ref.invalidate(mySessionsProvider),
        ),
        data: (sessions) {
          if (me == null) return const LoadingView();
          if (sessions.isEmpty) {
            return const EmptyState(
              icon: Icons.swap_horiz_rounded,
              title: 'No sessions yet',
              subtitle: 'Find a student in Explore and propose your first free swap.',
            );
          }
          final pending = sessions.where((s) => s.status == 'pending').toList();
          final active = sessions
              .where((s) => ['accepted', 'scheduled'].contains(s.status))
              .toList();
          final done = sessions
              .where((s) => ['completed', 'reviewed', 'declined'].contains(s.status))
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            children: [
              if (pending.isNotEmpty) ...[
                _Section('Pending', pending.length),
                for (final s in pending) _SessionCard(session: s, myId: me.id),
              ],
              if (active.isNotEmpty) ...[
                _Section('Upcoming', active.length),
                for (final s in active) _SessionCard(session: s, myId: me.id),
              ],
              if (done.isNotEmpty) ...[
                _Section('Past', done.length),
                for (final s in done) _SessionCard(session: s, myId: me.id),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.count);

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 10),
        child: Text('$title · $count',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
      );
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.session, required this.myId});

  final SessionDoc session;
  final String myId;

  @override
  Widget build(BuildContext context) {
    final iTeach = session.iAmTeacher(myId);
    final needsMyAction = session.status == 'pending' && iTeach;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/sessions/${session.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UserAvatar(name: session.otherName(myId), size: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.requestedSkillTitle,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          iTeach
                              ? 'You teach ${session.studentName}'
                              : '${session.teacherName} teaches you',
                          style: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  StatusPill(status: session.status),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.schedule_rounded, size: 15, color: AppColors.hint),
                  const SizedBox(width: 4),
                  Text(
                    session.scheduledDateTime != null
                        ? prettyDateTime(session.scheduledDateTime!)
                        : 'Time not set',
                    style: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
                  ),
                  const SizedBox(width: 14),
                  const Icon(Icons.timelapse_rounded, size: 15, color: AppColors.hint),
                  const SizedBox(width: 4),
                  Text('${fmtHours(session.durationHours)}h', style: const TextStyle(fontSize: 13, color: AppColors.inkMuted)),
                  if (session.location.isNotEmpty) ...[
                    const SizedBox(width: 14),
                    const Icon(Icons.place_outlined, size: 15, color: AppColors.hint),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(session.location,
                          style: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ],
              ),
              if (needsMyAction) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.notifications_active_outlined, size: 17, color: AppColors.warning),
                      SizedBox(width: 8),
                      Text('Waiting for your response',
                          style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.warning, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
