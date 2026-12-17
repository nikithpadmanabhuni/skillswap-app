import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import 'models.dart';

/// All Firestore reads/writes. Write shapes and batching mirror the web app
/// (`users.ts`, `sessions.svelte.ts`, `messages.ts`, `notify.ts`) exactly, so
/// the security rules accept Android writes the same way they accept web ones.
class FirestoreService {
  FirestoreService([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String name) => _db.collection(name);
  DocumentReference<Map<String, dynamic>> _doc(String path) => _db.doc(path);

  // ------------------------------------------------------------- account docs

  /// Create users + private contact + publicProfiles for a new account.
  Future<UserDoc> createAccountDocs(String uid, String name, String email) async {
    final userDoc = UserDoc(
      id: uid,
      name: name.trim().isEmpty ? email.split('@').first : name.trim(),
      joinedAt: nowIso(),
    );
    final batch = _db.batch();
    batch.set(_doc('users/$uid'), userDoc.toStoredMap());
    batch.set(_doc('users/$uid/private/contact'), {'email': email, 'phoneNumber': ''});
    batch.set(_doc('publicProfiles/$uid'), userDoc.toPublicMap());
    await batch.commit();
    return userDoc;
  }

  Future<UserDoc?> getUser(String uid) async {
    final snap = await _doc('users/$uid').get();
    if (!snap.exists) return null;
    return UserDoc.fromMap(uid, snap.data()!);
  }

  Stream<UserDoc?> watchUser(String uid) =>
      _doc('users/$uid').snapshots().map((s) => s.exists ? UserDoc.fromMap(uid, s.data()!) : null);

  Future<Map<String, dynamic>?> getPrivateContact(String uid) async {
    final snap = await _doc('users/$uid/private/contact').get();
    return snap.exists ? snap.data() : null;
  }

  /// Save profile fields, mirror the public subset, re-sync skill listings.
  /// Reputation fields are never written here (rules enforce this too).
  Future<void> saveProfile(
    String uid, {
    String? name,
    String? campus,
    String? major,
    String? bio,
    String? phoneNumber,
    String? avatarUrl,
    List<Skill>? skillsOffered,
    List<Skill>? skillsWanted,
    List<String>? availability,
    NotificationSettings? notificationSettings,
    bool? onboarded,
    String? rollNumber,
  }) async {
    final rest = <String, dynamic>{
      if (name != null) 'name': name,
      if (campus != null) 'campus': campus,
      if (major != null) 'major': major,
      if (bio != null) 'bio': bio,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      if (skillsOffered != null)
        'skillsOffered': skillsOffered.map((s) => s.toMap()).toList(),
      if (skillsWanted != null)
        'skillsWanted': skillsWanted.map((s) => s.toMap()).toList(),
      if (availability != null) 'availability': availability,
      if (notificationSettings != null)
        'notificationSettings': notificationSettings.toMap(),
      if (onboarded != null) 'onboarded': onboarded,
      if (rollNumber != null) 'rollNumber': rollNumber,
    };

    final batch = _db.batch();
    if (rest.isNotEmpty) batch.update(_doc('users/$uid'), rest);

    final publicPatch = <String, dynamic>{
      for (final k in [
        'name',
        'campus',
        'major',
        'bio',
        'avatarUrl',
        'skillsOffered',
        'skillsWanted',
        'availability'
      ])
        if (rest.containsKey(k)) k: rest[k],
    };
    if (publicPatch.isNotEmpty) batch.update(_doc('publicProfiles/$uid'), publicPatch);
    await batch.commit();

    if (phoneNumber != null) {
      await _doc('users/$uid/private/contact')
          .set({'phoneNumber': phoneNumber}, SetOptions(merge: true));
    }
    if (skillsOffered != null) {
      await _syncSkillListings(uid, skillsOffered);
    }
  }

  Future<void> _syncSkillListings(String uid, List<Skill> offered) async {
    final existing = await _col('skills').where('ownerUid', isEqualTo: uid).get();
    final batch = _db.batch();
    for (final d in existing.docs) {
      batch.delete(d.reference);
    }
    for (final skill in offered) {
      batch.set(_doc('skills/${skill.id}'), {
        'ownerUid': uid,
        'title': skill.title,
        'category': skill.category,
        'level': skill.level,
        'description': skill.description,
        'isOffering': true,
        'updatedAt': nowIso(),
      });
    }
    await batch.commit();
  }

  /// Delete the account's Firestore footprint (Auth user deleted separately).
  Future<void> deleteAccountDocs(String uid) async {
    final skills = await _col('skills').where('ownerUid', isEqualTo: uid).get();
    final batch = _db.batch();
    for (final d in skills.docs) {
      batch.delete(d.reference);
    }
    batch.delete(_doc('users/$uid/private/contact'));
    batch.delete(_doc('publicProfiles/$uid'));
    batch.delete(_doc('users/$uid'));
    await batch.commit();
  }

  // -------------------------------------------------------------- public data

  Stream<List<PublicProfile>> watchPublicProfiles() => _col('publicProfiles')
      .snapshots()
      .map((s) => s.docs.map((d) => PublicProfile.fromMap(d.id, d.data())).toList());

  Stream<List<SkillListing>> watchSkillListings() => _col('skills')
      .snapshots()
      .map((s) => s.docs.map((d) => SkillListing.fromMap(d.id, d.data())).toList());

  Future<List<Review>> loadReviewsFor(String userId, {int max = 20}) async {
    final snap = await _col('reviews').where('revieweeId', isEqualTo: userId).get();
    final reviews = snap.docs.map((d) => Review.fromMap(d.id, d.data())).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return reviews.take(max).toList();
  }

  // ----------------------------------------------------------------- sessions

  Stream<List<SessionDoc>> watchMySessions(String uid) => _col('sessions')
      .where('participantIds', arrayContains: uid)
      .snapshots()
      .map((s) {
        final list = s.docs.map((d) => SessionDoc.fromMap(d.id, d.data())).toList()
          ..sort((a, b) => (b.lastMessageAt.isEmpty ? b.createdAt : b.lastMessageAt)
              .compareTo(a.lastMessageAt.isEmpty ? a.createdAt : a.lastMessageAt));
        return list;
      });

  Map<String, dynamic> _lastMessagePatch(
          String text, String senderId, String senderName, bool isSystem) =>
      {
        'lastMessageText': text,
        'lastMessageAt': nowIso(),
        'lastMessageSenderId': senderId,
        'lastMessageSenderName': senderName,
        'lastMessageIsSystem': isSystem,
      };

  void _systemMessage(WriteBatch batch, SessionDoc session, String text) {
    batch.set(_col('messages').doc(), {
      'sessionId': session.id,
      'senderId': 'system',
      'senderName': 'SkillSwap',
      'text': text,
      'timestamp': nowIso(),
      'isSystemEvent': true,
      'participantIds': session.participantIds,
    });
  }

  void _addNotification(
    WriteBatch batch, {
    required String recipientId,
    required String title,
    required String body,
    required String kind,
    String? href,
  }) {
    batch.set(_col('notifications').doc(), {
      'recipientId': recipientId,
      'title': title,
      'body': body,
      'kind': kind,
      'timestamp': nowIso(),
      'read': false,
      if (href != null) 'href': href,
    });
  }

  /// Create a session (pending) + first system message + provider notification.
  Future<String> createSession({
    required UserDoc requester,
    required String providerId,
    required String providerName,
    required String requestedSkillTitle,
    String? offeredSkillTitle,
    String? scheduledDateTime,
    String? location,
    double? durationHours,
    String? notes,
  }) async {
    final ref = _col('sessions').doc();
    final createdAt = nowIso();
    final session = SessionDoc(
      id: ref.id,
      requesterId: requester.id,
      providerId: providerId,
      teacherName: providerName,
      studentName: requester.name,
      requestedSkillTitle: requestedSkillTitle,
      offeredSkillTitle: offeredSkillTitle,
      scheduledDateTime: scheduledDateTime,
      location: location ?? '',
      status: 'pending',
      durationHours: durationHours ?? 1,
      notes: notes ?? '',
      participantIds: [requester.id, providerId],
      createdAt: createdAt,
      lastMessageAt: createdAt,
    );
    final batch = _db.batch();
    batch.set(ref, session.toMap());
    _systemMessage(
        batch, session, '${session.studentName} proposed a swap: ${session.requestedSkillTitle}.');
    _addNotification(
      batch,
      recipientId: providerId,
      title: 'New swap request',
      body: '${session.studentName} wants to learn ${session.requestedSkillTitle} from you.',
      kind: 'swap',
      href: '/sessions/${ref.id}',
    );
    await batch.commit();
    return ref.id;
  }

  static const _transitionText = {
    'accepted': 'accepted the request.',
    'declined': 'declined the request.',
    'completed': 'Session marked complete. Leave a review to finish.',
  };

  /// Accept / decline / complete a session, with thread + notification effects.
  Future<void> transitionSession(SessionDoc session, String next, UserDoc actor) async {
    final batch = _db.batch();
    final String text;
    if (next == 'accepted' || next == 'declined') {
      text = '${session.teacherName} ${_transitionText[next]}';
    } else {
      text = _transitionText[next] ?? 'Session $next.';
    }
    batch.update(_doc('sessions/${session.id}'), {
      'status': next,
      ..._lastMessagePatch(text, 'system', 'SkillSwap', true),
    });
    _systemMessage(batch, session, text);
    _addNotification(
      batch,
      recipientId: session.otherId(actor.id),
      title: switch (next) {
        'accepted' => 'Swap accepted',
        'declined' => 'Swap declined',
        'completed' => 'Session complete — leave a review',
        _ => 'Session updated',
      },
      body: '${session.requestedSkillTitle} with ${actor.name}.',
      kind: 'session',
      href: '/sessions/${session.id}',
    );
    await batch.commit();
  }

  /// Set time and place; moves accepted -> scheduled.
  Future<void> scheduleSession(
      SessionDoc session, String whenIso, String where, UserDoc actor) async {
    final batch = _db.batch();
    final text = 'Session scheduled for ${where.isEmpty ? 'a place to be confirmed' : where}.';
    batch.update(_doc('sessions/${session.id}'), {
      'status': 'scheduled',
      'scheduledDateTime': whenIso,
      'location': where,
      ..._lastMessagePatch(text, 'system', 'SkillSwap', true),
    });
    _systemMessage(batch, session, text);
    _addNotification(
      batch,
      recipientId: session.otherId(actor.id),
      title: 'Session scheduled',
      body: '${session.requestedSkillTitle} — ${where.isEmpty ? 'place to be confirmed' : where}.',
      kind: 'session',
      href: '/sessions/${session.id}',
    );
    await batch.commit();
  }

  /// Submit a review and close out the session atomically (same transaction
  /// as the web app: session status + review + both users' reputation).
  Future<void> submitReview(
      SessionDoc session, UserDoc reviewer, double rating, String comment) async {
    final teacherId = session.providerId;
    final learnerId = session.requesterId;
    final revieweeId = reviewer.id == teacherId ? learnerId : teacherId;
    final at = nowIso();

    await _db.runTransaction((tx) async {
      final sessionRef = _doc('sessions/${session.id}');
      final teacherRef = _doc('users/$teacherId');
      final learnerRef = _doc('users/$learnerId');
      final sessionSnap = await tx.get(sessionRef);
      final teacherSnap = await tx.get(teacherRef);
      final learnerSnap = await tx.get(learnerRef);
      if (!sessionSnap.exists) throw Exception('That session does not exist.');
      final current = SessionDoc.fromMap(sessionSnap.id, sessionSnap.data()!);
      if (current.status != 'completed') {
        throw Exception('This session is not ready to review yet.');
      }
      if (!teacherSnap.exists || !learnerSnap.exists) {
        throw Exception('One of the accounts no longer exists.');
      }
      final teacher = UserDoc.fromMap(teacherSnap.id, teacherSnap.data()!);
      final learner = UserDoc.fromMap(learnerSnap.id, learnerSnap.data()!);
      final duration = session.durationHours;
      final settleText = 'Review submitted for ${session.requestedSkillTitle}. Session closed.';

      tx.update(sessionRef, {
        'status': 'reviewed',
        ..._lastMessagePatch(settleText, 'system', 'SkillSwap', true),
      });
      tx.set(_doc('reviews/rev-${session.id}'), {
        'sessionId': session.id,
        'reviewerId': reviewer.id,
        'reviewerName': reviewer.name,
        'revieweeId': revieweeId,
        'rating': rating,
        'comment': comment,
        'skillName': session.requestedSkillTitle,
        'createdAt': at,
      });

      final teacherHours = teacher.hoursTaught + duration;
      final learnerHours = learner.hoursLearned + duration;
      final reviewee = revieweeId == teacherId ? teacher : learner;
      final newSum = reviewee.ratingSum + rating;
      final newCount = reviewee.reviewCount + 1;
      final newRating = round1(newSum / newCount);

      tx.update(teacherRef, {
        'hoursTaught': teacherHours,
        'rating': revieweeId == teacherId ? newRating : teacher.rating,
        'ratingSum': revieweeId == teacherId ? newSum : teacher.ratingSum,
        'reviewCount': revieweeId == teacherId ? newCount : teacher.reviewCount,
        'lastSettledSessionId': session.id,
      });
      tx.update(learnerRef, {
        'hoursLearned': learnerHours,
        'rating': revieweeId == learnerId ? newRating : learner.rating,
        'ratingSum': revieweeId == learnerId ? newSum : learner.ratingSum,
        'reviewCount': revieweeId == learnerId ? newCount : learner.reviewCount,
        'lastSettledSessionId': session.id,
      });
      tx.update(_doc('publicProfiles/$teacherId'), {
        'hoursTaught': teacherHours,
        'rating': revieweeId == teacherId ? newRating : teacher.rating,
        'reviewCount': revieweeId == teacherId ? newCount : teacher.reviewCount,
      });
      tx.update(_doc('publicProfiles/$learnerId'), {
        'hoursLearned': learnerHours,
        'rating': revieweeId == learnerId ? newRating : learner.rating,
        'reviewCount': revieweeId == learnerId ? newCount : learner.reviewCount,
      });

      tx.set(_col('messages').doc(), {
        'sessionId': session.id,
        'senderId': 'system',
        'senderName': 'SkillSwap',
        'text': settleText,
        'timestamp': at,
        'isSystemEvent': true,
        'participantIds': session.participantIds,
      });
      tx.set(_col('notifications').doc(), {
        'recipientId': revieweeId,
        'title': 'New review',
        'body':
            '${reviewer.name} reviewed your ${session.requestedSkillTitle} session: ${rating.toStringAsFixed(0)} stars.',
        'kind': 'session',
        'timestamp': at,
        'read': false,
        'href': '/sessions/${session.id}',
      });
    });
  }

  // ----------------------------------------------------------------- messages

  Stream<List<MessageDoc>> watchThread(String sessionId) => _col('messages')
      .where('sessionId', isEqualTo: sessionId)
      .snapshots()
      .asyncMap((s) async {
        final list = s.docs.map((d) => MessageDoc.fromMap(d.id, d.data())).toList()
          ..sort((a, b) {
            final c = a.timestamp.compareTo(b.timestamp);
            return c != 0 ? c : a.id.compareTo(b.id);
          });
        // Assemble participants-only chunked files into data URLs.
        return Future.wait(list.map((m) async {
          final fileId = m.attachmentFileId;
          if (fileId == null) return m;
          try {
            final snap = await _col('chatFiles/$fileId/chunks')
                .orderBy('index')
                .get();
            final b64 = snap.docs.map((d) => d.data()['data'] as String).join();
            return m.withDownloadUrl(
                'data:application/octet-stream;base64,$b64');
          } catch (_) {
            return m;
          }
        }));
      });

  Future<void> sendMessage(SessionDoc session, UserDoc sender, String text) =>
      _postMessage(session, sender, 'text', text);

  Future<void> _postMessage(
    SessionDoc session,
    UserDoc sender,
    String kind,
    String text, {
    Map<String, dynamic>? attachment,
    String? lastMessageText,
  }) async {
    final batch = _db.batch();
    final at = nowIso();
    batch.set(_col('messages').doc(), {
      'sessionId': session.id,
      'senderId': sender.id,
      'senderName': sender.name,
      'text': text,
      'timestamp': at,
      'isSystemEvent': false,
      'kind': kind,
      if (attachment != null) 'attachment': attachment,
      'participantIds': session.participantIds,
    });
    batch.update(_doc('sessions/${session.id}'), {
      'lastMessageText': lastMessageText ?? text,
      'lastMessageAt': at,
      'lastMessageSenderId': sender.id,
      'lastMessageSenderName': sender.name,
      'lastMessageIsSystem': false,
    });
    await batch.commit();
  }

  /// Share an https link. Throws a user-readable [StateError] when invalid.
  Future<void> sendLinkMessage(SessionDoc session, UserDoc sender, String raw) async {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'https' || !uri.host.contains('.') || uri.userInfo.isNotEmpty) {
      throw StateError('Only valid https links can be shared.');
    }
    await _postMessage(session, sender, 'link', uri.toString(),
        attachment: {'url': uri.toString()}, lastMessageText: '🔗 Link');
  }

