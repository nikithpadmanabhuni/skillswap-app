/// Firestore document shapes — identical to the web app
/// (`user-web/src/lib/data/models.ts`) so web and Android share one backend.
library;

import '../core/constants.dart';

class Skill {
  const Skill({
    required this.id,
    required this.title,
    required this.category,
    required this.level,
    required this.description,
    this.isOffering = true,
  });

  final String id;
  final String title;
  final String category;
  final String level;
  final String description;
  final bool isOffering;

  factory Skill.fromMap(Map<String, dynamic> m) => Skill(
        id: (m['id'] ?? '') as String,
        title: (m['title'] ?? '') as String,
        category: (m['category'] ?? 'tech') as String,
        level: (m['level'] ?? 'intermediate') as String,
        description: (m['description'] ?? '') as String,
        isOffering: (m['isOffering'] ?? true) as bool,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'category': category,
        'level': level,
        'description': description,
        'isOffering': isOffering,
      };

  Skill copyWith({String? title, String? category, String? level, String? description}) =>
      Skill(
        id: id,
        title: title ?? this.title,
        category: category ?? this.category,
        level: level ?? this.level,
        description: description ?? this.description,
        isOffering: isOffering,
      );
}

class NotificationSettings {
  const NotificationSettings({
    this.all = true,
    this.sessionReminders = true,
    this.swapRequests = true,
    this.emailDigest = false,
    this.smsAlerts = false,
  });

  final bool all;
  final bool sessionReminders;
  final bool swapRequests;
  final bool emailDigest;
  final bool smsAlerts;

  factory NotificationSettings.fromMap(Map<String, dynamic>? m) => NotificationSettings(
        all: (m?['all'] ?? true) as bool,
        sessionReminders: (m?['sessionReminders'] ?? true) as bool,
        swapRequests: (m?['swapRequests'] ?? true) as bool,
        emailDigest: (m?['emailDigest'] ?? false) as bool,
        smsAlerts: (m?['smsAlerts'] ?? false) as bool,
      );

  Map<String, dynamic> toMap() => {
        'all': all,
        'sessionReminders': sessionReminders,
        'swapRequests': swapRequests,
        'emailDigest': emailDigest,
        'smsAlerts': smsAlerts,
      };
}

List<Skill> _skills(dynamic v) {
  if (v is! List) return const [];
  return v
      .whereType<Map>()
      .map((e) => Skill.fromMap(Map<String, dynamic>.from(e)))
      .toList();
}

List<String> _strings(dynamic v) =>
    v is List ? v.map((e) => e.toString()).toList() : const [];

/// The full account document (`users/{uid}` minus contact PII, which lives
/// in `users/{uid}/private/contact`).
class UserDoc {
  const UserDoc({
    required this.id,
    this.name = '',
    this.campus = kCampus,
    this.major = '',
    this.bio = '',
    this.avatarUrl = '',
    this.rating = 0,
    this.ratingSum = 0,
    this.reviewCount = 0,
    this.hoursTaught = 0,
    this.hoursLearned = 0,
    this.skillsOffered = const [],
    this.skillsWanted = const [],
    this.availability = const [],
    this.notificationSettings = const NotificationSettings(),
    this.status = 'active',
    this.joinedAt = '',
    this.onboarded = false,
    this.rollNumber = '',
    this.lastSettledSessionId = '',
  });

  final String id;
  final String name;
  final String campus;
  final String major;
  final String bio;
  final String avatarUrl;
  final double rating;
  final double ratingSum;
  final int reviewCount;
  final double hoursTaught;
  final double hoursLearned;
  final List<Skill> skillsOffered;
  final List<Skill> skillsWanted;
  final List<String> availability;
  final NotificationSettings notificationSettings;
  final String status;
  final String joinedAt;
  final bool onboarded;
  final String rollNumber;
  final String lastSettledSessionId;

