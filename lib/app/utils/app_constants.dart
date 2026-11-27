class AppConstants {
  AppConstants._();

  static const String appName = 'Steel Building Depot Plant';

  // API Base URL
  static const String baseUrl = 'https://uat.flyweistechnology.com/api/';
  static String get serverOrigin => Uri.parse(baseUrl).origin;

  // Timeout
  static const int connectionTimeout = 30000;
  static const int receiveTimeout = 30000;

  // Shared Preferences Keys
  static const String tokenKey = 'TOKEN_KEY';
  static const String refreshTokenKey = 'REFRESH_TOKEN_KEY';
  static const String userKey = 'USER_KEY';
  static const String themeKey = 'THEME_KEY';
  static const String hasSeenOnboardingKey = 'HAS_SEEN_ONBOARDING_KEY';
  static const String isLoggedInKey = 'IS_LOGGED_IN_KEY';
}
