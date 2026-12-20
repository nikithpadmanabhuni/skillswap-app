import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  String _query = '';
  String? _category;
  bool _matchingTab = true; // website opens on Matching

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(myProfileProvider).valueOrNull;
    final profilesAsync = ref.watch(publicProfilesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore skills'),
        actions: [
          IconButton(
            icon: const Icon(Icons.smart_toy_outlined),
            tooltip: 'Help assistant',
            onPressed: () => context.push('/assistant'),
          ),
          IconButton(
            icon: const Icon(Icons.emoji_events_outlined),
            tooltip: 'Top teachers',
            onPressed: () => context.push('/leaderboard'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Search skills or students…',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Matching'), icon: Icon(Icons.swap_horiz_rounded)),
                ButtonSegment(value: false, label: Text('All users'), icon: Icon(Icons.people_outline_rounded)),
              ],
              selected: {_matchingTab},
              onSelectionChanged: (v) => setState(() => _matchingTab = v.first),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _category == null,
                  onSelected: (_) => setState(() => _category = null),
                ),
                const SizedBox(width: 8),
                for (final c in kSkillCategories) ...[
                  ChoiceChip(
                    label: Text(kCategoryLabels[c]!),
                    selected: _category == c,
                    onSelected: (sel) => setState(() => _category = sel ? c : null),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: profilesAsync.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(
                message: 'Could not load students. Check your connection.',
                onRetry: () => ref.invalidate(publicProfilesProvider),
              ),
              data: (all) {
                final peers = peersExcept(all, me?.id);
                final matches = me == null ? const <SwapMatch>[] : computeMatches(me, peers);

                var filtered = peers.where((p) {
                  if (_category != null &&
                      !p.skillsOffered.any((s) => s.category == _category)) {
                    return false;
                  }
                  if (_query.isEmpty) return true;
                  final hay = [
                    p.name,
                    p.major,
                    ...p.skillsOffered.map((s) => s.title),
                    ...p.skillsWanted.map((s) => s.title),
                  ].join(' ').toLowerCase();
                  return hay.contains(_query);
                }).toList();

                if (_matchingTab) {
                  final visible = matches.where((m) =>
                      (_category == null || m.peer.skillsOffered.any((sk) => sk.category == _category)) &&
                      (_query.isEmpty || filtered.any((p) => p.id == m.peer.id))).toList();
                  if (visible.isEmpty) {
                    return const EmptyState(
                      icon: Icons.swap_horiz_rounded,
                      title: 'No matches yet',
                      subtitle: 'Add skills you teach and want to learn on your profile — matches appear here. Or browse All users.',
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      const _SectionTitle('Best matches for you'),
                      for (final m in visible)
                        _PeerCard(
                          peer: m.peer,
                          badge: m.isMutual ? 'Mutual swap · ${m.matchPercentage}%' : '${m.matchPercentage}% match',
                          highlightSkill: m.matchedOfferSkill,
                          reasoning: m.reasoning,
                        ),
                    ],
                  );
                }
                if (filtered.isEmpty) {
                  return const EmptyState(
                    icon: Icons.school_outlined,
                    title: 'No students found',
                    subtitle: 'Try a different search — or be the first to list a skill on your profile.',
                  );
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    const _SectionTitle('All users'),
                    for (final p in filtered) _PeerCard(peer: p),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 10),
        child: Text(text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
      );
}

class _PeerCard extends StatelessWidget {
  const _PeerCard({required this.peer, this.badge, this.highlightSkill, this.reasoning});

  final PublicProfile peer;
  final String? badge;
  final Skill? highlightSkill;
  final String? reasoning;

  @override
  Widget build(BuildContext context) {
    final skills = peer.skillsOffered;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => context.push('/u/${peer.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UserAvatar(name: peer.name, avatarUrl: peer.avatarUrl, size: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(peer.name.isEmpty ? 'Student' : peer.name,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text(
                          [if (peer.major.isNotEmpty) peer.major, peer.campus].join(' · '),
                          style: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            RatingStars(rating: peer.rating, size: 14),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                peer.reviewCount == 0
                                    ? 'New'
                                    : '${peer.rating.toStringAsFixed(1)} (${peer.reviewCount})',
                                style: const TextStyle(fontSize: 12, color: AppColors.inkMuted, fontWeight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Icon(Icons.schedule_rounded, size: 14, color: AppColors.hint),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text('${fmtHours(peer.hoursTaught)}h taught',
                                  style: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.emerald.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(badge!,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.success)),
                    ),
                ],
              ),
              if (highlightSkill != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.brand.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.swap_horiz_rounded, color: AppColors.brand, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Matched skill: ${highlightSkill!.title}',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.brand),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (reasoning != null && reasoning!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(reasoning!, style: const TextStyle(fontSize: 13, color: AppColors.inkMuted, height: 1.35)),
              ],
              if (skills.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: skills.take(4).map((s) => SkillChip(skill: s)).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