  factory UserDoc.fromMap(String id, Map<String, dynamic> m) => UserDoc(
        id: id,
        name: (m['name'] ?? '') as String,
        campus: (m['campus'] ?? kCampus) as String,
        major: (m['major'] ?? '') as String,
        bio: (m['bio'] ?? '') as String,
        avatarUrl: (m['avatarUrl'] ?? '') as String,
        rating: ((m['rating'] ?? 0) as num).toDouble(),
        ratingSum: ((m['ratingSum'] ?? 0) as num).toDouble(),
        reviewCount: ((m['reviewCount'] ?? 0) as num).toInt(),
        hoursTaught: ((m['hoursTaught'] ?? 0) as num).toDouble(),
        hoursLearned: ((m['hoursLearned'] ?? 0) as num).toDouble(),
        skillsOffered: _skills(m['skillsOffered']),
        skillsWanted: _skills(m['skillsWanted']),
        availability: _strings(m['availability']),
        notificationSettings: NotificationSettings.fromMap(
            m['notificationSettings'] is Map
                ? Map<String, dynamic>.from(m['notificationSettings'] as Map)
                : null),
        status: (m['status'] ?? 'active') as String,
        joinedAt: (m['joinedAt'] ?? '') as String,
        onboarded: (m['onboarded'] ?? false) as bool,
        rollNumber: (m['rollNumber'] ?? '') as String,
        lastSettledSessionId: (m['lastSettledSessionId'] ?? '') as String,
      );

  /// The shape stored in `users/{uid}` (no email/phone — PII-free by design).
  Map<String, dynamic> toStoredMap() => {
        'id': id,
        'name': name,
        'campus': campus,
        'major': major,
        'bio': bio,
        'avatarUrl': avatarUrl,
        'rating': rating,
        'ratingSum': ratingSum,
        'reviewCount': reviewCount,
        'hoursTaught': hoursTaught,
        'hoursLearned': hoursLearned,
        'skillsOffered': skillsOffered.map((s) => s.toMap()).toList(),
        'skillsWanted': skillsWanted.map((s) => s.toMap()).toList(),
        'availability': availability,
        'notificationSettings': notificationSettings.toMap(),
        'status': status,
        'joinedAt': joinedAt,
        'onboarded': onboarded,
        'rollNumber': rollNumber,
        'lastSettledSessionId': lastSettledSessionId,
      };

  /// The PII-free projection for `publicProfiles/{uid}`.
  Map<String, dynamic> toPublicMap() => {
        'id': id,
        'name': name,
        'campus': campus,
        'major': major,
        'bio': bio,
        'avatarUrl': avatarUrl,
        'rating': rating,
        'reviewCount': reviewCount,
        'hoursTaught': hoursTaught,
        'hoursLearned': hoursLearned,
        'skillsOffered': skillsOffered.map((s) => s.toMap()).toList(),
        'skillsWanted': skillsWanted.map((s) => s.toMap()).toList(),
        'availability': availability,
        'status': status,
        'joinedAt': joinedAt,
      };

  UserDoc copyWith({
    String? name,
    String? campus,
    String? major,
    String? bio,
    String? avatarUrl,
    List<Skill>? skillsOffered,
    List<Skill>? skillsWanted,
    List<String>? availability,
    NotificationSettings? notificationSettings,
    bool? onboarded,
    String? rollNumber,
  }) =>
      UserDoc(
        id: id,
        name: name ?? this.name,
        campus: campus ?? this.campus,
        major: major ?? this.major,
        bio: bio ?? this.bio,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        rating: rating,
        ratingSum: ratingSum,
        reviewCount: reviewCount,
        hoursTaught: hoursTaught,
        hoursLearned: hoursLearned,
        skillsOffered: skillsOffered ?? this.skillsOffered,
        skillsWanted: skillsWanted ?? this.skillsWanted,
        availability: availability ?? this.availability,
        notificationSettings: notificationSettings ?? this.notificationSettings,
        status: status,
        joinedAt: joinedAt,
        onboarded: onboarded ?? this.onboarded,
        rollNumber: rollNumber ?? this.rollNumber,
        lastSettledSessionId: lastSettledSessionId,
      );

