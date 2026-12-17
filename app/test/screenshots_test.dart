// Renders real app screens to PNG for the store listings (golden files).
// Run: flutter test --update-goldens test/screenshots_test.dart
// Output: test/goldens/*.png at 1080x1920.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillswap_campus/core/theme.dart';
import 'package:skillswap_campus/data/models.dart';
import 'package:skillswap_campus/features/auth/login_screen.dart';
import 'package:skillswap_campus/features/explore/explore_screen.dart';
import 'package:skillswap_campus/features/explore/peer_profile_screen.dart';
import 'package:skillswap_campus/features/leaderboard/leaderboard_screen.dart';
import 'package:skillswap_campus/features/messages/chat_screen.dart';
import 'package:skillswap_campus/features/notifications/notifications_screen.dart';
import 'package:skillswap_campus/features/profile/profile_screen.dart';
import 'package:skillswap_campus/features/sessions/sessions_screen.dart';
import 'package:skillswap_campus/features/studio/studio_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skillswap_campus/state/providers.dart';

const _fontsDir = '/home/hatch/toolchains/flutter/bin/cache/artifacts/material_fonts';

Future<void> _loadFonts() async {
  final roboto = FontLoader('Roboto')
    ..addFont(File('$_fontsDir/Roboto-Regular.ttf').readAsBytes().then(ByteData.sublistView))
    ..addFont(File('$_fontsDir/Roboto-Bold.ttf').readAsBytes().then(ByteData.sublistView));
  await roboto.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(File('$_fontsDir/MaterialIcons-Regular.otf').readAsBytes().then(ByteData.sublistView));
  await icons.load();
}

Skill _skill(String id, String title, String cat, String level, [String desc = '']) =>
    Skill(id: id, title: title, category: cat, level: level, description: desc);

final _me = UserDoc(
  id: 'me',
  name: 'Nikith Padmanabhuni',
  major: 'B.Tech CSE',
  bio: 'Web & App Developer — Building with AI. I teach Flutter and web development.',
  rating: 4.9,
  ratingSum: 49,
  reviewCount: 10,
  hoursTaught: 24,
  hoursLearned: 9,
  skillsOffered: [
    _skill('a', 'Flutter', 'tech', 'expert', 'Build real Android apps with Firebase.'),
    _skill('b', 'Web Development', 'tech', 'expert'),
  ],
  skillsWanted: [_skill('c', 'Guitar', 'music', 'beginner')],
  onboarded: true,
  joinedAt: '2026-11-01T00:00:00.000Z',
);

PublicProfile _peer(String id, String name, String major, double rating, int reviews,
        double taught, List<Skill> offered, List<Skill> wanted, [String bio = '']) =>
    PublicProfile(
      id: id,
      name: name,
      campus: 'your campus',
      major: major,
      bio: bio,
      rating: rating,
      reviewCount: reviews,
      hoursTaught: taught,
      hoursLearned: 4,
      skillsOffered: offered,
      skillsWanted: wanted,
      status: 'active',
    );

final _peers = [
  _peer('p1', 'Ananya Sharma', 'ECE', 4.8, 12, 31,
      [_skill('s1', 'Guitar', 'music', 'expert', 'Chords, fingerstyle and your first songs.')],
      [_skill('w1', 'Python', 'tech', 'beginner')],
      'Final-year ECE. Music club lead — happy to teach guitar basics.'),
  _peer('p2', 'Rahul Verma', 'CSE', 4.9, 18, 42,
      [_skill('s2', 'Python', 'tech', 'expert', 'Python from zero to projects.')],
      [_skill('w2', 'Flutter', 'tech', 'intermediate')]),
  _peer('p3', 'Priya Nair', 'Design', 5.0, 7, 15,
      [_skill('s3', 'Photoshop', 'arts', 'expert'), _skill('s4', 'Figma', 'arts', 'intermediate')],
      [_skill('w3', 'Spanish', 'languages', 'beginner')]),
  _peer('p4', 'Kiran Reddy', 'MECH', 4.7, 9, 20,
      [_skill('s5', 'Spanish', 'languages', 'intermediate', 'Conversational Spanish for beginners.')],
      [_skill('w4', 'Web Development', 'tech', 'beginner')]),
];

final _sessions = [
  SessionDoc(
    id: 'sess1',
    requesterId: 'me',
    providerId: 'p1',
    teacherName: 'Ananya Sharma',
    studentName: 'Nikith Padmanabhuni',
    requestedSkillTitle: 'Guitar',
    offeredSkillTitle: 'Flutter',
    scheduledDateTime: '2026-12-06T16:00:00.000Z',
    location: 'Library, Block C',
    status: 'scheduled',
    durationHours: 1,
    participantIds: const ['me', 'p1'],
    createdAt: '2026-12-03T10:00:00.000Z',
    lastMessageText: 'Perfect, see you at the library!',
    lastMessageAt: '2026-12-04T09:30:00.000Z',
    lastMessageSenderId: 'p1',
    lastMessageSenderName: 'Ananya Sharma',
    lastMessageIsSystem: false,
  ),
  SessionDoc(
    id: 'sess2',
    requesterId: 'p2',
    providerId: 'me',
    teacherName: 'Nikith Padmanabhuni',
    studentName: 'Rahul Verma',
    requestedSkillTitle: 'Flutter',
    status: 'pending',
    durationHours: 1.5,
    participantIds: const ['p2', 'me'],
    createdAt: '2026-12-04T08:00:00.000Z',
    lastMessageText: 'Rahul Verma proposed a swap: Flutter.',
    lastMessageAt: '2026-12-04T08:00:00.000Z',
  ),
];

