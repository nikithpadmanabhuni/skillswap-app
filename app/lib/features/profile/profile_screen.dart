import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meAsync = ref.watch(myProfileProvider);
    final sessions = ref.watch(mySessionsProvider).valueOrNull ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('My profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: meAsync.when(
        loading: () => const LoadingView(),
        error: (_, __) => const ErrorView(message: 'Could not load your profile.'),
        data: (me) {
          if (me == null) return const LoadingView();
          final completed = sessions.where((s) => s.status == 'reviewed').length;
          final badges = _badges(me, completed);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      UserAvatar(name: me.name, avatarUrl: me.avatarUrl, size: 84),
                      const SizedBox(height: 14),
                      Text(me.name.isEmpty ? 'Student' : me.name,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.ink)),
                      const SizedBox(height: 4),
                      Text(
                        [if (me.major.isNotEmpty) me.major, me.campus].join(' · '),
                        style: const TextStyle(color: AppColors.inkMuted),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          RatingStars(rating: me.rating),
                          const SizedBox(width: 8),
                          Text(
                            me.reviewCount == 0
                                ? 'No reviews yet'
                                : '${me.rating.toStringAsFixed(1)} · ${me.reviewCount} reviews',
                            style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.inkSecondary),
                          ),
                        ],
                      ),
                      if (me.bio.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(me.bio, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.inkSecondary, height: 1.5)),
                      ],
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _Stat(label: 'Hours taught', value: fmtHours(me.hoursTaught)),
                          _Stat(label: 'Hours learned', value: fmtHours(me.hoursLearned)),
                          _Stat(label: 'Sessions done', value: '$completed'),
                        ],
                      ),
                      const SizedBox(height: 18),
                      OutlinedButton.icon(
                        onPressed: () => context.push('/profile/edit'),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit profile'),
                      ),
                    ],
                  ),
                ),
              ),
              if (badges.isNotEmpty) ...[
                const SizedBox(height: 20),
                const _Title('Badges'),
                Wrap(spacing: 10, runSpacing: 10, children: badges.map((b) => _BadgeChip(badge: b)).toList()),
              ],
              const SizedBox(height: 20),
              const _Title('Skills I teach'),
              if (me.skillsOffered.isEmpty)
                const _Muted('None yet — edit your profile to add what you can teach.')
              else
                Wrap(spacing: 8, runSpacing: 8, children: me.skillsOffered.map((s) => SkillChip(skill: s)).toList()),
              const SizedBox(height: 16),
              const _Title('Skills I want to learn'),
              if (me.skillsWanted.isEmpty)
                const _Muted('None yet — edit your profile to add learning goals.')
              else
                Wrap(spacing: 8, runSpacing: 8, children: me.skillsWanted.map((s) => SkillChip(skill: s)).toList()),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  List<(String, IconData, Color)> _badges(UserDoc me, int completedSessions) {
    final badges = <(String, IconData, Color)>[];
    if (me.hoursTaught >= kMasterTutorHours) {
      badges.add(('Master Tutor', Icons.workspace_premium_outlined, AppColors.violet));
    }
    if (me.rating >= kFiveStarRating && me.reviewCount >= 3) {
      badges.add(('Five-Star Teacher', Icons.star_rounded, AppColors.amber));
    }
    final categories = me.skillsOffered.map((s) => s.category).toSet();
    if (categories.length >= kMultiDisciplineCategories) {
      badges.add(('Multi-Discipline', Icons.hub_outlined, AppColors.ocean));
    }
    if (completedSessions >= 1) {
      badges.add(('First Swap', Icons.swap_horiz_rounded, AppColors.emerald));
    }
    if (me.hoursLearned >= 5) {
      badges.add(('Curious Mind', Icons.lightbulb_outline_rounded, AppColors.cyan));
    }
    return badges;
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({required this.badge});

  final (String, IconData, Color) badge;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: badge.$3.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: badge.$3.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(badge.$2, size: 18, color: badge.$3),
            const SizedBox(width: 7),
            Text(badge.$1, style: TextStyle(fontWeight: FontWeight.w700, color: badge.$3)),
          ],
        ),
      );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.brand)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.hint, fontWeight: FontWeight.w600)),
        ],
      );
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
      );
}

class _Muted extends StatelessWidget {
  const _Muted(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(color: AppColors.hint)),
      );
}
