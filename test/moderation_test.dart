import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:htbiz/models/business_model.dart';
import 'package:htbiz/models/moderation_models.dart';
import 'package:htbiz/models/review_model.dart';
import 'package:htbiz/services/app_exception.dart';
import 'package:htbiz/services/localization_service.dart';

void main() {
  group('Moderation fields on existing models', () {
    test('a review knows when moderation hid it', () {
      final json = {
        'id': 'r1',
        'business_id': 'b1',
        'user_id': 'u1',
        'rating': 2,
        'created_at': '2026-11-01T10:00:00Z',
        'hidden_at': '2026-11-02T10:00:00Z',
      };
      final review = Review.fromJson(json);
      expect(review.isHidden, isTrue);
      expect(review.hiddenAt, DateTime.utc(2026, 11, 2, 10));

      json.remove('hidden_at');
      expect(Review.fromJson(json).isHidden, isFalse);
    });

    test('a business carries the verification note and keeps it on copy', () {
      final business = Business.fromJson({
        'id': 'b1',
        'name': 'Biz',
        'category': 'Shop',
        'address': 'PAP',
        'owner_id': 'o1',
        'created_at': '2026-11-01T10:00:00Z',
        'verification_status': 'rejected',
        'verification_note': 'The document is not readable',
      });
      expect(business.verificationNote, 'The document is not readable');
      expect(
        business.copyWith(name: 'Other').verificationNote,
        'The document is not readable',
      );
    });
  });

  group('Moderation models', () {
    test('an admin report parses its snapshot and counts', () {
      final report = AdminReport.fromJson({
        'report_id': 'rep1',
        'target_type': 'review',
        'target_id': 'r1',
        'reason': 'spam',
        'note': 'Same text on ten businesses',
        'status': 'open',
        'created_at': '2026-11-01T10:00:00Z',
        'reporter_id': 'u2',
        'target_author_id': 'u1',
        'target_author_name': 'Wally',
        'review_comment': 'Buy now',
        'review_rating': 1,
        'business_id': 'b1',
        'business_name': 'Biz',
        'image_url': null,
        'target_hidden': true,
        'reporter_count': 3,
        'author_actioned_count': 2,
      });
      expect(report.id, 'rep1');
      expect(report.targetAuthorName, 'Wally');
      expect(report.reviewRating, 1);
      expect(report.targetHidden, isTrue);
      expect(report.reporterCount, 3);
      expect(report.authorActionedCount, 2);
      expect(report.availableActions, [
        'dismiss',
        'hide_content',
        'ban_user_7d',
        'ban_user_permanent',
      ]);
    });

    test('only actions that fit the target are offered', () {
      AdminReport reportOn(String type, {String? author}) =>
          AdminReport.fromJson({
            'report_id': 'rep',
            'target_type': type,
            'target_id': 't',
            'reason': 'spam',
            'created_at': '2026-11-01T10:00:00Z',
            'target_author_id': author,
          });

      expect(reportOn('business', author: 'o1').availableActions, [
        'dismiss',
        'suspend_business',
        'ban_user_7d',
        'ban_user_permanent',
      ]);
      expect(reportOn('business_image').availableActions, [
        'dismiss',
        'hide_content',
      ]);
      expect(reportOn('user').availableActions, ['dismiss']);
    });

    test('blocked users and pending verifications parse', () {
      final blocked = BlockedUser.fromJson({
        'blocked_id': 'u1',
        'blocked_name': 'Wally',
        'created_at': '2026-11-01T10:00:00Z',
      });
      expect(blocked.userId, 'u1');
      expect(blocked.name, 'Wally');

      final pending = PendingVerification.fromJson({
        'business_id': 'b1',
        'name': 'Biz',
        'category': 'Shop',
        'address': 'PAP',
        'owner_id': 'o1',
        'submitted_at': '2026-11-01T10:00:00Z',
        'patent_doc_url': 'o1/patent.pdf',
      });
      expect(pending.businessId, 'b1');
      expect(pending.patentDocUrl, 'o1/patent.pdf');
    });
  });

  group('Moderation errors and strings', () {
    test('ban and report errors map to localized messages', () {
      final localization = LocalizationService();
      const codes = {
        'HT006': 'error_account_banned',
        'HT007': 'error_report_own_content',
        'HT008': 'error_report_limit',
      };
      for (final entry in codes.entries) {
        final error = AppException.from(
          PostgrestException(message: 'internal detail', code: entry.key),
        );
        expect(error.kind, AppErrorKind.forbidden);
        expect(error.message, localization.t(entry.value));
        expect(error.message, isNot(contains('internal detail')));
      }
    });

    test('every reason, action and target has a label in every language', () {
      final keys = [
        for (final reason in reportReasons) 'report_reason_$reason',
        for (final action in [
          'dismiss',
          'hide_content',
          'suspend_business',
          'ban_user_7d',
          'ban_user_permanent',
        ])
          'moderation_action_$action',
        for (final target in ['review', 'business', 'business_image', 'user'])
          'moderation_target_$target',
      ];
      for (final lang in ['en', 'fr', 'ht']) {
        for (final key in keys) {
          expect(
            LocalizationService.translations[lang]!.containsKey(key),
            isTrue,
            reason: 'Missing "$key" in $lang',
          );
        }
      }
    });
  });
}
