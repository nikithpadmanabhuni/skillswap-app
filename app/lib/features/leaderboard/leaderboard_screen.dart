import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../state/providers.dart';
import '../../widgets/common.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilesAsync = ref.watch(publicProfilesProvider);
    final myId = ref.watch(myProfileProvider).valueOrNull?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('Top teachers')),
      body: profilesAsync.when(
        loading: () => const LoadingView(),
        error: (_, __) => ErrorView(
          message: 'Could not load the leaderboard.',
          onRetry: () => ref.invalidate(publicProfilesProvider),
        ),
        data: (all) {
          final ranked = topTeachers(all).where((p) => p.hoursTaught > 0).toList();
          if (ranked.isEmpty) {
            return const EmptyState(
              icon: Icons.emoji_events_outlined,
              title: 'No teachers ranked yet',
              subtitle: 'Teach your first session and climb the board — hours taught decide the ranking.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            itemCount: ranked.length,
            itemBuilder: (context, i) {
              final p = ranked[i];
              final rank = i + 1;
              final medal = switch (rank) {
                1 => AppColors.amber,
                2 => const Color(0xFF94A3B8),
                3 => const Color(0xFFB45309),
                _ => AppColors.hint,
              };
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 30,
                        child: Text('$rank',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: medal)),
                      ),
                      UserAvatar(name: p.name, avatarUrl: p.avatarUrl, size: 46),
                    ],
                  ),
                  title: Text(
                    p.id == myId ? '${p.name} (you)' : p.name,
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink),
                  ),
                  subtitle: Row(
                    children: [
                      RatingStars(rating: p.rating, size: 13),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text('${p.rating.toStringAsFixed(1)} · ${p.reviewCount} reviews',
                            style: const TextStyle(fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${fmtHours(p.hoursTaught)}h',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.brand)),
                      const Text('taught', style: TextStyle(fontSize: 11, color: AppColors.hint)),
                    ],
                  ),
                  onTap: () => context.push('/u/${p.id}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