  PublicProfile toPublicProfile() => PublicProfile(
        id: id,
        name: name,
        campus: campus,
        major: major,
        bio: bio,
        avatarUrl: avatarUrl,
        rating: rating,
        reviewCount: reviewCount,
        hoursTaught: hoursTaught,
        hoursLearned: hoursLearned,
        skillsOffered: skillsOffered,
        skillsWanted: skillsWanted,
        availability: availability,
        status: status,
        joinedAt: joinedAt,
      );
}

class PublicProfile {
  const PublicProfile({
    required this.id,
    this.name = '',
    this.campus = '',
    this.major = '',
    this.bio = '',
    this.avatarUrl = '',
    this.rating = 0,
    this.reviewCount = 0,
    this.hoursTaught = 0,
    this.hoursLearned = 0,
    this.skillsOffered = const [],
    this.skillsWanted = const [],
    this.availability = const [],
    this.status = 'active',
    this.joinedAt = '',
  });

  final String id;
  final String name;
  final String campus;
  final String major;
  final String bio;
  final String avatarUrl;
  final double rating;
  final int reviewCount;
  final double hoursTaught;
  final double hoursLearned;
  final List<Skill> skillsOffered;
  final List<Skill> skillsWanted;
  final List<String> availability;
  final String status;
  final String joinedAt;

  factory PublicProfile.fromMap(String id, Map<String, dynamic> m) => PublicProfile(
        id: id,
        name: (m['name'] ?? '') as String,
        campus: (m['campus'] ?? '') as String,
        major: (m['major'] ?? '') as String,
        bio: (m['bio'] ?? '') as String,
        avatarUrl: (m['avatarUrl'] ?? '') as String,
        rating: ((m['rating'] ?? 0) as num).toDouble(),
        reviewCount: ((m['reviewCount'] ?? 0) as num).toInt(),
        hoursTaught: ((m['hoursTaught'] ?? 0) as num).toDouble(),
        hoursLearned: ((m['hoursLearned'] ?? 0) as num).toDouble(),
        skillsOffered: _skills(m['skillsOffered']),
        skillsWanted: _skills(m['skillsWanted']),
        availability: _strings(m['availability']),
        status: (m['status'] ?? 'active') as String,
        joinedAt: (m['joinedAt'] ?? '') as String,
      );
}

class SkillListing {
  const SkillListing({
    required this.id,
    required this.ownerUid,
    required this.title,
    required this.category,
    required this.level,
    required this.description,
  });

  final String id;
  final String ownerUid;
  final String title;
  final String category;
  final String level;
  final String description;

  factory SkillListing.fromMap(String id, Map<String, dynamic> m) => SkillListing(
        id: id,
        ownerUid: (m['ownerUid'] ?? '') as String,
        title: (m['title'] ?? '') as String,
        category: (m['category'] ?? 'tech') as String,
        level: (m['level'] ?? 'intermediate') as String,
        description: (m['description'] ?? '') as String,
      );
}

class SessionDoc {
  const SessionDoc({
    required this.id,
    required this.requesterId,
    required this.providerId,
    this.teacherName = '',
    this.studentName = '',
    this.requestedSkillTitle = '',
    this.offeredSkillTitle,
    this.scheduledDateTime,
    this.location = '',
    this.status = 'pending',
    this.durationHours = 1,
    this.notes = '',
    this.participantIds = const [],
    this.createdAt = '',
    this.lastMessageText = '',
    this.lastMessageAt = '',
    this.lastMessageSenderId = 'system',
    this.lastMessageSenderName = 'SkillSwap',
    this.lastMessageIsSystem = true,
  });

  final String id;
  final String requesterId;
  final String providerId;
  final String teacherName;
  final String studentName;
  final String requestedSkillTitle;
  final String? offeredSkillTitle;
  final String? scheduledDateTime;
  final String location;
  final String status;
  final double durationHours;
  final String notes;
  final List<String> participantIds;
  final String createdAt;
  final String lastMessageText;
  final String lastMessageAt;
  final String lastMessageSenderId;
  final String lastMessageSenderName;
  final bool lastMessageIsSystem;

