import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

class PeerProfileScreen extends ConsumerWidget {
  const PeerProfileScreen({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(publicProfilesProvider).valueOrNull ?? const [];
    final peer = profiles.where((p) => p.id == userId).firstOrNull;
    final me = ref.watch(myProfileProvider).valueOrNull;
    final isMe = me?.id == userId;

    if (peer == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: const EmptyState(icon: Icons.person_off_outlined, title: 'Student not found'),
      );
    }

    final reviewsAsync = ref.watch(reviewsForProvider(userId));

    return Scaffold(
      appBar: AppBar(title: Text(peer.name.isEmpty ? 'Student' : peer.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  UserAvatar(name: peer.name, avatarUrl: peer.avatarUrl, size: 84),
                  const SizedBox(height: 14),
                  Text(peer.name.isEmpty ? 'Student' : peer.name,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.ink)),
                  const SizedBox(height: 4),
                  Text(
                    [if (peer.major.isNotEmpty) peer.major, peer.campus].join(' · '),
                    style: const TextStyle(color: AppColors.inkMuted),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      RatingStars(rating: peer.rating),
                      const SizedBox(width: 8),
                      Text(
                        peer.reviewCount == 0 ? 'No reviews yet' : '${peer.rating.toStringAsFixed(1)} · ${peer.reviewCount} reviews',
                        style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.inkSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _Stat(label: 'Hours taught', value: fmtHours(peer.hoursTaught)),
                      _Stat(label: 'Hours learned', value: fmtHours(peer.hoursLearned)),
                      _Stat(label: 'Skills', value: '${peer.skillsOffered.length}'),
                    ],
                  ),
                  if (peer.bio.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(peer.bio, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.inkSecondary, height: 1.5)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const _Title('Can teach'),
          if (peer.skillsOffered.isEmpty)
            const _Muted('No teaching skills listed yet.')
          else
            for (final s in peer.skillsOffered) _SkillTile(skill: s),
          const SizedBox(height: 16),
          const _Title('Wants to learn'),
          if (peer.skillsWanted.isEmpty)
            const _Muted('No learning goals listed yet.')
          else
            Wrap(spacing: 8, runSpacing: 8, children: peer.skillsWanted.map((s) => SkillChip(skill: s)).toList()),
          if (peer.availability.isNotEmpty) ...[
            const SizedBox(height: 16),
            const _Title('Availability'),
            Wrap(spacing: 8, runSpacing: 8, children: peer.availability.map((a) => Chip(label: Text(a))).toList()),
          ],
          const SizedBox(height: 20),
          const _Title('Reviews'),
          reviewsAsync.when(
            loading: () => const Padding(padding: EdgeInsets.all(16), child: LoadingView()),
            error: (_, __) => const _Muted('Could not load reviews.'),
            data: (reviews) => reviews.isEmpty
                ? const _Muted('No reviews yet — be the first to swap with them!')
                : Column(
                    children: [
                      for (final r in reviews)
                        Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: UserAvatar(name: r.reviewerName, size: 40),
                            title: Row(
                              children: [
                                Expanded(child: Text(r.reviewerName, style: const TextStyle(fontWeight: FontWeight.w700))),
                                RatingStars(rating: r.rating, size: 13),
                              ],
                            ),
                            subtitle: Text([
                              if (r.skillName.isNotEmpty) r.skillName,
                              if (r.comment.isNotEmpty) r.comment,
                            ].join('\n')),
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 24),
          if (!isMe)
            FilledButton.icon(
              onPressed: () => context.push('/u/$userId/propose'),
              icon: const Icon(Icons.swap_horiz_rounded),
              label: const Text('Propose a swap'),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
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

class _SkillTile extends StatelessWidget {
  const _SkillTile({required this.skill});

  final Skill skill;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.brand.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.school_outlined, color: AppColors.brand),
        ),
        title: Text(skill.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(
          '${kCategoryLabels[skill.category] ?? skill.category} · ${kLevelLabels[skill.level] ?? skill.level}'
          '${skill.description.isEmpty ? '' : '\n${skill.description}'}',
        ),
        isThreeLine: skill.description.isNotEmpty,
      ),
    );
  }
}
