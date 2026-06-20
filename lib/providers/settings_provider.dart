import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SettingsState {
  final ThemeMode themeMode;
  final bool driverMode;
  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.driverMode = false,
  });

  SettingsState copyWith({ThemeMode? themeMode, bool? driverMode}) =>
      SettingsState(
        themeMode: themeMode ?? this.themeMode,
        driverMode: driverMode ?? this.driverMode,
      );
}

class Settings extends Notifier<SettingsState> {
  @override
  SettingsState build() => const SettingsState();

  void toggleDarkMode(bool enabled) {
    state = state.copyWith(
      themeMode: enabled ? ThemeMode.dark : ThemeMode.light,
    );
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  void setDriverMode(bool enabled) {
    state = state.copyWith(driverMode: enabled);
  }
}

final settingsProvider = NotifierProvider<Settings, SettingsState>(
  Settings.new,
);
