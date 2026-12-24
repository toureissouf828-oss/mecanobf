import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Préférences et données gardées sur l'appareil.
class ServicePreferences {
  static final ValueNotifier<ThemeMode> theme =
      ValueNotifier<ThemeMode>(ThemeMode.system);
  static bool satellite = true;

  static Future<void> charger() async {
    final p = await SharedPreferences.getInstance();
    theme.value = ThemeMode.values.asNameMap()[p.getString('theme')] ??
        ThemeMode.system;
    satellite = p.getBool('satellite') ?? true;
  }

  static Future<void> definirTheme(ThemeMode mode) async {
    theme.value = mode;
    final p = await SharedPreferences.getInstance();
    await p.setString('theme', mode.name);
  }

  static Future<void> definirSatellite(bool valeur) async {
    satellite = valeur;
    final p = await SharedPreferences.getInstance();
    await p.setBool('satellite', valeur);
  }

  /// Atelier saisi sans réseau. Ne contient jamais le mot de passe.
  static Future<void> garderAtelier(Map<String, dynamic>? atelier) async {
    final p = await SharedPreferences.getInstance();
    if (atelier == null) {
      await p.remove('atelier_en_attente');
    } else {
      await p.setString('atelier_en_attente', jsonEncode(atelier));
    }
  }

  static Future<Map<String, dynamic>?> atelierEnAttente() async {
    final p = await SharedPreferences.getInstance();
    final texte = p.getString('atelier_en_attente');
    return texte == null
        ? null
        : jsonDecode(texte) as Map<String, dynamic>;
  }
}
