/// One video the user submitted for Promo Credits.
/// Internal budget / admin notes are never sent by the server.
class PromoSubmission {
  final int id;
  final String platform;
  final String videoUrl;
  final String category;
  final String tier;
  final String status;
  final String statusLabel;
  final String message;
  final DateTime? createdAt;

  PromoSubmission({
    required this.id,
    required this.platform,
    required this.videoUrl,
    required this.category,
    required this.tier,
    required this.status,
    required this.statusLabel,
    required this.message,
    required this.createdAt,
  });

  static String _s(dynamic v) => v == null ? '' : v.toString();

  static DateTime? _date(dynamic v) {
    if (v == null) return null;
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v * 1000);
    final String s = v.toString();
    final int? n = int.tryParse(s);
    if (n != null) return DateTime.fromMillisecondsSinceEpoch(n * 1000);
    return DateTime.tryParse(s);
  }

  factory PromoSubmission.fromJson(Map<String, dynamic> json) {
    final String status = _s(json['status']);
    String label = _s(json['status_label']);
    if (label.isEmpty) label = _s(json['statusLabel']);
    if (label.isEmpty) label = labelFor(status);
    String msg = _s(json['user_message']);
    if (msg.isEmpty) msg = _s(json['message']);
    return PromoSubmission(
      id: int.tryParse(_s(json['id'])) ?? 0,
      platform: _s(json['platform']),
      videoUrl: _s(json['video_url']),
      category: _s(json['category']),
      tier: _s(json['subscriber_tier']),
      status: status,
      statusLabel: label,
      message: msg,
      createdAt: _date(json['created_at']),
    );
  }

  static String labelFor(String status) {
    switch (status) {
      case 'IN_REVIEW':
        return 'In review';
      case 'PROCESSING':
        return 'Processing';
      case 'CAMPAIGN_RUNNING':
        return 'Campaign running';
      case 'COMPLETED':
        return 'Completed';
      case 'REJECTED':
        return 'Not approved';
      default:
        return status;
    }
  }

  static String categoryLabel(String c) {
    switch (c) {
      case 'FULL_REVIEW':
        return 'Full app review';
      case 'MID_ROLL_MENTION':
        return 'Mention inside a video';
      default:
        return c;
    }
  }

  static String platformLabel(String p) {
    switch (p.toUpperCase()) {
      case 'YOUTUBE':
        return 'YouTube';
      case 'FACEBOOK':
        return 'Facebook';
      case 'OTHER':
        return 'Other';
      default:
        return p;
    }
  }
}