  factory SessionDoc.fromMap(String id, Map<String, dynamic> m) => SessionDoc(
        id: id,
        requesterId: (m['requesterId'] ?? '') as String,
        providerId: (m['providerId'] ?? '') as String,
        teacherName: (m['teacherName'] ?? '') as String,
        studentName: (m['studentName'] ?? '') as String,
        requestedSkillTitle: (m['requestedSkillTitle'] ?? '') as String,
        offeredSkillTitle: m['offeredSkillTitle'] as String?,
        scheduledDateTime: m['scheduledDateTime'] as String?,
        location: (m['location'] ?? '') as String,
        status: (m['status'] ?? 'pending') as String,
        durationHours: ((m['durationHours'] ?? 1) as num).toDouble(),
        notes: (m['notes'] ?? '') as String,
        participantIds: _strings(m['participantIds']),
        createdAt: (m['createdAt'] ?? '') as String,
        lastMessageText: (m['lastMessageText'] ?? '') as String,
        lastMessageAt: (m['lastMessageAt'] ?? m['createdAt'] ?? '') as String,
        lastMessageSenderId: (m['lastMessageSenderId'] ?? 'system') as String,
        lastMessageSenderName: (m['lastMessageSenderName'] ?? 'SkillSwap') as String,
        lastMessageIsSystem: (m['lastMessageIsSystem'] ?? true) as bool,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'requesterId': requesterId,
        'providerId': providerId,
        'teacherName': teacherName,
        'studentName': studentName,
        'requestedSkillTitle': requestedSkillTitle,
        if (offeredSkillTitle != null) 'offeredSkillTitle': offeredSkillTitle,
        if (scheduledDateTime != null) 'scheduledDateTime': scheduledDateTime,
        'location': location,
        'status': status,
        'durationHours': durationHours,
        'notes': notes,
        'participantIds': participantIds,
        'createdAt': createdAt,
        'lastMessageText': lastMessageText,
        'lastMessageAt': lastMessageAt,
        'lastMessageSenderId': lastMessageSenderId,
        'lastMessageSenderName': lastMessageSenderName,
        'lastMessageIsSystem': lastMessageIsSystem,
      };

  String otherId(String myId) => myId == requesterId ? providerId : requesterId;
  String otherName(String myId) => myId == requesterId ? teacherName : studentName;
  bool iAmTeacher(String myId) => myId == providerId;
}

class MessageDoc {
  const MessageDoc({
    required this.id,
    required this.sessionId,
    required this.senderId,
    this.senderName = '',
    this.text = '',
    this.timestamp = '',
    this.isSystemEvent = false,
    this.participantIds = const [],
    this.kind = 'text',
    this.attachmentStoragePath,
    this.attachmentFileId,
    this.attachmentDownloadUrl,
    this.attachmentName,
    this.attachmentSize,
    this.attachmentUrl,
    this.attachmentLat,
    this.attachmentLng,
    this.attachmentLabel,
  });

  final String id;
  final String sessionId;
  final String senderId;
  final String senderName;
  final String text;
  final String timestamp;
  final bool isSystemEvent;
  final List<String> participantIds;

  /// text | image | file | link | location
  final String kind;
  final String? attachmentStoragePath;
  final String? attachmentFileId;

  /// Resolved at read time (participants-only storage); never stored.
  final String? attachmentDownloadUrl;
  final String? attachmentName;
  final int? attachmentSize;
  final String? attachmentUrl;
  final double? attachmentLat;
  final double? attachmentLng;
  final String? attachmentLabel;

  MessageDoc withDownloadUrl(String url) => MessageDoc(
        id: id,
        sessionId: sessionId,
        senderId: senderId,
        senderName: senderName,
        text: text,
        timestamp: timestamp,
        isSystemEvent: isSystemEvent,
        participantIds: participantIds,
        kind: kind,
        attachmentStoragePath: attachmentStoragePath,
        attachmentFileId: attachmentFileId,
        attachmentDownloadUrl: url,
        attachmentName: attachmentName,
        attachmentSize: attachmentSize,
        attachmentUrl: attachmentUrl,
        attachmentLat: attachmentLat,
        attachmentLng: attachmentLng,
        attachmentLabel: attachmentLabel,
      );