final _messages = [
  const MessageDoc(id: 'm0', sessionId: 'sess1', senderId: 'system', senderName: 'SkillSwap',
      text: 'Nikith Padmanabhuni proposed a swap: Guitar.', timestamp: '2026-12-03T10:00:00.000Z',
      isSystemEvent: true, participantIds: ['me', 'p1']),
  const MessageDoc(id: 'm1', sessionId: 'sess1', senderId: 'me', senderName: 'Nikith Padmanabhuni',
      text: 'Hi Ananya! I have always wanted to learn guitar. I can teach you Flutter in return.',
      timestamp: '2026-12-03T10:05:00.000Z', participantIds: ['me', 'p1']),
  const MessageDoc(id: 'm2', sessionId: 'sess1', senderId: 'p1', senderName: 'Ananya Sharma',
      text: 'Sounds great! Let us start with basic chords this week.',
      timestamp: '2026-12-03T10:12:00.000Z', participantIds: ['me', 'p1']),
  const MessageDoc(id: 'm3', sessionId: 'sess1', senderId: 'me', senderName: 'Nikith Padmanabhuni',
      text: 'Saturday 4 PM at the library works for me.',
      timestamp: '2026-12-04T09:20:00.000Z', participantIds: ['me', 'p1']),
  const MessageDoc(id: 'm4', sessionId: 'sess1', senderId: 'p1', senderName: 'Ananya Sharma',
      text: 'Perfect, see you at the library!',
      timestamp: '2026-12-04T09:30:00.000Z', participantIds: ['me', 'p1']),
];

final _notifs = [
  const AppNotification(id: 'n1', recipientId: 'me', title: 'New swap request',
      body: 'Rahul Verma wants to learn Flutter from you.', kind: 'swap',
      timestamp: '2026-12-04T08:00:00.000Z', href: '/sessions/sess2'),
  const AppNotification(id: 'n2', recipientId: 'me', title: 'Swap accepted',
      body: 'Guitar with Ananya Sharma.', kind: 'session',
      timestamp: '2026-12-03T11:00:00.000Z', read: true, href: '/sessions/sess1'),
  const AppNotification(id: 'n3', recipientId: 'me', title: 'New review',
      body: 'Priya Nair reviewed your Web Development session: 5 stars.', kind: 'session',
      timestamp: '2026-12-02T15:00:00.000Z', read: true),
];

List<Override> _overrides() => [
      myProfileProvider.overrideWith((ref) => Stream.value(_me)),
      publicProfilesProvider.overrideWith((ref) => Stream.value([_me.toPublicProfile(), ..._peers])),
      mySessionsProvider.overrideWith((ref) => Stream.value(_sessions)),
      notificationsProvider.overrideWith((ref) => Stream.value(_notifs)),
      threadProvider('sess1').overrideWith((ref) => Stream.value(_messages)),
      reviewsForProvider('p1').overrideWith((ref) async => [
            const Review(id: 'r1', sessionId: 'x', reviewerId: 'p2', reviewerName: 'Rahul Verma',
                revieweeId: 'p1', rating: 5, comment: 'Excellent teacher — patient and clear!',
                skillName: 'Guitar', createdAt: '2026-12-01T00:00:00.000Z'),
          ]),
    ];

Widget _wrap(Widget child) {
  final theme = buildAppTheme();
  return ProviderScope(
    overrides: _overrides(),
    child: MaterialApp(
      // Force every text style to the loaded Roboto so goldens render real
      // glyphs instead of the test fallback font.
      theme: theme.copyWith(textTheme: theme.textTheme.apply(fontFamily: 'Roboto')),
      debugShowCheckedModeBanner: false,
      home: child,
    ),
  );
}

Future<void> _shot(WidgetTester tester, Widget widget, String name) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_wrap(widget));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

void main() {
  setUpAll(_loadFonts);
  setUp(() => SharedPreferences.setMockInitialValues({'studio_focus_sessions': 12, 'studio_focus_minutes': 300,'studio_cards_known': 46, 'studio_goals_done': 18, 'studio_streak': 6}));

  testWidgets('01 login', (t) => _shot(t, const LoginScreen(), '01-login'));
  testWidgets('02 explore', (t) => _shot(t, const ExploreScreen(), '02-explore'));
  testWidgets('03 peer profile', (t) => _shot(t, const PeerProfileScreen(userId: 'p1'), '03-peer-profile'));
  testWidgets('04 sessions', (t) => _shot(t, const SessionsScreen(), '04-sessions'));
  testWidgets('05 chat', (t) => _shot(t, const ChatScreen(sessionId: 'sess1'), '05-chat'));
  testWidgets('06 leaderboard', (t) => _shot(t, const LeaderboardScreen(), '06-leaderboard'));
  testWidgets('07 notifications', (t) => _shot(t, const NotificationsScreen(), '07-notifications'));
  testWidgets('08 profile', (t) => _shot(t, const ProfileScreen(), '08-profile'));
  testWidgets('09 study studio', (t) => _shot(t, const StudioScreen(), '09-study-studio'));
  testWidgets('10 flashcards', (t) => _shot(t, const FlashcardsScreen(), '10-flashcards'));
}
