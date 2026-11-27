import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_constants.dart';

class SharedPrefService extends GetxService {
  late SharedPreferences _prefs;

  Future<SharedPrefService> init() async {
    _prefs = await SharedPreferences.getInstance();
    return this;
  }

  // Onboarding Status
  Future<bool> setHasSeenOnboarding(bool seen) async {
    return await _prefs.setBool(AppConstants.hasSeenOnboardingKey, seen);
  }

  bool getHasSeenOnboarding() {
    return _prefs.getBool(AppConstants.hasSeenOnboardingKey) ?? false;
  }

  // Auth Status & Tokens
  Future<bool> setIsLoggedIn(bool loggedIn) async {
    return await _prefs.setBool(AppConstants.isLoggedInKey, loggedIn);
  }

  bool isLoggedIn() {
    final tokenExists = getToken() != null && getToken()!.isNotEmpty;
    return tokenExists;
  }

  Future<bool> setToken(String token) async {
    await setIsLoggedIn(token.isNotEmpty);
    return await _prefs.setString(AppConstants.tokenKey, token);
  }

  String? getToken() {
    return _prefs.getString(AppConstants.tokenKey);
  }

  Future<bool> setRefreshToken(String refreshToken) async {
    return await _prefs.setString(AppConstants.refreshTokenKey, refreshToken);
  }

  String? getRefreshToken() {
    return _prefs.getString(AppConstants.refreshTokenKey);
  }

  // User Data Storage
  Future<bool> setUserData(String userDataJson) async {
    return await _prefs.setString(AppConstants.userKey, userDataJson);
  }

  String? getUserData() {
    return _prefs.getString(AppConstants.userKey);
  }

  // Clear session on logout
  Future<bool> clearSession() async {
    await _prefs.remove(AppConstants.tokenKey);
    await _prefs.remove(AppConstants.refreshTokenKey);
    await _prefs.remove(AppConstants.userKey);
    return await _prefs.setBool(AppConstants.isLoggedInKey, false);
  }

  Future<bool> clearAll() async {
    return await _prefs.clear();
  }

  // Remember Me & Saved Credentials
  static const String rememberMeKey = 'REMEMBER_ME_KEY';
  static const String savedEmailKey = 'SAVED_EMAIL_KEY';
  static const String savedPasswordKey = 'SAVED_PASSWORD_KEY';

  Future<bool> setRememberMe(bool remember) async {
    return await _prefs.setBool(rememberMeKey, remember);
  }

  bool getRememberMe() {
    return _prefs.getBool(rememberMeKey) ?? true;
  }

  Future<bool> setSavedEmail(String email) async {
    return await _prefs.setString(savedEmailKey, email);
  }

  String? getSavedEmail() {
    return _prefs.getString(savedEmailKey);
  }

  Future<bool> setSavedPassword(String password) async {
    return await _prefs.setString(savedPasswordKey, password);
  }

  String? getSavedPassword() {
    return _prefs.getString(savedPasswordKey);
  }

  Future<void> saveCredentials({
    required String email,
    required String password,
    required bool remember,
  }) async {
    await setRememberMe(remember);
    if (remember) {
      await setSavedEmail(email);
      await setSavedPassword(password);
    } else {
      await clearSavedCredentials();
    }
  }

  Future<void> clearSavedCredentials() async {
    await _prefs.remove(savedEmailKey);
    await _prefs.remove(savedPasswordKey);
    await _prefs.setBool(rememberMeKey, false);
  }

  // Dashboard Cache
  static const String _dashboardCachePrefix = 'CACHED_DASHBOARD_DATA_';

  Future<bool> setCachedDashboardData(String filter, String jsonString) async {
    return await _prefs.setString('$_dashboardCachePrefix$filter', jsonString);
  }

  String? getCachedDashboardData(String filter) {
    return _prefs.getString('$_dashboardCachePrefix$filter');
  }

  Future<void> clearDashboardCache() async {
    final keys = _prefs.getKeys().where((k) => k.startsWith(_dashboardCachePrefix)).toList();
    for (final k in keys) {
      await _prefs.remove(k);
    }
  }

  // Shipper Request ID
  static const String _lastShipperRequestIdKey = 'last_shipper_request_id';

  Future<bool> setLastShipperRequestId(String id) async {
    return await _prefs.setString(_lastShipperRequestIdKey, id);
  }

  String? getLastShipperRequestId() {
    return _prefs.getString(_lastShipperRequestIdKey);
  }

  // Walkthrough Status & Preferences
  static const String _walkthroughCompletedKey = 'has_completed_plant_walkthrough';
  static const String _walkthroughVoiceEnabledKey = 'walkthrough_voice_enabled';

  Future<bool> setWalkthroughCompleted(bool completed) async {
    return await _prefs.setBool(_walkthroughCompletedKey, completed);
  }

  bool isWalkthroughCompleted() {
    return _prefs.getBool(_walkthroughCompletedKey) ?? false;
  }

  Future<bool> setWalkthroughVoiceEnabled(bool enabled) async {
    return await _prefs.setBool(_walkthroughVoiceEnabledKey, enabled);
  }

  bool isWalkthroughVoiceEnabled() {
    return _prefs.getBool(_walkthroughVoiceEnabledKey) ?? true;
  }

  Future<bool> resetWalkthrough() async {
    return await _prefs.remove(_walkthroughCompletedKey);
  }
}


