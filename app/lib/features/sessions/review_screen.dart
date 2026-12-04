import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  double _rating = 5;
  final _comment = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final me = ref.read(myProfileProvider).valueOrNull;
    final sessions = ref.read(mySessionsProvider).valueOrNull ?? const [];
    final session = sessions.where((s) => s.id == widget.sessionId).firstOrNull;
    if (me == null || session == null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(firestoreServiceProvider)
          .submitReview(session, me, _rating, _comment.text.trim());
      if (mounted) {
        showSnack(context, 'Review submitted — session closed!');
        context.go('/sessions/${session.id}');
      }
    } catch (e) {
      if (mounted) showSnack(context, e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider).valueOrNull;
    final sessions = ref.watch(mySessionsProvider).valueOrNull ?? const [];
    final session = sessions.where((s) => s.id == widget.sessionId).firstOrNull;
    final otherName = (me != null && session != null) ? session.otherName(me.id) : '';

    return Scaffold(
      appBar: AppBar(title: const Text('Leave a review')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'How was your ${session?.requestedSkillTitle ?? ''} session with $otherName?',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.3),
              ),
              const SizedBox(height: 8),
              const Text(
                'Reviews build reputation on SkillSwap. Submitting closes the session and records the hours for both of you.',
                style: TextStyle(color: AppColors.inkMuted, height: 1.45),
              ),
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      iconSize: 44,
                      icon: Icon(
                        _rating >= i ? Icons.star_rounded : Icons.star_border_rounded,
                        color: AppColors.amber,
                      ),
                      onPressed: () => setState(() => _rating = i.toDouble()),
                    ),
                ],
              ),
              Center(
                child: Text(
                  '${_rating.toInt()} / 5',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink),
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _comment,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Comment (optional)',
                  hintText: 'What did you learn? Would you swap again?',
                ),
              ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Text('Submit review'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
