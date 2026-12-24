class AlbumRecord {
  const AlbumRecord({
    this.id,
    required this.name,
    required this.date,
    required this.description,
    required this.label,
    required this.createdAt,
    this.photoCount = 0,
    this.coverPhotoPath,
  });

  final int? id;
  final String name;
  final DateTime date;
  final String description;
  final String label;
  final DateTime createdAt;
  final int photoCount;
  final String? coverPhotoPath;

  AlbumRecord copyWith({
    int? id,
    String? name,
    DateTime? date,
    String? description,
    String? label,
    DateTime? createdAt,
    int? photoCount,
    String? coverPhotoPath,
  }) {
    return AlbumRecord(
      id: id ?? this.id,
      name: name ?? this.name,
      date: date ?? this.date,
      description: description ?? this.description,
      label: label ?? this.label,
      createdAt: createdAt ?? this.createdAt,
      photoCount: photoCount ?? this.photoCount,
      coverPhotoPath: coverPhotoPath ?? this.coverPhotoPath,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'date': date.millisecondsSinceEpoch,
        'description': description,
        'label': label,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory AlbumRecord.fromMap(
    Map<String, Object?> map, {
    int photoCount = 0,
    String? coverPhotoPath,
  }) {
    return AlbumRecord(
      id: map['id'] as int?,
      name: map['name'] as String,
      date: DateTime.fromMillisecondsSinceEpoch(
        (map['date'] as num).toInt(),
      ),
      description: (map['description'] as String?) ?? '',
      label: (map['label'] as String?) ?? 'General',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['created_at'] as num).toInt(),
      ),
      photoCount: photoCount,
      coverPhotoPath: coverPhotoPath,
    );
  }
}
