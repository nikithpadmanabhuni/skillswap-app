import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

class SessionDetailScreen extends ConsumerStatefulWidget {
  const SessionDetailScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<SessionDetailScreen> createState() => _SessionDetailScreenState();
}

class _SessionDetailScreenState extends ConsumerState<SessionDetailScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String doneMsg) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showSnack(context, doneMsg);
    } catch (e) {
      if (mounted) showSnack(context, 'Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _schedule(SessionDoc session, UserDoc me) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 16, minute: 0));
    if (time == null || !mounted) return;
    final when = DateTime(date.year, date.month, date.day, time.hour, time.minute);

    final whereController = TextEditingController(text: session.location);
    final where = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Where will you meet?'),
        content: TextField(
          controller: whereController,
          decoration: const InputDecoration(labelText: 'Location', hintText: 'e.g. Block C, Room 204'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, whereController.text.trim()),
            child: const Text('Schedule'),
          ),
        ],
      ),
    );
    if (where == null || !mounted) return;
    await _run(
      () => ref.read(firestoreServiceProvider).scheduleSession(
          session, when.toUtc().toIso8601String(), where, me),
      'Session scheduled for ${DateFormat('EEE d MMM, h:mm a').format(when)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider).valueOrNull;
    final sessions = ref.watch(mySessionsProvider).valueOrNull ?? const [];
    final session = sessions.where((s) => s.id == widget.sessionId).firstOrNull;

    if (me == null || session == null) {
      return Scaffold(appBar: AppBar(title: const Text('Session')), body: const LoadingView());
    }

    final iTeach = session.iAmTeacher(me.id);
    final otherName = session.otherName(me.id);

    return Scaffold(
      appBar: AppBar(title: Text(session.requestedSkillTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(session.requestedSkillTitle,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.ink)),
                      ),
                      StatusPill(status: session.status),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _Row(icon: Icons.school_outlined, label: 'Teacher', value: session.teacherName),
                  _Row(icon: Icons.person_outline_rounded, label: 'Student', value: session.studentName),
                  if (session.offeredSkillTitle != null && session.offeredSkillTitle!.isNotEmpty)
                    _Row(icon: Icons.swap_horiz_rounded, label: 'In return', value: session.offeredSkillTitle!),
                  _Row(
                    icon: Icons.calendar_month_outlined,
                    label: 'When',
                    value: session.scheduledDateTime != null
                        ? prettyDateTime(session.scheduledDateTime!)
                        : 'Not scheduled yet',
                  ),
                  _Row(icon: Icons.timelapse_rounded, label: 'Duration', value: '${fmtHours(session.durationHours)} hour${session.durationHours == 1 ? '' : 's'}'),
                  _Row(icon: Icons.place_outlined, label: 'Where', value: session.location.isEmpty ? 'To be confirmed' : session.location),
                  if (session.notes.isNotEmpty)
                    _Row(icon: Icons.sticky_note_2_outlined, label: 'Notes', value: session.notes),
                  _Row(icon: Icons.payments_outlined, label: 'Price', value: 'Free'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (const {'accepted', 'scheduled', 'completed', 'reviewed'}.contains(session.status))
            FilledButton.icon(
              onPressed: () => context.push('/messages/${session.id}'),
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              label: Text('Chat with $otherName'),
            )
          else
            const _InfoBox(
              icon: Icons.lock_outline_rounded,
              text: 'Chat (photos & files) opens after the request is accepted.',
            ),
          const SizedBox(height: 20),
          ..._actions(context, session, me, iTeach),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => context.push('/u/${session.otherId(me.id)}'),
            icon: const Icon(Icons.person_outline_rounded),
            label: Text('View $otherName\'s profile'),
          ),
        ],
      ),
    );
  }

  List<Widget> _actions(BuildContext context, SessionDoc session, UserDoc me, bool iTeach) {
    final svc = ref.read(firestoreServiceProvider);
    switch (session.status) {
      case 'pending':
        if (iTeach) {
          return [
            FilledButton.icon(
              onPressed: _busy ? null : () => _run(() => svc.transitionSession(session, 'accepted', me), 'Request accepted!'),
              icon: const Icon(Icons.check_rounded),
              label: const Text('Accept request'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _run(() => svc.transitionSession(session, 'declined', me), 'Request declined.'),
              icon: const Icon(Icons.close_rounded, color: AppColors.danger),
              label: const Text('Decline', style: TextStyle(color: AppColors.danger)),
            ),
          ];
        }
        return [
          const _InfoBox(
            icon: Icons.hourglass_top_rounded,
            text: 'Waiting for the teacher to accept. Chat opens after acceptance.',
          ),
        ];
      case 'accepted':
        return [
          FilledButton.icon(
            onPressed: _busy ? null : () => _schedule(session, me),
            icon: const Icon(Icons.calendar_month_outlined),
            label: const Text('Schedule time & place'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _run(() => svc.transitionSession(session, 'completed', me), 'Marked complete — leave a review!'),
            icon: const Icon(Icons.task_alt_rounded),
            label: const Text('Mark as completed'),
          ),
        ];
      case 'scheduled':
        return [
          FilledButton.icon(
            onPressed: _busy ? null : () => _run(() => svc.transitionSession(session, 'completed', me), 'Marked complete — leave a review!'),
            icon: const Icon(Icons.task_alt_rounded),
            label: const Text('Mark as completed'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _schedule(session, me),
            icon: const Icon(Icons.edit_calendar_outlined),
            label: const Text('Reschedule'),
          ),
        ];
      case 'completed':
        return [
          FilledButton.icon(
            onPressed: () => context.push('/sessions/${session.id}/review'),
            icon: const Icon(Icons.star_outline_rounded),
            label: const Text('Leave a review to finish'),
          ),
        ];
      case 'reviewed':
        return [
          const _InfoBox(
            icon: Icons.verified_outlined,
            text: 'This session is complete and reviewed. Reputation updated for both of you.',
          ),
        ];
      case 'declined':
        return [
          const _InfoBox(icon: Icons.cancel_outlined, text: 'This request was declined.'),
        ];
      default:
        return const [];
    }
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 19, color: AppColors.hint),
            const SizedBox(width: 10),
            SizedBox(width: 86, child: Text(label, style: const TextStyle(color: AppColors.hint, fontWeight: FontWeight.w600))),
            Expanded(child: Text(value, style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w600))),
          ],
        ),
      );
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.brand.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.brand),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(color: AppColors.inkSecondary, height: 1.4))),
          ],
        ),
      );
}
