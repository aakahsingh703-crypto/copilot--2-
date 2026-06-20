import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Supported languages
class SupportedLanguage {
  final String code;
  final String name;
  final Locale locale;

  SupportedLanguage({
    required this.code,
    required this.name,
    required this.locale,
  });
}

final supportedLanguages = [
  SupportedLanguage(code: 'en', name: 'English', locale: const Locale('en')),
  SupportedLanguage(code: 'hi', name: 'हिंदी', locale: const Locale('hi')),
  SupportedLanguage(code: 'fr', name: 'Français', locale: const Locale('fr')),
  SupportedLanguage(code: 'de', name: 'Deutsch', locale: const Locale('de')),
  SupportedLanguage(code: 'es', name: 'Español', locale: const Locale('es')),
];

// Language provider using Notifier (Riverpod 3.0)
class LanguageNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    // Load language asynchronously
    Future.microtask(() => _loadLanguage());
    return const Locale('en');
  }

  Future<void> _loadLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('selected_language') ?? 'en';
      state = Locale(languageCode);
    } catch (e) {
      // Default to English if loading fails
      state = const Locale('en');
    }
  }

  Future<void> setLanguage(Locale locale) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selected_language', locale.languageCode);
      state = locale;
    } catch (e) {
      // If saving fails, still update the state
      state = locale;
    }
  }

  SupportedLanguage? getCurrentLanguage() {
    return supportedLanguages.firstWhere(
      (lang) => lang.code == state.languageCode,
      orElse: () => supportedLanguages.first,
    );
  }
}

final languageProvider = NotifierProvider<LanguageNotifier, Locale>(() {
  return LanguageNotifier();
});
