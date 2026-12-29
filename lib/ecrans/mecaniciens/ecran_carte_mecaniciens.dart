import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:latlong2/latlong.dart';

import '../../configuration/constantes.dart';
import '../../configuration/theme_mecanobf.dart';
import '../../donnees/modeles/mecanicien.dart';
import '../../donnees/modeles/profil.dart';
import '../../donnees/services/service_cache_mecaniciens.dart';
import '../../donnees/services/service_cartes_hors_ligne.dart';
import '../../donnees/services/service_geolocalisation.dart';
import '../../donnees/services/service_mecaniciens.dart';
import '../../donnees/services/service_preferences.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';
import '../cartes/ecran_cartes_hors_ligne.dart';
import 'ecran_carte_plein_ecran.dart';
import 'ecran_fiche_mecanicien.dart';

class EcranCarteMecaniciens extends StatefulWidget {
  const EcranCarteMecaniciens({
    this.profil,
    super.key,
  });

  /// Profil de l'utilisateur connecté (sert notamment de ville de
  /// repli si le GPS est refusé ou indisponible).
  final Profil? profil;

  @override
  State<EcranCarteMecaniciens> createState() =>
      _EcranCarteMecaniciensState();
}

class _EcranCarteMecaniciensState
    extends State<EcranCarteMecaniciens> {
  final MapController _mapController = MapController();

  final ServiceGeolocalisation _serviceGeolocalisation =
      ServiceGeolocalisation();

  final ServiceMecaniciens _serviceMecaniciens =
      ServiceMecaniciens();

  final ServiceCacheMecaniciens _serviceCacheMecaniciens =
      ServiceCacheMecaniciens();

  final ServiceCartesHorsLigne _serviceCartesHorsLigne =
      ServiceCartesHorsLigne();

  final TextEditingController _rechercheController =
      TextEditingController();

  /// Fournisseur de tuiles qui lit les cartes téléchargées.
  ///
  /// Null s'il n'y a aucune ville téléchargée (la carte utilise
  /// alors les tuiles en ligne) ou sur le web. Il est construit une
  /// seule fois, pas à chaque affichage, comme le recommande le
  /// paquet de cache.
  FMTCTileProvider? _fournisseurTuiles;

  /// Fournisseur de tuiles qui lit les vues satellite
  /// téléchargées (null s'il n'y en a aucune).
  FMTCTileProvider? _fournisseurTuilesSatellite;

  PositionUtilisateur? _positionUtilisateur;
  List<Mecanicien> _mecaniciens = <Mecanicien>[];

  String? _specialiteSelectionnee;
  bool _filtreOuvertMaintenant = false;
  bool _chargement = true;
  bool _chargementRecherche = false;
  String? _erreur;

  /// Vrai quand il n'y a pas internet et qu'aucune carte
  /// téléchargée ne couvre la position actuelle : on propose
  /// alors de télécharger la carte de la ville.
  bool _sansInternetEtSansCarte = false;

  /// Vrai quand la liste affichée vient des mécaniciens gardés
  /// dans le téléphone (pas internet au moment du chargement).
  bool _donneesHorsLigne = false;

  /// Date de la dernière mise à jour des mécaniciens gardés.
  DateTime? _dateCache;

  bool _horsLigne = false;
  Map<String, dynamic>? _atelier;

  /// Vrai quand la vue satellite de la zone est téléchargée :
  /// elle peut alors s'afficher même hors-ligne.
  bool _satelliteHorsLigneDisponible = false;

  /// Vrai quand on est hors-ligne, que la vue satellite est
  /// choisie, que le plan de la ville est téléchargé mais pas la
  /// vue satellite : le plan s'affiche alors, avec un bandeau qui
  /// propose de télécharger la vue satellite.
  bool _satelliteManquant = false;

  /// La vue satellite s'affiche quand elle est choisie et qu'on
  /// est en ligne, ou quand ses tuiles sont téléchargées pour la
  /// zone (hors-ligne). Sinon, on passe au plan.
  bool get _vueSatellite =>
      ServicePreferences.satellite &&
      ((!_horsLigne && !_donneesHorsLigne) ||
          _satelliteHorsLigneDisponible);

  /// Raccourci pour traduire une chaîne dans la langue courante.
  String _t(String cle) {
    return Traductions.texte(
      ServiceLangue.instance.langue,
      cle,
    );
  }

  /// Comme [_t], avec des paramètres entre accolades.
  String _tp(String cle, Map<String, String> valeurs) {
    return Traductions.texteAvec(
      ServiceLangue.instance.langue,
      cle,
      valeurs,
    );
  }

  @override
  void initState() {
    super.initState();
    _chargerFournisseurTuiles();
    ServicePreferences.atelierEnAttente().then((a) {
      if (mounted) {
        setState(() => _atelier = a);
      }
    });
    _chargerPositionEtMecaniciens();
  }

  /// Minuteur de l'appui long sur la carte (≈ 1,5 s) qui ouvre
  /// la carte en plein écran.
  Timer? _minuteurAppuiLong;

  /// Position du doigt au début de l'appui long (pour annuler
  /// si le doigt glisse).
  Offset? _positionAppuiLong;

  /// Moment du dernier appui long déclenché : un appui sur un
  /// marqueur juste après ne doit pas ouvrir sa fiche.
  DateTime? _dernierAppuiLong;

  /// Durée de maintien du doigt pour ouvrir le plein écran :
  /// un appui long léger, comme celui des téléphones (ni le
  /// déclenchement très court, ni deux secondes).
  static const Duration _dureeAppuiLongPleinEcran =
      Duration(milliseconds: 1500);

  /// Distance maximale du glissement du doigt pendant l'appui
  /// long (au-delà, c'est un déplacement de la carte).
  static const double _toleranceAppuiLong = 12;

  @override
  void dispose() {
    _minuteurAppuiLong?.cancel();
    _fournisseurTuiles?.dispose();
    _fournisseurTuilesSatellite?.dispose();
    _rechercheController.dispose();
    super.dispose();
  }

  /// Construit les fournisseurs de tuiles à partir des villes
  /// téléchargées (null s'il n'y en a aucune) : un pour le plan,
  /// un pour la vue satellite.
  Future<void> _chargerFournisseurTuiles() async {
    final FMTCTileProvider? ancien = _fournisseurTuiles;
    final FMTCTileProvider? ancienSatellite =
        _fournisseurTuilesSatellite;

    final FMTCTileProvider? nouveau =
        await _serviceCartesHorsLigne.fournisseurTuiles();
    final FMTCTileProvider? nouveauSatellite =
        await _serviceCartesHorsLigne.fournisseurTuilesSatellite();

    if (!mounted) {
      return;
    }

    setState(() {
      _fournisseurTuiles = nouveau;
      _fournisseurTuilesSatellite = nouveauSatellite;
    });

    await ancien?.dispose();
    await ancienSatellite?.dispose();
  }

  /// Vérifie si la carte de la position actuelle est disponible
  /// hors-ligne. Si non et qu'il n'y a pas internet, on affiche
  /// un bandeau qui propose de télécharger la carte.
  Future<void> _verifierCarteHorsLigne() async {
    final PositionUtilisateur? position = _positionUtilisateur;

    if (position == null || kIsWeb) {
      return;
    }

    final bool enLigne =
        await _serviceCartesHorsLigne.aInternet();

    if (mounted) {
      setState(() => _horsLigne = !enLigne);
    }

    if (enLigne) {
      if (mounted) {
        setState(() {
          _sansInternetEtSansCarte = false;
          _satelliteHorsLigneDisponible = false;
          _satelliteManquant = false;
        });
      }

      return;
    }

    final String? villeCouverte =
        await _serviceCartesHorsLigne.villeTelechargeeProche(
      latitude: position.latitude,
      longitude: position.longitude,
    );

    final String? villeSatellite =
        await _serviceCartesHorsLigne.villeSatelliteTelechargeeProche(
      latitude: position.latitude,
      longitude: position.longitude,
    );

    if (mounted) {
      setState(() {
        _sansInternetEtSansCarte = villeCouverte == null;
        _satelliteHorsLigneDisponible = villeSatellite != null;
        _satelliteManquant = villeCouverte != null &&
            villeSatellite == null &&
            ServicePreferences.satellite;
      });
    }
  }

  /// Ouvre l'écran des cartes hors-ligne, puis recharge le
  /// fournisseur de tuiles et le bandeau au retour.
  Future<void> _ouvrirCartesHorsLigne() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const EcranCartesHorsLigne();
        },
      ),
    );

    await _chargerFournisseurTuiles();
    await _verifierCarteHorsLigne();
  }

  Future<void> _chargerPositionEtMecaniciens() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });

    try {
      final PositionUtilisateur position =
          await _serviceGeolocalisation
              .obtenirPositionActuelle();

      if (!mounted) {
        return;
      }

      setState(() {
        _positionUtilisateur = position;
      });

      await _chargerMecaniciens();
    } on GeolocalisationException catch (erreur) {
      if (!mounted) {
        return;
      }

      final VilleTelechargeable villeRepli = _trouverVilleRepli();

      setState(() {
        _erreur =
            '${_messageGeolocalisation(erreur)} '
            '${_tp('position_inconnue_ville', <String, String>{'ville': villeRepli.nom})}';
        _positionUtilisateur = PositionUtilisateur(
          latitude: villeRepli.latitude,
          longitude: villeRepli.longitude,
          precisionMetres: 0,
        );
      });

      await _chargerMecaniciens();
    } catch (erreur) {
      if (!mounted) {
        return;
      }

      final VilleTelechargeable villeRepli = _trouverVilleRepli();

      setState(() {
        _erreur =
            '${_tp('erreur_position', <String, String>{'erreur': '$erreur'})} '
            '${_tp('position_inconnue_ville', <String, String>{'ville': villeRepli.nom})}';
        _positionUtilisateur = PositionUtilisateur(
          latitude: villeRepli.latitude,
          longitude: villeRepli.longitude,
          precisionMetres: 0,
        );
      });

      await _chargerMecaniciens();
    } finally {
      await _verifierCarteHorsLigne();

      if (mounted) {
        setState(() {
          _chargement = false;
        });
      }
    }
  }

  /// Normalise un nom de ville (minuscules, sans accents ni tirets)
  /// pour comparer facilement le profil avec la liste des 12 villes.
  String _normaliserNomVille(String texte) {
    return texte
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[àâä]'), 'a')
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[îï]'), 'i')
        .replaceAll(RegExp(r'[ôö]'), 'o')
        .replaceAll(RegExp(r'[ùûü]'), 'u')
        .replaceAll(RegExp(r"[-'\s]+"), ' ');
  }

  /// Retourne la ville du profil si reconnue dans la liste des
  /// villes du Burkina Faso ; sinon Ouagadougou par défaut.
  VilleTelechargeable _trouverVilleRepli() {
    final String? villeProfil = widget.profil?.villePrincipale;
    if (villeProfil != null && villeProfil.trim().isNotEmpty) {
      final String cible = _normaliserNomVille(villeProfil);
      for (final VilleTelechargeable ville
          in ServiceCartesHorsLigne.villes) {
        final String nom = _normaliserNomVille(ville.nom);
        if (nom == cible ||
            nom.contains(cible) ||
            cible.contains(nom.split(' ').first)) {
          return ville;
        }
      }
    }

    return const VilleTelechargeable(
      nom: 'Ouagadougou',
      code: 'ouagadougou',
      latitude: ConstantesApplication.latitudeOuagadougou,
      longitude: ConstantesApplication.longitudeOuagadougou,
    );
  }

  /// Traduit un message d'erreur de géolocalisation.
  ///
  /// Le service de géolocalisation renvoie ses messages en français.
  /// Ils sont reconnus ici pour être affichés dans la langue de
  /// l'utilisateur. Tout autre message est affiché tel quel.
  String _messageGeolocalisation(GeolocalisationException erreur) {
    if (erreur.message.contains('désactivée')) {
      return _t('erreur_gps_desactive');
    }

    if (erreur.message.contains('bloquée')) {
      return _t('erreur_gps_bloquee');
    }

    if (erreur.message.contains('refusée')) {
      return _t('erreur_gps_refusee');
    }

    return erreur.message;
  }

  /// Formate une date au format jour/mois/année, sans dépendance
  /// supplémentaire (pas de paquet intl dans l'application).
  String _formaterDate(DateTime date) {
    final String jour = date.day.toString().padLeft(2, '0');
    final String mois = date.month.toString().padLeft(2, '0');

    return '$jour/$mois/${date.year}';
  }

  Future<void> _chargerMecaniciens() async {
    final PositionUtilisateur? position =
        _positionUtilisateur;

    if (position == null) {
      return;
    }

    setState(() {
      _chargementRecherche = true;
    });

    try {
      final List<Mecanicien> mecaniciens =
          await _serviceMecaniciens
              .obtenirMecaniciensProches(
        latitude: position.latitude,
        longitude: position.longitude,
        rayonKm: 50,
        filtres: FiltresMecaniciens(
          recherche: _rechercheController.text,
          specialite: _specialiteSelectionnee,
          ouvertMaintenant: _filtreOuvertMaintenant,
        ),
      );

      if (!mounted) {
        return;
      }

      // Le chargement a réussi : les données sont fraîches.
      // On les garde dans le téléphone, mais seulement si aucune
      // recherche ni aucun filtre n'est actif, pour ne pas garder
      // une liste incomplète.
      if (_rechercheController.text.trim().isEmpty &&
          _specialiteSelectionnee == null &&
          !_filtreOuvertMaintenant) {
        await _serviceCacheMecaniciens.sauvegarder(mecaniciens);
      }

      setState(() {
        _mecaniciens = mecaniciens;
        _erreur = null;
        _donneesHorsLigne = false;
        _dateCache = null;
      });
    } catch (erreur) {
      if (!mounted) {
        return;
      }

      // Pas internet ou erreur serveur : on affiche les
      // mécaniciens gardés dans le téléphone, s'il y en a.
      final DonneesMecaniciensEnCache? cache =
          await _serviceCacheMecaniciens.charger();

      if (cache != null && mounted) {
        final List<Mecanicien> mecaniciensGardes =
            _serviceMecaniciens.appliquerFiltres(
          cache.mecaniciens,
          FiltresMecaniciens(
            recherche: _rechercheController.text,
            specialite: _specialiteSelectionnee,
            ouvertMaintenant: _filtreOuvertMaintenant,
          ),
        );

        setState(() {
          _mecaniciens = mecaniciensGardes;
          _erreur = null;
          _donneesHorsLigne = true;
          _dateCache = cache.dateSauvegarde;
        });

        return;
      }

      setState(() {
        _erreur = _tp(
          'erreur_chargement_mecaniciens',
          <String, String>{'erreur': '$erreur'},
        );
        _mecaniciens = <Mecanicien>[];
        _donneesHorsLigne = false;
        _dateCache = null;
      });
    } finally {
      if (mounted) {
        setState(() {
          _chargementRecherche = false;
        });
      }
    }
  }

  void _centrerSurUtilisateur() {
    final PositionUtilisateur? position =
        _positionUtilisateur;

    if (position == null) {
      return;
    }

    _mapController.move(
      LatLng(
        position.latitude,
        position.longitude,
      ),
      14,
    );
  }

  /// Le doigt se pose sur la carte : on lance le minuteur de
  /// l'appui long (≈ 1,5 s) qui ouvrira le plein écran.
  void _demarrerMinuteurAppuiLong(PointerDownEvent evenement) {
    _minuteurAppuiLong?.cancel();
    _positionAppuiLong = evenement.position;
    _minuteurAppuiLong =
        Timer(_dureeAppuiLongPleinEcran, _ouvrirCartePleinEcran);
  }

  /// Le doigt glisse sur la carte : si le glissement dépasse la
  /// tolérance, ce n'est plus un appui long, on annule.
  void _surveillerAppuiLong(PointerMoveEvent evenement) {
    final Offset? depart = _positionAppuiLong;

    if (depart == null) {
      return;
    }

    if ((evenement.position - depart).distance >
        _toleranceAppuiLong) {
      _annulerMinuteurAppuiLong();
    }
  }

  /// Le doigt se lève ou le geste est annulé : on annule
  /// l'appui long.
  void _annulerMinuteurAppuiLong() {
    _minuteurAppuiLong?.cancel();
    _minuteurAppuiLong = null;
    _positionAppuiLong = null;
  }

  /// Ouvre la carte en plein écran, avec le même centre, le
  /// même zoom, les mêmes marqueurs et le même mode (satellite
  /// ou plan) que la carte actuelle.
  void _ouvrirCartePleinEcran() {
    _annulerMinuteurAppuiLong();
    _dernierAppuiLong = DateTime.now();

    final LatLng centre = _mapController.camera.center;
    final double zoom = _mapController.camera.zoom;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return EcranCartePleinEcran(
            centre: centre,
            zoom: zoom,
            satellite: _vueSatellite,
            fournisseurTuiles: _vueSatellite
                ? _fournisseurTuilesSatellite
                : _fournisseurTuiles,
            mecaniciens: _mecaniciens,
            positionUtilisateur: _positionUtilisateur,
            atelier: _atelier,
          );
        },
      ),
    );
  }

  void _ouvrirFiche(Mecanicien mecanicien) {
    // Un appui sur un marqueur juste après un appui long qui a
    // ouvert le plein écran ne doit pas ouvrir la fiche.
    final DateTime? dernierAppuiLong = _dernierAppuiLong;

    if (dernierAppuiLong != null &&
        DateTime.now().difference(dernierAppuiLong).inSeconds < 2) {
      return;
    }

    final PositionUtilisateur? position =
        _positionUtilisateur;

    if (position == null) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return EcranFicheMecanicien(
            mecanicien: mecanicien,
            latitudeUtilisateur: position.latitude,
            longitudeUtilisateur: position.longitude,
          );
        },
      ),
    );
  }

  Future<void> _jeSuisEnPanne() async {
    if (_mecaniciens.isEmpty) {
      await _chargerMecaniciens();
    }

    final Mecanicien? mecanicien =
        _serviceMecaniciens.trouverLePlusAdapte(
      _mecaniciens,
    );

    if (!mounted) {
      return;
    }

    if (mecanicien == null) {
      _afficherMessage(
        _t('aucun_mecanicien_panne'),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              20,
              20,
              20,
              28,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  _t('mecanicien_recommande'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                Text(
                  mecanicien.nomAffiche,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  mecanicien.telephone,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (mecanicien.distanceKm != null)
                  Text(
                    _tp(
                      'distance_km_de_vous',
                      <String, String>{
                        'distance': mecanicien.distanceKm!
                            .toStringAsFixed(1),
                      },
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _ouvrirFiche(mecanicien);
                  },
                  icon: const Icon(Icons.phone),
                  label: Text(_t('voir_fiche_appeler')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _afficherMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  List<Marker> _construireMarqueurs() {
    final List<Marker> marqueurs = <Marker>[];

    final PositionUtilisateur? position =
        _positionUtilisateur;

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

    for (final Mecanicien mecanicien in _mecaniciens) {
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

    final a = _atelier;
    if (a != null) {
      marqueurs.add(
        Marker(
          point: LatLng(a['latitude'] as double, a['longitude'] as double),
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

  Widget _construireBarreRecherche() {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: <Widget>[
            // Le champ n'a pas de bordure propre : la carte est
            // son contenant. Pas de boîte dans une boîte.
            TextField(
              controller: _rechercheController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: _t('recherche_indice'),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                prefixIcon: const Icon(
                  Icons.search,
                  color: CouleursMecanobf.vertForet,
                ),
                suffixIcon: IconButton(
                  tooltip: _t('effacer'),
                  onPressed: () {
                    _rechercheController.clear();
                    _chargerMecaniciens();
                  },
                  icon: const Icon(Icons.clear),
                ),
              ),
              onSubmitted: (_) {
                _chargerMecaniciens();
              },
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: <Widget>[
                  FilterChip(
                    label: Text(_t('tous')),
                    selected: _specialiteSelectionnee == null,
                    onSelected: (_) {
                      setState(() {
                        _specialiteSelectionnee = null;
                      });
                      _chargerMecaniciens();
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(_t('specialite_moto')),
                    selected: _specialiteSelectionnee == 'moto',
                    onSelected: (_) {
                      _selectionnerSpecialite('moto');
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(_t('specialite_voiture')),
                    selected:
                        _specialiteSelectionnee == 'voiture',
                    onSelected: (_) {
                      _selectionnerSpecialite('voiture');
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(_t('specialite_camion')),
                    selected:
                        _specialiteSelectionnee == 'camion',
                    onSelected: (_) {
                      _selectionnerSpecialite('camion');
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(_t('specialite_collage_chaud')),
                    selected:
                        _specialiteSelectionnee == 'collage_chaud',
                    onSelected: (_) {
                      _selectionnerSpecialite('collage_chaud');
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(_t('specialite_lavage')),
                    selected:
                        _specialiteSelectionnee == 'lavage',
                    onSelected: (_) {
                      _selectionnerSpecialite('lavage');
                    },
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(_t('ouvert_maintenant')),
                    selected: _filtreOuvertMaintenant,
                    onSelected: (bool selectionne) {
                      setState(() {
                        _filtreOuvertMaintenant =
                            selectionne;
                      });
                      _chargerMecaniciens();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _selectionnerSpecialite(String specialite) {
    setState(() {
      _specialiteSelectionnee =
          _specialiteSelectionnee == specialite
              ? null
              : specialite;
    });

    _chargerMecaniciens();
  }

  Widget _construireCarte() {
    final PositionUtilisateur position =
        _positionUtilisateur ??
            const PositionUtilisateur(
              latitude:
                  ConstantesApplication.latitudeOuagadougou,
              longitude:
                  ConstantesApplication.longitudeOuagadougou,
              precisionMetres: 0,
            );

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: LatLng(
          position.latitude,
          position.longitude,
        ),
        initialZoom: 13,
        minZoom: 5,
        maxZoom: 18,
      ),
      children: <Widget>[
        TileLayer(
          key: ValueKey<bool>(_vueSatellite),
          urlTemplate: _vueSatellite
              ? 'https://server.arcgisonline.com/ArcGIS/rest/services/'
                  'World_Imagery/MapServer/tile/{z}/{y}/{x}'
              : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'bf.mecanobf.app',
          // Le plan et la vue satellite sont tous les deux
          // téléchargés pour le hors-ligne : chaque vue lit ses
          // propres tuiles en cache, sinon internet.
          tileProvider: _vueSatellite
              ? _fournisseurTuilesSatellite
              : _fournisseurTuiles,
        ),
        MarkerLayer(
          markers: _construireMarqueurs(),
        ),
        RichAttributionWidget(
          attributions: <SourceAttribution>[
            TextSourceAttribution(
              _vueSatellite
                  ? 'Esri, Maxar, Earthstar Geographics'
                  : 'OpenStreetMap contributors',
            ),
          ],
        ),
      ],
    );
  }

  Widget _construireListe() {
    if (_chargementRecherche) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_mecaniciens.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            _t('aucun_mecanicien_recherche'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      itemCount: _mecaniciens.length,
      separatorBuilder: (_, __) {
        return const SizedBox(height: 8);
      },
      itemBuilder: (BuildContext context, int index) {
        final Mecanicien mecanicien =
            _mecaniciens[index];

        return _CarteMecanicien(
          mecanicien: mecanicien,
          onTap: () {
            _ouvrirFiche(mecanicien);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final double hauteurCarte =
        MediaQuery.of(context).size.height * 0.38;

    return Scaffold(
      appBar: AppBar(
        title: Text(_t('mecaniciens_proches')),
        actions: <Widget>[
          IconButton(
            tooltip: _t('cartes_hors_ligne'),
            onPressed: _ouvrirCartesHorsLigne,
            icon: const Icon(Icons.map_outlined),
          ),
          IconButton(
            tooltip: _t('actualiser'),
            onPressed: _chargement
                ? null
                : _chargerPositionEtMecaniciens,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _chargement
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : Column(
                children: <Widget>[
                  if (_erreur != null)
                    MaterialBanner(
                      elevation: 0,
                      content: Text(_erreur!),
                      leading: const Icon(
                        Icons.info_outline,
                        color: CouleursMecanobf.rougeBrique,
                      ),
                      actions: <Widget>[
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _erreur = null;
                            });
                          },
                          child: Text(_t('fermer')),
                        ),
                      ],
                    ),
                  if (_sansInternetEtSansCarte)
                    MaterialBanner(
                      elevation: 0,
                      content: Text(
                        _t('carte_ville_non_telechargee'),
                      ),
                      leading: const Icon(
                        Icons.wifi_off_outlined,
                        color: CouleursMecanobf.vertForet,
                      ),
                      actions: <Widget>[
                        TextButton(
                          onPressed: _ouvrirCartesHorsLigne,
                          child: Text(
                            _t('telecharger_carte_ville'),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _sansInternetEtSansCarte = false;
                            });
                          },
                          child: Text(_t('fermer')),
                        ),
                      ],
                    ),
                  if (_horsLigne && _satelliteManquant)
                    MaterialBanner(
                      elevation: 0,
                      content: Text(
                        _t('satellite_hors_ligne_non_telecharge'),
                      ),
                      leading: const Icon(
                        Icons.wifi_off_outlined,
                        color: CouleursMecanobf.vertForet,
                      ),
                      actions: <Widget>[
                        TextButton(
                          onPressed: _ouvrirCartesHorsLigne,
                          child: Text(
                            _t('telecharger_carte_ville'),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _satelliteManquant = false;
                            });
                          },
                          child: Text(_t('fermer')),
                        ),
                      ],
                    ),
                  if (_donneesHorsLigne && _dateCache != null)
                    MaterialBanner(
                      elevation: 0,
                      content: Text(
                        _tp(
                          'mecaniciens_hors_ligne_date',
                          <String, String>{
                            'date': _formaterDate(_dateCache!),
                          },
                        ),
                      ),
                      leading: const Icon(
                        Icons.wifi_off_outlined,
                        color: CouleursMecanobf.vertForet,
                      ),
                      actions: <Widget>[
                        TextButton(
                          onPressed: _chargerPositionEtMecaniciens,
                          child: Text(_t('actualiser')),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _donneesHorsLigne = false;
                            });
                          },
                          child: Text(_t('fermer')),
                        ),
                      ],
                    ),
                  if (_horsLigne)
                    const ListTile(
                      dense: true,
                      leading: Icon(Icons.wifi_off),
                      title: Text(
                        'Hors-ligne : les ateliers enregistrés restent '
                        'accessibles.',
                      ),
                    ),
                  if (_atelier != null)
                    ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.schedule,
                        color: CouleursMecanobf.ambre,
                      ),
                      title: Text(_atelier!['nom'] as String),
                      subtitle: const Text(
                        'En attente : visible sur ce téléphone seulement',
                      ),
                    ),
                  _construireBarreRecherche(),
                  SizedBox(
                    height: hauteurCarte,
                    child: Stack(
                      children: <Widget>[
                        Listener(
                          onPointerDown:
                              _demarrerMinuteurAppuiLong,
                          onPointerMove: _surveillerAppuiLong,
                          onPointerUp: (_) =>
                              _annulerMinuteurAppuiLong(),
                          onPointerCancel: (_) =>
                              _annulerMinuteurAppuiLong(),
                          child: _construireCarte(),
                        ),
                        Positioned(
                          right: 14,
                          top: 14,
                          child: FloatingActionButton.small(
                            heroTag: 'couche',
                            tooltip: 'Satellite / OSM',
                            onPressed: (_horsLigne || _donneesHorsLigne) &&
                                    !_satelliteHorsLigneDisponible
                                ? null
                                : () {
                                    setState(() {
                                      ServicePreferences.definirSatellite(
                                        !ServicePreferences.satellite,
                                      );
                                    });
                                  },
                            child: const Icon(Icons.layers),
                          ),
                        ),
                        Positioned(
                          right: 14,
                          bottom: 14,
                          child: FloatingActionButton.small(
                            heroTag: 'centrer_position',
                            onPressed: _centrerSurUtilisateur,
                            child: const Icon(
                              Icons.my_location,
                            ),
                          ),
                        ),
                        Positioned(
                          left: 14,
                          bottom: 14,
                          child: FloatingActionButton.extended(
                            heroTag: 'panne',
                            onPressed: _jeSuisEnPanne,
                            icon: const Icon(
                              Icons.warning_amber,
                            ),
                            label: Text(
                              _t('je_suis_en_panne'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _construireListe(),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CarteMecanicien extends StatelessWidget {
  const _CarteMecanicien({
    required this.mecanicien,
    required this.onTap,
  });

  final Mecanicien mecanicien;
  final VoidCallback onTap;

  String _t(String cle) {
    return Traductions.texte(
      ServiceLangue.instance.langue,
      cle,
    );
  }

  /// Comme [_t], avec des paramètres entre accolades.
  String _tp(String cle, Map<String, String> valeurs) {
    return Traductions.texteAvec(
      ServiceLangue.instance.langue,
      cle,
      valeurs,
    );
  }

  String _specialitesTexte() {
    return mecanicien.specialites.map(
      (String specialite) {
        return Traductions.texte(
          ServiceLangue.instance.langue,
          'specialite_$specialite',
        );
      },
    ).join(', ');
  }

  /// Petit point de statut : vert lime quand c'est ouvert ou
  /// disponible, rouge brique quand c'est fermé.
  Widget _pointStatut(bool actif) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: actif
            ? CouleursMecanobf.vertLime
            : CouleursMecanobf.rougeBrique,
        shape: BoxShape.circle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Disponibilité calculée (étape 11) : mode automatique
    // (dans les horaires) ou mode manuel (l'interrupteur
    // du mécanicien). En mode automatique, on affiche aussi
    // le prochain changement (« Ferme à 18:00 »).
    final bool disponible =
        mecanicien.estDisponibleMaintenant();
    final ProchainChangement? prochain =
        mecanicien.prochainChangement();
    final String? texteChangement = prochain == null
        ? null
        : prochain.devientDisponible
            ? _tp(
                'ouvre_a_heure',
                <String, String>{'heure': prochain.heure},
              )
            : _tp(
                'ferme_a_heure',
                <String, String>{'heure': prochain.heure},
              );

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: <Widget>[
              // Le disque vert lime est la signature de
              // l'application : il dit « disponible » d'un
              // coup d'œil, comme une lampe allumée.
              CircleAvatar(
                radius: 28,
                backgroundColor: disponible
                    ? CouleursMecanobf.vertLime
                    : CouleursMecanobf.bordureLegere,
                child: Icon(
                  Icons.build,
                  color: disponible
                      ? CouleursMecanobf.vertForet
                      : CouleursMecanobf.texteSecondaire,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      mecanicien.nomAffiche,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _specialitesTexte(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        _pointStatut(disponible),
                        const SizedBox(width: 6),
                        Text(
                          disponible
                              ? _t('disponible')
                              : _t('pas_disponible'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: disponible
                                ? Theme.of(context).colorScheme.primary
                                : CouleursMecanobf.rougeBrique,
                          ),
                        ),
                        if (texteChangement != null) ...<Widget>[
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              '• $texteChangement',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  if (mecanicien.distanceKm != null)
                    Text(
                      '${mecanicien.distanceKm!.toStringAsFixed(1)} km',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  const Icon(
                    Icons.chevron_right,
                    color: CouleursMecanobf.texteSecondaire,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
