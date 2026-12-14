import 'package:flutter/cupertino.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const _keyDarkMode = 'travelmate_dark_mode';
  static const _keyOnboardingDone = 'travelmate_onboarding_done';

  Brightness _brightness = Brightness.light;
  bool _onboardingCompleted = false;
  bool _preferencesLoaded = false;

  Brightness get brightness => _brightness;
  bool get isDark => _brightness == Brightness.dark;
  bool get onboardingCompleted => _onboardingCompleted;
  bool get preferencesLoaded => _preferencesLoaded;

  Future<void> loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDarkSaved = prefs.getBool(_keyDarkMode) ?? false;
      _brightness = isDarkSaved ? Brightness.dark : Brightness.light;
      _onboardingCompleted = prefs.getBool(_keyOnboardingDone) ?? false;
    } catch (_) {
      _brightness = Brightness.light;
      _onboardingCompleted = false;
    } finally {
      _preferencesLoaded = true;
      notifyListeners();
    }
  }

  Future<void> setDarkMode(bool dark) async {
    _brightness = dark ? Brightness.dark : Brightness.light;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyDarkMode, dark);
    } catch (_) {}
  }

  Future<void> toggleTheme() => setDarkMode(!isDark);

  Future<void> completeOnboarding() async {
    _onboardingCompleted = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyOnboardingDone, true);
    } catch (_) {}
  }
}
