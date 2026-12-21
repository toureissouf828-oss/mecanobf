import 'package:flutter/material.dart';

// ============================================================
// MécanoBF — Jetons de design (étape 7)
// Une seule source de vérité pour les couleurs : chaque écran
// et le thème de l'application utilisent ces constantes.
// Direction : « L'appli ressemble à un bon atelier : rangée,
// solide, et on trouve la bonne clé tout de suite. »
// ============================================================

/// Couleurs de MécanoBF.
class CouleursMecanobf {
  CouleursMecanobf._();

  /// Vert forêt : couleur principale, AppBar, titres, fonds sombres.
  static const Color vertForet = Color(0xFF0A4533);

  /// Vert forêt profond : états appuyés et surfaces sombres.
  static const Color vertForetProfond = Color(0xFF072A1F);

  /// Blanc cassé : fond principal de l'application.
  static const Color blancCasse = Color(0xFFF7F6F5);

  /// Vert lime : accent, réservé à l'action principale et aux
  /// repères importants (boutons principaux, disponibilité).
  static const Color vertLime = Color(0xFFC8F366);

  /// Encre : texte principal sur fond clair.
  static const Color encre = Color(0xFF1C2420);

  /// Texte secondaire : gris-vert, pour les informations
  /// complémentaires (distance, horaires, sous-titres).
  static const Color texteSecondaire = Color(0xFF5A6B62);

  /// Bordure discrète des cartes et des champs.
  static const Color bordure = Color(0xFFD8D5D0);

  /// Bordure encore plus discrète, pour les séparations à
  /// l'intérieur d'une carte.
  static const Color bordureLegere = Color(0xFFE8E5E2);

  /// Rouge brique : erreurs et « fermé », teinté vers la palette
  /// au lieu du rouge vif des composants par défaut.
  static const Color rougeBrique = Color(0xFFA63A2B);

  /// Ambre profond : étoiles des avis. Les étoiles sont du
  /// contenu, pas du chrome : leur couleur habituelle est gardée,
  /// assourdie pour rester dans la palette.
  static const Color ambre = Color(0xFFC77F0A);
}
