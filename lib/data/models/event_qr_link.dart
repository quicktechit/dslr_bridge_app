/// Data model representing an Event QR Link from API `/api/v1/events/{event_id}/qr-links/`.
class EventQrLink {
  const EventQrLink({
    required this.id,
    required this.token,
    this.expiresAt,
    required this.isRevoked,
    this.createdAt,
    this.createdBy,
    required this.shareUrl,
  });

  final int id;
  final String token;
  final DateTime? expiresAt;
  final bool isRevoked;
  final DateTime? createdAt;
  final int? createdBy;
  final String shareUrl;

  factory EventQrLink.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is String && val.isNotEmpty) {
        return DateTime.tryParse(val);
      }
      return null;
    }

    return EventQrLink(
      id: (json['id'] as num?)?.toInt() ?? 0,
      token: (json['token'] ?? '').toString(),
      expiresAt: parseDate(json['expires_at']),
      isRevoked: json['is_revoked'] == true,
      createdAt: parseDate(json['created_at']),
      createdBy: (json['created_by'] as num?)?.toInt(),
      shareUrl: (json['share_url'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'token': token,
        'expires_at': expiresAt?.toIso8601String(),
        'is_revoked': isRevoked,
        'created_at': createdAt?.toIso8601String(),
        'created_by': createdBy,
        'share_url': shareUrl,
      };
}
