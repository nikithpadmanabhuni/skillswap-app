import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_service.dart';
import '../data/firestore_service.dart';
import '../core/constants.dart';
import '../data/models.dart';

final firestoreServiceProvider = Provider<FirestoreService>((ref) => FirestoreService());

final authServiceProvider = Provider<AuthService>(
    (ref) => AuthService(ref.watch(firestoreServiceProvider)));

final authStateProvider = StreamProvider<User?>(
    (ref) => ref.watch(authServiceProvider).authState);

/// Live `users/{uid}` document for the signed-in user.
final myProfileProvider = StreamProvider<UserDoc?>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(null);
  return ref.watch(firestoreServiceProvider).watchUser(user.uid);
});

final publicProfilesProvider = StreamProvider<List<PublicProfile>>(
    (ref) => ref.watch(firestoreServiceProvider).watchPublicProfiles());

final skillListingsProvider = StreamProvider<List<SkillListing>>(
    (ref) => ref.watch(firestoreServiceProvider).watchSkillListings());

final mySessionsProvider = StreamProvider<List<SessionDoc>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(const []);
  return ref.watch(firestoreServiceProvider).watchMySessions(user.uid);
});

final notificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final user = ref.watch(authStateProvider).valueOrNull;
  if (user == null) return Stream.value(const []);
  return ref.watch(firestoreServiceProvider).watchNotifications(user.uid);
});

final unreadNotificationsProvider = Provider<int>((ref) {
  final list = ref.watch(notificationsProvider).valueOrNull ?? const [];
  return list.where((n) => !n.read).length;
});

final threadProvider = StreamProvider.family<List<MessageDoc>, String>(
    (ref, sessionId) => ref.watch(firestoreServiceProvider).watchThread(sessionId));

final reviewsForProvider = FutureProvider.family<List<Review>, String>(
    (ref, userId) => ref.watch(firestoreServiceProvider).loadReviewsFor(userId));

/// Everyone but me, active only.
List<PublicProfile> peersExcept(List<PublicProfile> all, String? uid) =>
    all.where((p) => p.id != uid && p.status == 'active').toList();

/// Leaderboard: most hours taught.
List<PublicProfile> topTeachers(List<PublicProfile> all) {
  final list = all.where((p) => p.status == 'active').toList()
    ..sort((a, b) {
      final c = b.hoursTaught.compareTo(a.hoursTaught);
      if (c != 0) return c;
      final r = b.rating.compareTo(a.rating);
      return r != 0 ? r : a.id.compareTo(b.id);
    });
  return list;
}

/// Swap matches — exact port of web `matches.ts` (aliases, scoring, order).
const _skillAliases = <String, String>{
  'ai': 'artificial intelligence',
  'ml': 'machine learning',
  'js': 'javascript',
  'reactjs': 'react',
  'react.js': 'react',
  'nodejs': 'node',
  'node.js': 'node',
  'ts': 'typescript',
  'py': 'python',
  'cpp': 'c++',
  'c plus plus': 'c++',
  'csharp': 'c#',
  'c sharp': 'c#',
  'dsa': 'data structures',
  'ui ux': 'ui/ux',
  'uiux': 'ui/ux',
};

String normalizeSkillTitle(String title) {
  final t = title.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  return _skillAliases[t] ?? t;
}

List<SwapMatch> computeMatches(UserDoc me, List<PublicProfile> peers) {
  final myOffers = me.skillsOffered.map((s) => normalizeSkillTitle(s.title)).toList();
  final myWants = me.skillsWanted.map((s) => normalizeSkillTitle(s.title)).toList();
  final matches = <SwapMatch>[];
  for (final peer in peers) {
    Skill? theyOffer, theyWant;
    for (final s in peer.skillsOffered) {
      if (myWants.contains(normalizeSkillTitle(s.title))) { theyOffer = s; break; }
    }
    for (final s in peer.skillsWanted) {
      if (myOffers.contains(normalizeSkillTitle(s.title))) { theyWant = s; break; }
    }
    final sameCampus = peer.campus == me.campus;
    final first = peer.name.split(' ').first;
    if (theyOffer != null && theyWant != null) {
      matches.add(SwapMatch(peer: peer, matchedOfferSkill: theyOffer, matchedWantSkill: theyWant,
        isMutual: true, matchPercentage: 95 + (peer.rating >= 4.8 ? 5 : 0), sameCampus: sameCampus,
        reasoning: 'Direct swap: $first teaches you ${theyOffer.title} and wants to learn ${theyWant.title}, which you offer.${sameCampus ? ' Same campus.' : ''}'));
    } else if (theyOffer != null) {
      matches.add(SwapMatch(peer: peer, matchedOfferSkill: theyOffer, isMutual: false,
        matchPercentage: (75 + 15 * (peer.rating / 5)).round(), sameCampus: sameCampus,
        reasoning: 'Teaches ${theyOffer.title}, which is on your want list. Book a session to learn it.${sameCampus ? ' Same campus.' : ''}'));
    } else if (theyWant != null) {
      matches.add(SwapMatch(peer: peer, matchedOfferSkill: theyWant, isMutual: false,
        matchPercentage: (75 + 15 * (peer.rating / 5)).round(), sameCampus: sameCampus,
        reasoning: 'Wants to learn ${theyWant.title}, which you teach. Teach a session and build your rating.${sameCampus ? ' Same campus.' : ''}'));
    } else {
      final myCats = {...me.skillsOffered.map((s) => s.category), ...me.skillsWanted.map((s) => s.category)};
      Skill? shared;
      for (final s in peer.skillsOffered) { if (myCats.contains(s.category)) { shared = s; break; } }
      if (shared != null) {
        matches.add(SwapMatch(peer: peer, matchedOfferSkill: shared, isMutual: false,
          matchPercentage: (60 + 10 * (peer.rating / 5)).round(), sameCampus: sameCampus,
          reasoning: 'Also active in ${kCategoryLabels[shared.category] ?? shared.category} — teaches ${shared.title}. No direct skill overlap yet.${sameCampus ? ' Same campus.' : ''}'));
      }
    }
  }
  matches.sort((a, b) {
    if (a.isMutual != b.isMutual) return a.isMutual ? -1 : 1;
    if (a.matchPercentage != b.matchPercentage) return b.matchPercentage.compareTo(a.matchPercentage);
    return a.peer.id.compareTo(b.peer.id);
  });
  return matches;
}