  factory MessageDoc.fromMap(String id, Map<String, dynamic> m) {
    final att = (m['attachment'] as Map?)?.cast<String, dynamic>() ?? const {};
    return MessageDoc(
      id: id,
      sessionId: (m['sessionId'] ?? '') as String,
      senderId: (m['senderId'] ?? '') as String,
      senderName: (m['senderName'] ?? '') as String,
      text: (m['text'] ?? '') as String,
      timestamp: (m['timestamp'] ?? '') as String,
      isSystemEvent: (m['isSystemEvent'] ?? false) as bool,
      participantIds: _strings(m['participantIds']),
      kind: (m['kind'] ?? 'text') as String,
      attachmentStoragePath: att['storagePath'] as String?,
      attachmentFileId: att['fileId'] as String?,
      attachmentName: att['name'] as String?,
      attachmentSize: (att['size'] as num?)?.toInt(),
      attachmentUrl: att['url'] as String?,
      attachmentLat: (att['lat'] as num?)?.toDouble(),
      attachmentLng: (att['lng'] as num?)?.toDouble(),
      attachmentLabel: att['label'] as String?,
    );
  }
}

class Review {
  const Review({
    required this.id,
    required this.sessionId,
    required this.reviewerId,
    this.reviewerName = '',
    this.revieweeId = '',
    this.rating = 0,
    this.comment = '',
    this.skillName = '',
    this.createdAt = '',
  });

  final String id;
  final String sessionId;
  final String reviewerId;
  final String reviewerName;
  final String revieweeId;
  final double rating;
  final String comment;
  final String skillName;
  final String createdAt;

  factory Review.fromMap(String id, Map<String, dynamic> m) => Review(
        id: id,
        sessionId: (m['sessionId'] ?? '') as String,
        reviewerId: (m['reviewerId'] ?? '') as String,
        reviewerName: (m['reviewerName'] ?? '') as String,
        revieweeId: (m['revieweeId'] ?? '') as String,
        rating: ((m['rating'] ?? 0) as num).toDouble(),
        comment: (m['comment'] ?? '') as String,
        skillName: (m['skillName'] ?? '') as String,
        createdAt: (m['createdAt'] ?? '') as String,
      );
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.recipientId,
    this.title = '',
    this.body = '',
    this.kind = 'system',
    this.timestamp = '',
    this.read = false,
    this.href,
  });

  final String id;
  final String recipientId;
  final String title;
  final String body;
  final String kind;
  final String timestamp;
  final bool read;
  final String? href;

  factory AppNotification.fromMap(String id, Map<String, dynamic> m) {
    final kind = (m['kind'] ?? 'system') as String;
    return AppNotification(
      id: id,
      recipientId: (m['recipientId'] ?? '') as String,
      title: (m['title'] ?? '') as String,
      body: (m['body'] ?? '') as String,
      kind: kind == 'karma' ? 'system' : kind,
      timestamp: (m['timestamp'] ?? '') as String,
      read: (m['read'] ?? false) as bool,
      href: m['href'] as String?,
    );
  }
}

/// A computed swap match (mirrors web `matches.ts` at a simple level):
/// peer offers something I want; mutual when I also offer something they want.
class SwapMatch {
  const SwapMatch({
    required this.peer,
    required this.matchedOfferSkill,
    this.matchedWantSkill,
    required this.isMutual,
    required this.matchPercentage,
    this.sameCampus = false,
    this.reasoning = '',
  });

  final PublicProfile peer;
  final Skill matchedOfferSkill;
  final Skill? matchedWantSkill;
  final bool isMutual;
  final int matchPercentage;
  final bool sameCampus;
  final String reasoning;
}
