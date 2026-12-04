import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_service.dart';
import '../data/firestore_service.dart';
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

/// Simple swap matches: peer offers a skill whose title/category matches
/// something I want; mutual when I offer something they want.
List<SwapMatch> computeMatches(UserDoc me, List<PublicProfile> peers) {
  bool titlesMatch(Skill a, Skill b) {
    final ta = a.title.trim().toLowerCase();
    final tb = b.title.trim().toLowerCase();
    if (ta.isEmpty || tb.isEmpty) return false;
    return ta == tb || ta.contains(tb) || tb.contains(ta) || a.category == b.category;
  }

  final matches = <SwapMatch>[];
  for (final peer in peers) {
    Skill? offer;
    for (final o in peer.skillsOffered) {
      if (me.skillsWanted.any((w) => titlesMatch(o, w))) {
        offer = o;
        break;
      }
    }
    if (offer == null) continue;
    Skill? want;
    for (final w in peer.skillsWanted) {
      if (me.skillsOffered.any((o) => titlesMatch(o, w))) {
        want = w;
        break;
      }
    }
    final mutual = want != null;
    matches.add(SwapMatch(
      peer: peer,
      matchedOfferSkill: offer,
      matchedWantSkill: want,
      isMutual: mutual,
      matchPercentage: mutual ? 95 : 75,
    ));
  }
  matches.sort((a, b) => b.matchPercentage.compareTo(a.matchPercentage));
  return matches;
}
