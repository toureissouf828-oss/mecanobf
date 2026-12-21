import 'package:geolocator/geolocator.dart';

/// Position GPS simplifiée utilisée par l'application.
class PositionUtilisateur {
  const PositionUtilisateur({
    required this.latitude,
    required this.longitude,
    required this.precisionMetres,
  });

  final double latitude;
  final double longitude;
  final double precisionMetres;
}

/// Service responsable de l'accès à la position de l'utilisateur.
class ServiceGeolocalisation {
  /// Obtient la position actuelle après vérification
  /// des services et des permissions.
  Future<PositionUtilisateur> obtenirPositionActuelle() async {
    final bool serviceActif =
        await Geolocator.isLocationServiceEnabled();

    if (!serviceActif) {
      throw const GeolocalisationException(
        'La localisation est désactivée. '
        'Activez le GPS puis réessayez.',
      );
    }

    LocationPermission permission =
        await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();

      if (permission == LocationPermission.denied) {
        throw const GeolocalisationException(
          'L’autorisation de localisation a été refusée.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const GeolocalisationException(
        'L’autorisation de localisation est bloquée. '
        'Autorisez-la dans les paramètres du téléphone.',
      );
    }

    final Position position =
        await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
      ),
    );

    return PositionUtilisateur(
      latitude: position.latitude,
      longitude: position.longitude,
      precisionMetres: position.accuracy,
    );
  }

  /// Calcule la distance entre deux coordonnées en kilomètres.
  double calculerDistanceKm({
    required double latitudeDepart,
    required double longitudeDepart,
    required double latitudeArrivee,
    required double longitudeArrivee,
  }) {
    final double distanceMetres = Geolocator.distanceBetween(
      latitudeDepart,
      longitudeDepart,
      latitudeArrivee,
      longitudeArrivee,
    );

    return distanceMetres / 1000;
  }
}

/// Erreur lisible liée à la géolocalisation.
class GeolocalisationException implements Exception {
  const GeolocalisationException(this.message);

  final String message;

  @override
  String toString() => message;
}
