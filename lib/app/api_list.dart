/// Centralized API endpoint constants and definitions.
class ApiList {
  ApiList._();

  /// Main Base URL for the backend API
  static const String baseUrl = 'https://dailyshoppingbackend.alabadan.com/api/v1';

  /// Studio Auth Login API endpoint path
  static const String studioAuthLogin = '/studio/auth/login/';

  /// Studio Auth Register API endpoint path
  static const String studioAuthRegister = '/studio/auth/register/';

  /// Auth Profile API endpoint path
  static const String authProfile = '/studio/auth/profile/';

  /// Deprecated alias for authProfile
  static const String studioAuthProfile = authProfile;

  /// Public Albums API endpoint path
  static const String publicAlbums = '/public/albums/';

  /// Public Albums Get-or-Create API endpoint path
  static const String publicAlbumsGetOrCreate = '/public/albums/get-or-create/';

  /// Studio Event Photos API endpoint path for a given [slug]
  static String studioEventPhotos(String slug) => '/studio/events/$slug/photos/';

  /// Studio Event Photos Direct Upload API endpoint path for a given [slug]
  static String studioEventPhotosUpload(String slug) => '/studio/events/$slug/photos/upload/';
}
