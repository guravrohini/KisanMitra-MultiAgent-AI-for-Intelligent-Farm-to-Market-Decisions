import 'package:flutter/material.dart';
import '../core/storage/local_storage.dart';

class LanguageProvider extends ChangeNotifier {
  String _languageCode = 'en';

  String get languageCode => _languageCode;

  Future<void> loadLanguage() async {
    _languageCode = await LocalStorage.getLanguagePref();
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    _languageCode = code;
    await LocalStorage.saveLanguagePref(code);
    notifyListeners();
  }

  // Trilingual helper: returns the appropriate string based on current language
  String t(String en, String mr, String hi) {
    if (_languageCode == 'mr') return mr;
    if (_languageCode == 'hi') return hi;
    return en;
  }

  // Language display names
  static const languages = [
    {'code': 'en', 'name': 'English', 'native': 'English'},
    {'code': 'mr', 'name': 'Marathi', 'native': 'मराठी'},
    {'code': 'hi', 'name': 'Hindi', 'native': 'हिंदी'},
  ];
}
