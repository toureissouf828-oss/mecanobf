import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:latlong2/latlong.dart';

import '../../configuration/theme_mecanobf.dart';
import '../../donnees/modeles/mecanicien.dart';
import '../../donnees/services/service_geolocalisation.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';
import 'ecran_fiche_mecanicien.dart';

/// Carte en plein écran, ouverte par un appui long (≈ 1,5 s)
/// sur la carte.
///
/// Même centre, même zoom, mêmes marqueurs et même mode
/// (satellite ou plan) que la carte d'où elle vient. Le bouton
/// de fermeture (ou le retour du téléphone) revient à l'écran
/// normal.
///
/// Le fournisseur de tuiles est celui de l'écran carte : il ne
/// doit pas être fermé ici, il appartient à l'écran carte.
class EcranCartePleinEcran extends StatefulWidget {
  const EcranCartePleinEcran({
    required this.centre,
    required this.zoom,
    required this.satellite,
    required this.fournisseurTuiles,
    required this.mecaniciens,
    required this.positionUtilisateur,
    required this.atelier,
    super.key,
  });

  final LatLng centre;
  final double zoom;

  /// Vrai pour la vue satellite, faux pour le plan.
  final bool satellite;

  /// Fournisseur de tuiles de la vue affichée (null si aucune
  /// carte n'est téléchargée : les tuiles viennent d'internet).
  final FMTCTileProvider? fournisseurTuiles;

  final List<Mecanicien> mecaniciens;
  final PositionUtilisateur? positionUtilisateur;

  /// Atelier saisi sans réseau (nom, latitude, longitude).
  final Map<String, dynamic>? atelier;

  @override
  State<EcranCartePleinEcran> createState() =>
      _EcranCartePleinEcranState();
}

class _EcranCartePleinEcranState
    extends State<EcranCartePleinEcran> {
  final MapController _mapController = MapController();

  /// Raccourci pour traduire une chaîne dans la langue courante.
  String _t(String cle) {
    return Traductions.texte(
      ServiceLangue.instance.langue,
      cle,
    );
  }

  void _ouvrirFiche(Mecanicien mecanicien) {
    final PositionUtilisateur? position =
        widget.positionUtilisateur;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return EcranFicheMecanicien(
            mecanicien: mecanicien,
            latitudeUtilisateur:
                position?.latitude ?? widget.centre.latitude,
            longitudeUtilisateur:
                position?.longitude ?? widget.centre.longitude,
          );
        },
      ),
    );
  }

  List<Marker> _construireMarqueurs() {
    final List<Marker> marqueurs = <Marker>[];

    final PositionUtilisateur? position =
        widget.positionUtilisateur;

    if (position != null) {
      marqueurs.add(
        Marker(
          point: LatLng(
            position.latitude,
            position.longitude,
          ),
          width: 48,
          height: 48,
          child: const Icon(
            Icons.my_location,
            color: CouleursMecanobf.vertForet,
            size: 34,
          ),
        ),
      );
    }

    for (final Mecanicien mecanicien in widget.mecaniciens) {
      marqueurs.add(
        Marker(
          point: LatLng(
            mecanicien.latitude,
            mecanicien.longitude,
          ),
          width: 50,
          height: 50,
          child: GestureDetector(
            onTap: () {
              _ouvrirFiche(mecanicien);
            },
            child: Tooltip(
              message: mecanicien.nomAffiche,
              child: Icon(
                Icons.location_on,
                size: 44,
                color: mecanicien.estDisponibleMaintenant()
                    ? CouleursMecanobf.vertForet
                    : CouleursMecanobf.texteSecondaire,
              ),
            ),
          ),
        ),
      );
    }

    final Map<String, dynamic>? atelier = widget.atelier;

    if (atelier != null) {
      marqueurs.add(
        Marker(
          point: LatLng(
            atelier['latitude'] as double,
            atelier['longitude'] as double,
          ),
          width: 50,
          height: 50,
          child: const Icon(
            Icons.location_on,
            size: 44,
            color: CouleursMecanobf.ambre,
          ),
        ),
      );
    }

    return marqueurs;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('carte_plein_ecran')),
        actions: <Widget>[
          IconButton(
            tooltip: _t('fermer'),
            onPressed: () {
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: widget.centre,
          initialZoom: widget.zoom,
          minZoom: 5,
          maxZoom: 18,
        ),
        children: <Widget>[
          TileLayer(
            urlTemplate: widget.satellite
                ? 'https://server.arcgisonline.com/ArcGIS/rest/services/'
                    'World_Imagery/MapServer/tile/{z}/{y}/{x}'
                : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'bf.mecanobf.app',
            tileProvider: widget.fournisseurTuiles,
          ),
          MarkerLayer(
            markers: _construireMarqueurs(),
          ),
          RichAttributionWidget(
            attributions: <SourceAttribution>[
              TextSourceAttribution(
                widget.satellite
                    ? 'Esri, Maxar, Earthstar Geographics'
                    : 'OpenStreetMap contributors',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
