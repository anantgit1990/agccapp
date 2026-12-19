import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLanguage {
  const AppLanguage(this.code, this.englishName, this.nativeName);

  final String code;
  final String englishName;
  final String nativeName;
}

const appLanguages = [
  AppLanguage('en', 'English', 'English'),
  AppLanguage('hi', 'Hindi', 'हिंदी'),
  AppLanguage('bn', 'Bangla', 'বাংলা'),
  AppLanguage('ta', 'Tamil', 'தமிழ்'),
  AppLanguage('mr', 'Marathi', 'मराठी'),
  AppLanguage('gu', 'Gujarati', 'ગુજરાતી'),
  AppLanguage('kn', 'Kannada', 'ಕನ್ನಡ'),
  AppLanguage('ml', 'Malayalam', 'മലയാളം'),
  AppLanguage('or', 'Odia', 'ଓଡ଼ିଆ'),
  AppLanguage('pa', 'Punjabi', 'ਪੰਜਾਬੀ'),
  AppLanguage('te', 'Telugu', 'తెలుగు'),
];

/// The user's chosen language, saved on the device. Screens show in that language once its
/// lib/l10n/app_<code>.arb exists; until then Flutter falls back to English.
class LocaleState extends ChangeNotifier {
  static const _key = 'preferred_language';

  String? _code;

  String get code => _code ?? 'en';
  Locale get locale => Locale(code);

  Future<void> load() async {
    try {
      _code = (await SharedPreferences.getInstance()).getString(_key);
    } catch (_) {
      // No saved preference available; English is used.
    }
    notifyListeners();
  }

  Future<void> select(String code) async {
    _code = code;
    notifyListeners();
    try {
      await (await SharedPreferences.getInstance()).setString(_key, code);
    } catch (_) {
      // The choice still applies for this session.
    }
  }
}
