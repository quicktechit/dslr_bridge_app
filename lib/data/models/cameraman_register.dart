/// Data model for Cameraman Registration payload matching backend schema.
///
/// Schema:
/// * [username] (required, max 150)
/// * [email] (required, string email format)
/// * [password] (required, min 8)
/// * [firstName] (optional, max 150)
/// * [lastName] (optional, max 150)
class CameramanRegister {
  const CameramanRegister({
    required this.username,
    required this.email,
    required this.password,
    this.firstName = '',
    this.lastName = '',
  });

  final String username;
  final String email;
  final String password;
  final String firstName;
  final String lastName;

  Map<String, dynamic> toJson() {
    return {
      'username': username.trim(),
      'email': email.trim(),
      'password': password,
      if (firstName.trim().isNotEmpty) 'first_name': firstName.trim(),
      if (lastName.trim().isNotEmpty) 'last_name': lastName.trim(),
    };
  }

  factory CameramanRegister.fromJson(Map<String, dynamic> json) {
    return CameramanRegister(
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      password: json['password'] as String? ?? '',
      firstName: (json['first_name'] ?? json['firstName']) as String? ?? '',
      lastName: (json['last_name'] ?? json['lastName']) as String? ?? '',
    );
  }

  /// Validation checks
  static String? validateUsername(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Username is required';
    }
    if (value.trim().length > 150) {
      return 'Username cannot exceed 150 characters';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email address is required';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters long';
    }
    return null;
  }

  static String? validateFirstName(String? value) {
    if (value != null && value.trim().length > 150) {
      return 'First name cannot exceed 150 characters';
    }
    return null;
  }

  static String? validateLastName(String? value) {
    if (value != null && value.trim().length > 150) {
      return 'Last name cannot exceed 150 characters';
    }
    return null;
  }
}
