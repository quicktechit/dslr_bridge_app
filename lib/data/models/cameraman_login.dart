/// Data model for Cameraman Login payload matching backend schema.
///
/// Schema:
/// * [username] (required, username or email address; supports default admin 'khan' and registered cameramen)
/// * [password] (required, string)
class CameramanLogin {
  const CameramanLogin({
    required this.username,
    required this.password,
  });

  final String username;
  final String password;

  Map<String, dynamic> toJson() {
    return {
      'username': username.trim(),
      'password': password,
    };
  }

  factory CameramanLogin.fromJson(Map<String, dynamic> json) {
    return CameramanLogin(
      username: json['username'] as String? ?? '',
      password: json['password'] as String? ?? '',
    );
  }

  static String? validateUsername(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Username or email is required';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    return null;
  }
}