  Future<void> sendLocationMessage(
      SessionDoc session, UserDoc sender, double lat, double lng) async {
    final label = '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';
    await _postMessage(session, sender, 'location', label,
        attachment: {'lat': lat, 'lng': lng, 'label': label},
        lastMessageText: '📍 Location');
  }

  static const _allowedTypes = <String, String>{
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'webp': 'image/webp',
    'gif': 'image/gif',
    'pdf': 'application/pdf',
    'txt': 'text/plain',
    'doc': 'application/msword',
    'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'xls': 'application/vnd.ms-excel',
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'ppt': 'application/vnd.ms-powerpoint',
    'pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  };

  /// Upload a photo/document (max 10 MB, allowlisted types) to
  /// participants-only storage, then post it to the thread.
  Future<void> sendFileMessage(
    SessionDoc session,
    UserDoc sender, {
    required String name,
    required Uint8List bytes,
  }) async {
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
    final contentType = _allowedTypes[ext];
    if (contentType == null) {
      throw StateError('Only photos, PDF, Word, Excel, PowerPoint and text files can be shared.');
    }
    if (bytes.isEmpty) throw StateError('That file is empty.');
    if (bytes.length > 10 * 1024 * 1024) {
      throw StateError('File is too big. Maximum size is 10 MB.');
    }
    // Chunked into Firestore (chatFiles): Firebase Storage needs a paid
    // plan for new buckets; rules keep chunks participants-only.
    const chunkBytes = 450 * 1024;
    final chunkCount = (bytes.length + chunkBytes - 1) ~/ chunkBytes;
    final fileRef = _col('chatFiles').doc();
    await fileRef.set({
      'sessionId': session.id,
      'uploaderId': sender.id,
      'participantIds': session.participantIds,
      'name': name.length > 120 ? name.substring(0, 120) : name,
      'size': bytes.length,
      'contentType': contentType,
      'chunkCount': chunkCount,
      'createdAt': nowIso(),
    });
    for (var i = 0; i < chunkCount; i++) {
      final start = i * chunkBytes;
      final end = start + chunkBytes > bytes.length ? bytes.length : start + chunkBytes;
      await fileRef.collection('chunks').doc('$i').set({
        'index': i,
        'data': base64Encode(bytes.sublist(start, end)),
      });
    }
    final image = contentType.startsWith('image/');
    await _postMessage(
      session,
      sender,
      image ? 'image' : 'file',
      '',
      attachment: {
        'fileId': fileRef.id,
        'name': name.length > 120 ? name.substring(0, 120) : name,
        'size': bytes.length,
        'contentType': contentType,
      },
      lastMessageText: image ? '📷 Photo' : '📎 $name',
    );
  }

  // ------------------------------------------------------------- notifications

  Stream<List<AppNotification>> watchNotifications(String uid) => _col('notifications')
      .where('recipientId', isEqualTo: uid)
      .snapshots()
      .map((s) {
        final list =
            s.docs.map((d) => AppNotification.fromMap(d.id, d.data())).toList()
              ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
        return list;
      });

  Future<void> markNotificationRead(String id) =>
      _doc('notifications/$id').update({'read': true});

  Future<void> markAllNotificationsRead(String uid) async {
    final snap = await _col('notifications')
        .where('recipientId', isEqualTo: uid)
        .where('read', isEqualTo: false)
        .get();
    final batch = _db.batch();
    for (final d in snap.docs) {
      batch.update(d.reference, {'read': true});
    }
    await batch.commit();
  }
}
