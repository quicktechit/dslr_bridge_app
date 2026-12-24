/// Data model for Cameraman Profile matching backend schema.
///
/// Schema:
/// * [id] (required)
/// * [username] (required, string)
/// * [email] (optional, string)
/// * [firstName] (`first_name`, string)
/// * [lastName] (`last_name`, string)
/// * [fullName] (`full_name`, required, string)
/// * [isActive] (`is_active`, required, bool)
/// * [isStaff] (`is_staff`, required, bool)
/// * [dateJoined] (`date_joined`, required, DateTime)
class CameramanProfile {
  const CameramanProfile({
    required this.id,
    required this.username,
    this.email,
    this.firstName = '',
    this.lastName = '',
    required this.fullName,
    this.isActive = true,
    this.isStaff = false,
    required this.dateJoined,
  });

  final dynamic id;
  final String username;
  final String? email;
  final String? firstName;
  final String? lastName;
  final String fullName;
  final bool isActive;
  final bool isStaff;
  final DateTime dateJoined;

  factory CameramanProfile.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;
    final dj = json['date_joined'] ?? json['dateJoined'];
    if (dj is String) {
      parsedDate = DateTime.tryParse(dj) ?? DateTime.now();
    } else if (dj is DateTime) {
      parsedDate = dj;
    } else {
      parsedDate = DateTime.now();
    }

    final fn = (json['first_name'] ?? json['firstName']) as String? ?? '';
    final ln = (json['last_name'] ?? json['lastName']) as String? ?? '';

    // Construct full_name if not provided directly
    String computedFullName = (json['full_name'] ?? json['fullName']) as String? ?? '';
    if (computedFullName.isEmpty) {
      computedFullName = '$fn $ln'.trim();
      if (computedFullName.isEmpty) {
        computedFullName = json['username'] as String? ?? 'Cameraman';
      }
    }

    return CameramanProfile(
      id: json['id'] ?? 0,
      username: json['username'] as String? ?? '',
      email: json['email'] as String?,
      firstName: fn,
      lastName: ln,
      fullName: computedFullName,
      isActive: json['is_active'] ?? json['isActive'] ?? true,
      isStaff: json['is_staff'] ?? json['isStaff'] ?? false,
      dateJoined: parsedDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      if (email != null) 'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'full_name': fullName,
      'is_active': isActive,
      'is_staff': isStaff,
      'date_joined': dateJoined.toIso8601String(),
    };
  }

  CameramanProfile copyWith({
    dynamic id,
    String? username,
    String? email,
    String? firstName,
    String? lastName,
    String? fullName,
    bool? isActive,
    bool? isStaff,
    DateTime? dateJoined,
  }) {
    return CameramanProfile(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      fullName: fullName ?? this.fullName,
      isActive: isActive ?? this.isActive,
      isStaff: isStaff ?? this.isStaff,
      dateJoined: dateJoined ?? this.dateJoined,
    );
  }
}
