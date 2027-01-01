const List<String> reportReasons = [
  'spam',
  'fake_review',
  'offensive',
  'wrong_information',
  'not_a_real_business',
  'privacy',
  'harassment',
];

class BlockedUser {
  final String userId;
  final String name;
  final DateTime blockedAt;

  const BlockedUser({
    required this.userId,
    required this.name,
    required this.blockedAt,
  });

  factory BlockedUser.fromJson(Map<String, dynamic> json) {
    return BlockedUser(
      userId: json['blocked_id'] as String,
      name: json['blocked_name'] as String? ?? '',
      blockedAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class AdminReport {
  final String id;
  final String targetType;
  final String targetId;
  final String reason;
  final String? note;
  final DateTime createdAt;
  final String? targetAuthorId;
  final String? targetAuthorName;
  final String? reviewComment;
  final int? reviewRating;
  final String? businessId;
  final String? businessName;
  final String? imageUrl;
  final bool targetHidden;
  final int reporterCount;
  final int authorActionedCount;

  const AdminReport({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.reason,
    this.note,
    required this.createdAt,
    this.targetAuthorId,
    this.targetAuthorName,
    this.reviewComment,
    this.reviewRating,
    this.businessId,
    this.businessName,
    this.imageUrl,
    this.targetHidden = false,
    this.reporterCount = 0,
    this.authorActionedCount = 0,
  });

  factory AdminReport.fromJson(Map<String, dynamic> json) {
    return AdminReport(
      id: json['report_id'] as String,
      targetType: json['target_type'] as String,
      targetId: json['target_id'] as String,
      reason: json['reason'] as String,
      note: json['note'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      targetAuthorId: json['target_author_id'] as String?,
      targetAuthorName: json['target_author_name'] as String?,
      reviewComment: json['review_comment'] as String?,
      reviewRating: (json['review_rating'] as num?)?.toInt(),
      businessId: json['business_id'] as String?,
      businessName: json['business_name'] as String?,
      imageUrl: json['image_url'] as String?,
      targetHidden: json['target_hidden'] as bool? ?? false,
      reporterCount: (json['reporter_count'] as num?)?.toInt() ?? 0,
      authorActionedCount:
          (json['author_actioned_count'] as num?)?.toInt() ?? 0,
    );
  }

  List<String> get availableActions => [
        'dismiss',
        if (targetType == 'review' || targetType == 'business_image')
          'hide_content',
        if (targetType == 'business') 'suspend_business',
        if (targetAuthorId != null) ...['ban_user_7d', 'ban_user_permanent'],
      ];
}

class PendingVerification {
  final String businessId;
  final String name;
  final String category;
  final String address;
  final String ownerId;
  final DateTime submittedAt;
  final String? patentDocUrl;

  const PendingVerification({
    required this.businessId,
    required this.name,
    required this.category,
    required this.address,
    required this.ownerId,
    required this.submittedAt,
    this.patentDocUrl,
  });

  factory PendingVerification.fromJson(Map<String, dynamic> json) {
    return PendingVerification(
      businessId: json['business_id'] as String,
      name: json['name'] as String,
      category: json['category'] as String? ?? '',
      address: json['address'] as String? ?? '',
      ownerId: json['owner_id'] as String,
      submittedAt: DateTime.parse(json['submitted_at'] as String),
      patentDocUrl: json['patent_doc_url'] as String?,
    );
  }
}
