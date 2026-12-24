/// Data model for creating or fetching an album via POST `/api/v1/public/albums/get-or-create/`.
class CreateAlbumRequest {
  const CreateAlbumRequest({
    required this.slug,
    this.code = '',
    required this.nameEn,
    this.nameAr = '',
    this.dateLabelEn = 'Wedding',
    this.dateLabelAr = 'حفل زفاف',
    this.venueEn = 'Doha, Qatar',
    this.venueAr = 'قطر',
    required this.eventDate,
    this.tagEn = '',
    this.tagAr = '',
    this.descriptionEn = '',
    this.descriptionAr = '',
    this.watermarkEnabled = true,
  });

  final String slug;
  final String code;
  final String nameEn;
  final String nameAr;
  final String dateLabelEn;
  final String dateLabelAr;
  final String venueEn;
  final String venueAr;

  /// ISO Date format YYYY-MM-DD
  final String eventDate;
  final String tagEn;
  final String tagAr;
  final String descriptionEn;
  final String descriptionAr;
  final bool watermarkEnabled;

  Map<String, dynamic> toJson() => {
        'slug': slug,
        'code': code,
        'name_en': nameEn,
        'name_ar': nameAr,
        'date_label_en': dateLabelEn,
        'date_label_ar': dateLabelAr,
        'venue_en': venueEn,
        'venue_ar': venueAr,
        'event_date': eventDate,
        'tag_en': tagEn,
        'tag_ar': tagAr,
        'description_en': descriptionEn,
        'description_ar': descriptionAr,
        'watermark_enabled': watermarkEnabled,
      };

  factory CreateAlbumRequest.fromJson(Map<String, dynamic> json) {
    return CreateAlbumRequest(
      slug: (json['slug'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      nameEn: (json['name_en'] ?? '').toString(),
      nameAr: (json['name_ar'] ?? '').toString(),
      dateLabelEn: (json['date_label_en'] ?? 'Wedding').toString(),
      dateLabelAr: (json['date_label_ar'] ?? 'حفل زفاف').toString(),
      venueEn: (json['venue_en'] ?? 'Doha, Qatar').toString(),
      venueAr: (json['venue_ar'] ?? 'قطر').toString(),
      eventDate: (json['event_date'] ?? '').toString(),
      tagEn: (json['tag_en'] ?? '').toString(),
      tagAr: (json['tag_ar'] ?? '').toString(),
      descriptionEn: (json['description_en'] ?? '').toString(),
      descriptionAr: (json['description_ar'] ?? '').toString(),
      watermarkEnabled: json['watermark_enabled'] == true,
    );
  }
}
