/// Centralized API endpoint constants and definitions.
class ApiList {
  ApiList._();

  /// Main Base URL for the backend API
  static const String baseUrl = 'http://192.168.0.134:8000/api/v1';
  // static const String baseUrl = 'https://dailyshoppingbackend.alabadan.com/api/v1';

  /// Studio Auth Login API endpoint path
  static const String studioAuthLogin = '/studio/auth/login/';

  /// Studio Auth Register API endpoint path
  static const String studioAuthRegister = '/studio/auth/register/';

  /// Auth Profile API endpoint path
  static const String authProfile = '/studio/auth/profile/';

  /// Deprecated alias for authProfile
  static const String studioAuthProfile = authProfile;

  /// Public Events API endpoint path
  static const String publicEvents = '/public/events/my-events/';
  static const String publicAlbums = publicEvents;

  /// Public Events Get-or-Create API endpoint path
  static const String publicEventsGetOrCreate = '/public/events/get-or-create/';
  static const String publicAlbumsGetOrCreate = publicEventsGetOrCreate;

  /// Studio Event Photos API endpoint path for a given [slug]
  static String studioEventPhotos(String slug) => '/studio/events/$slug/photos/';

  /// Studio Event Photos Direct Upload API endpoint path for a given [slug]
  static String studioEventPhotosUpload(String slug) => '/studio/events/$slug/photos/upload/';

  /// Event QR Links API endpoint path for a given [eventId]
  static String studioEventQrLinks(String eventId) => '/events/$eventId/qr-links/';

  /// Alias for studioEventQrLinks
  static String eventQrLinks(String eventId) => studioEventQrLinks(eventId);
}
