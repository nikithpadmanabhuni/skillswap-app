import 'package:flutter_test/flutter_test.dart';
import 'package:skillswap_campus/core/constants.dart';
import 'package:skillswap_campus/data/models.dart';
import 'package:skillswap_campus/state/providers.dart';

void main() {
  group('models mirror the web Firestore shapes', () {
    test('UserDoc round-trips through stored map', () {
      final u = UserDoc(
        id: 'u1',
        name: 'Asha',
        major: 'CSE',
        skillsOffered: const [
          Skill(id: 's1', title: 'Python', category: 'tech', level: 'expert', description: 'Basics to OOP'),
        ],
        joinedAt: '2026-12-01T00:00:00.000Z',
      );
      final back = UserDoc.fromMap('u1', u.toStoredMap());
      expect(back.name, 'Asha');
      expect(back.skillsOffered.single.title, 'Python');
      expect(back.rating, 0);
      expect(back.reviewCount, 0);
    });

    test('public map carries no PII fields', () {
      final u = UserDoc(id: 'u1', name: 'Asha', rollNumber: 'R123', ratingSum: 9);
      final pub = u.toPublicMap();
      expect(pub.containsKey('email'), isFalse);
      expect(pub.containsKey('phoneNumber'), isFalse);
      expect(pub.containsKey('rollNumber'), isFalse);
      expect(pub.containsKey('ratingSum'), isFalse);
      expect(pub.containsKey('notificationSettings'), isFalse);
    });

    test('SessionDoc parses web doc', () {
      final s = SessionDoc.fromMap('sess1', {
        'requesterId': 'a',
        'providerId': 'b',
        'teacherName': 'Bala',
        'studentName': 'Asha',
        'requestedSkillTitle': 'Guitar',
        'status': 'pending',
        'durationHours': 1.5,
        'participantIds': ['a', 'b'],
        'createdAt': '2026-12-04T10:00:00.000Z',
      });
      expect(s.otherId('a'), 'b');
      expect(s.otherName('b'), 'Asha');
      expect(s.iAmTeacher('b'), isTrue);
      expect(s.durationHours, 1.5);
    });

    test('legacy karma notifications display as system', () {
      final n = AppNotification.fromMap('n1', {'recipientId': 'a', 'kind': 'karma'});
      expect(n.kind, 'system');
    });
  });

  group('matches', () {
    test('mutual swap detected by title', () {
      final me = UserDoc(
        id: 'me',
        skillsOffered: const [Skill(id: '1', title: 'Python', category: 'tech', level: 'expert', description: '')],
        skillsWanted: const [Skill(id: '2', title: 'Guitar', category: 'music', level: 'beginner', description: '', isOffering: false)],
      );
      final peer = PublicProfile(
        id: 'p1',
        skillsOffered: const [Skill(id: '3', title: 'Guitar', category: 'music', level: 'expert', description: '')],
        skillsWanted: const [Skill(id: '4', title: 'Python', category: 'tech', level: 'beginner', description: '', isOffering: false)],
      );
      final matches = computeMatches(me, [peer]);
      expect(matches, hasLength(1));
      expect(matches.single.isMutual, isTrue);
      expect(matches.single.matchPercentage, 95);
    });
  });

  test('round1 matches web helper', () {
    expect(round1(4.666), 4.7);
    expect(round1(4.64), 4.6);
  });
}
