import 'album_record.dart';

/// Data model representing a Public Album fetched from `/api/v1/public/albums/`.
class PublicAlbum {
  const PublicAlbum({
    required this.id,
    required this.slug,
    required this.code,
    required this.nameEn,
    required this.nameAr,
    required this.dateLabelEn,
    required this.dateLabelAr,
    this.eventDate,
    required this.venueEn,
    required this.venueAr,
    required this.tagEn,
    required this.tagAr,
    required this.descriptionEn,
    required this.descriptionAr,
    required this.accessMode,
    required this.watermarkEnabled,
    required this.isPublished,
    required this.photoCount,
    required this.indexedCount,
    required this.coverThumbnailUrl,
    this.createdAt,
  });

  final String id;
  final String slug;
  final String code;
  final String nameEn;
  final String nameAr;
  final String dateLabelEn;
  final String dateLabelAr;
  final DateTime? eventDate;
  final String venueEn;
  final String venueAr;
  final String tagEn;
  final String tagAr;
  final String descriptionEn;
  final String descriptionAr;
  final String accessMode;
  final bool watermarkEnabled;
  final bool isPublished;
  final int photoCount;
  final int indexedCount;
  final String coverThumbnailUrl;
  final DateTime? createdAt;

  /// Primary display name (prefers English name, falls back to Arabic or slug)
  String get displayName {
    if (nameEn.trim().isNotEmpty) return nameEn;
    if (nameAr.trim().isNotEmpty) return nameAr;
    return slug.isNotEmpty ? slug : 'Untitled Album';
  }

  /// Category or Date Label (prefers English label, falls back to Arabic)
  String get dateLabel {
    if (dateLabelEn.trim().isNotEmpty) return dateLabelEn;
    if (dateLabelAr.trim().isNotEmpty) return dateLabelAr;
    return 'General';
  }

  /// Event Venue (prefers English venue, falls back to Arabic)
  String get venue {
    if (venueEn.trim().isNotEmpty) return venueEn;
    if (venueAr.trim().isNotEmpty) return venueAr;
    return '';
  }

  /// Album Description (prefers English description, falls back to Arabic)
  String get description {
    if (descriptionEn.trim().isNotEmpty) return descriptionEn;
    if (descriptionAr.trim().isNotEmpty) return descriptionAr;
    return '';
  }

  factory PublicAlbum.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      if (val is String && val.isNotEmpty) {
        return DateTime.tryParse(val);
      }
      return null;
    }

    return PublicAlbum(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      nameEn: (json['name_en'] ?? '').toString(),
      nameAr: (json['name_ar'] ?? '').toString(),
      dateLabelEn: (json['date_label_en'] ?? '').toString(),
      dateLabelAr: (json['date_label_ar'] ?? '').toString(),
      eventDate: parseDate(json['event_date']),
      venueEn: (json['venue_en'] ?? '').toString(),
      venueAr: (json['venue_ar'] ?? '').toString(),
      tagEn: (json['tag_en'] ?? '').toString(),
      tagAr: (json['tag_ar'] ?? '').toString(),
      descriptionEn: (json['description_en'] ?? '').toString(),
      descriptionAr: (json['description_ar'] ?? '').toString(),
      accessMode: (json['access_mode'] ?? 'public').toString(),
      watermarkEnabled: json['watermark_enabled'] == true,
      isPublished: json['is_published'] == true,
      photoCount: (json['photo_count'] as num?)?.toInt() ?? 0,
      indexedCount: (json['indexed_count'] as num?)?.toInt() ?? 0,
      coverThumbnailUrl: (json['cover_thumbnail_url'] ?? '').toString(),
      createdAt: parseDate(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'slug': slug,
        'code': code,
        'name_en': nameEn,
        'name_ar': nameAr,
        'date_label_en': dateLabelEn,
        'date_label_ar': dateLabelAr,
        'event_date': eventDate?.toIso8601String(),
        'venue_en': venueEn,
        'venue_ar': venueAr,
        'tag_en': tagEn,
        'tag_ar': tagAr,
        'description_en': descriptionEn,
        'description_ar': descriptionAr,
        'access_mode': accessMode,
        'watermark_enabled': watermarkEnabled,
        'is_published': isPublished,
        'photo_count': photoCount,
        'indexed_count': indexedCount,
        'cover_thumbnail_url': coverThumbnailUrl,
        'created_at': createdAt?.toIso8601String(),
      };

  /// Converts this PublicAlbum to a local [AlbumRecord] suitable for tethering and SQLite storage
  AlbumRecord toAlbumRecord() {
    final albumDate = eventDate ?? createdAt ?? DateTime.now();
    final albumName = displayName;
    final albumLabel = dateLabel;
    return AlbumRecord(
      name: albumName,
      date: albumDate,
      description: description,
      label: albumLabel,
      createdAt: createdAt ?? DateTime.now(),
      photoCount: photoCount,
      slug: slug.isNotEmpty ? slug : null,
      code: code.isNotEmpty ? code : null,
      remoteId: id.isNotEmpty ? id : null,
      venue: venue.isNotEmpty ? venue : null,
      coverThumbnailUrl: coverThumbnailUrl.isNotEmpty ? coverThumbnailUrl : null,
    );
  }
}

/// Data model representing a paginated response of Public Albums from `/api/v1/public/albums/my-albums/`
class PaginatedPublicAlbums {
  const PaginatedPublicAlbums({
    required this.count,
    this.next,
    this.previous,
    required this.albums,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<PublicAlbum> albums;

  bool get hasNext => next != null && next!.isNotEmpty;
  bool get hasPrevious => previous != null && previous!.isNotEmpty;

  factory PaginatedPublicAlbums.fromJson(dynamic json) {
    if (json is Map<String, dynamic> || json is Map) {
      final map = (json is Map<String, dynamic>)
          ? json
          : (json as Map).cast<String, dynamic>();
      final rawResults = map['results'];
      List<PublicAlbum> albumList = [];
      if (rawResults is List) {
        albumList = rawResults
            .whereType<Map>()
            .map((item) => PublicAlbum.fromJson(item.cast<String, dynamic>()))
            .toList();
      }
      return PaginatedPublicAlbums(
        count: (map['count'] as num?)?.toInt() ?? albumList.length,
        next: map['next'] as String?,
        previous: map['previous'] as String?,
        albums: albumList,
      );
    } else if (json is List) {
      final albumList = json
          .whereType<Map>()
          .map((item) => PublicAlbum.fromJson(item.cast<String, dynamic>()))
          .toList();
      return PaginatedPublicAlbums(
        count: albumList.length,
        albums: albumList,
      );
    }
    return const PaginatedPublicAlbums(count: 0, albums: []);
  }

  Map<String, dynamic> toJson() => {
        'count': count,
        'next': next,
        'previous': previous,
        'results': albums.map((a) => a.toJson()).toList(),
      };
}

