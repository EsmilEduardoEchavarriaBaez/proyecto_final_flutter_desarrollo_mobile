import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias globales de apariencia e idioma (RF-COM-05, RF-COM-06).
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.localeCode,
  });

  final ThemeMode themeMode;

  /// Código de idioma (`'es'`, `'en'`) o `null` para seguir el sistema.
  final String? localeCode;

  Locale? get locale => localeCode == null ? null : Locale(localeCode!);

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? localeCode,
    bool clearLocale = false,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      localeCode: clearLocale ? null : (localeCode ?? this.localeCode),
    );
  }
}

/// Almacenamiento simple para las preferencias de la aplicación.
abstract class AppSettingsStore {
  Future<AppSettings?> load();
  Future<void> save(AppSettings settings);
}

class SharedPrefsAppSettingsStore implements AppSettingsStore {
  static const _themeKey = 'app_settings_theme_mode';
  static const _localeKey = 'app_settings_locale';

  @override
  Future<AppSettings?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeName = prefs.getString(_themeKey);
    final localeCode = prefs.getString(_localeKey);
    if (themeName == null && localeCode == null) return null;

    final themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == themeName,
      orElse: () => ThemeMode.system,
    );
    return AppSettings(themeMode: themeMode, localeCode: localeCode);
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, settings.themeMode.name);
    if (settings.localeCode == null) {
      await prefs.remove(_localeKey);
    } else {
      await prefs.setString(_localeKey, settings.localeCode!);
    }
  }
}

final appSettingsStoreProvider = Provider<AppSettingsStore>((ref) {
  return SharedPrefsAppSettingsStore();
});

class AppSettingsNotifier extends Notifier<AppSettings> {
  bool _userChanged = false;

  @override
  AppSettings build() {
    unawaited(_restore());
    return const AppSettings();
  }

  Future<void> _restore() async {
    try {
      final saved = await ref.read(appSettingsStoreProvider).load();
      if (saved == null || _userChanged) return;
      state = saved;
    } catch (_) {
      // En pruebas o si el almacenamiento falla, se mantienen los valores por
      // defecto.
    }
  }

  void _update(AppSettings next) {
    _userChanged = true;
    state = next;
    unawaited(
      ref.read(appSettingsStoreProvider).save(next).catchError((_) {}),
    );
  }

  void setThemeMode(ThemeMode mode) => _update(state.copyWith(themeMode: mode));

  void setLocaleCode(String? code) => _update(
    code == null
        ? state.copyWith(clearLocale: true)
        : state.copyWith(localeCode: code),
  );
}

final appSettingsProvider = NotifierProvider<AppSettingsNotifier, AppSettings>(
  AppSettingsNotifier.new,
);
