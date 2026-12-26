import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final preferencesProvider = Provider<SharedPreferences?>((ref) => null);
final appearanceProvider = NotifierProvider<Appearance, ThemeMode>(
  Appearance.new,
);

class Appearance extends Notifier<ThemeMode> {
  static const _key = 'inbly.appearance';
  @override
  ThemeMode build() {
    final saved = ref.watch(preferencesProvider)?.getString(_key);
    return ThemeMode.values.where((mode) => mode.name == saved).firstOrNull ??
        ThemeMode.system;
  }

  Future<bool> select(ThemeMode mode) async {
    state = mode;
    try {
      return await ref.read(preferencesProvider)?.setString(_key, mode.name) ??
          false;
    } on Exception {
      return false;
    }
  }
}
