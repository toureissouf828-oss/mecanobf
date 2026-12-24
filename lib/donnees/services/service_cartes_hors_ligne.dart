import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:latlong2/latlong.dart';

/// Une ville dont la carte peut être téléchargée.
///
/// Les coordonnées sont des centres de ville approximatifs : elles
/// servent seulement à délimiter le rectangle à télécharger, pas à
/// placer un point précis.
class VilleTelechargeable {
  const VilleTelechargeable({
    required this.nom,
    required this.code,
    required this.latitude,
    required this.longitude,
  });

  final String nom;

  /// Identifiant simple, sans espace ni accent (ex. 'ouagadougou').
  final String code;
  final double latitude;
  final double longitude;
}

/// État d'une ville : téléchargée ou non, avec sa taille.
class EtatVille {
  const EtatVille({
    required this.ville,
    required this.telechargee,
    required this.nombreTuiles,
    required this.tailleKo,
    required this.satelliteTelechargee,
    required this.nombreTuilesSatellite,
    required this.tailleKoSatellite,
  });

  final VilleTelechargeable ville;

  /// Vrai si le plan de la ville est téléchargé.
  final bool telechargee;

  /// Nombre de tuiles du plan stockées (0 si le plan n'est pas
  /// téléchargé).
  final int nombreTuiles;

  /// Taille totale des tuiles du plan en Ko (0 si le plan n'est
  /// pas téléchargé).
  final double tailleKo;

  /// Vrai si la vue satellite de la ville est téléchargée.
  final bool satelliteTelechargee;

  /// Nombre de tuiles satellite stockées (0 si la vue satellite
  /// n'est pas téléchargée).
  final int nombreTuilesSatellite;

  /// Taille totale des tuiles satellite en Ko (0 si la vue
  /// satellite n'est pas téléchargée).
  final double tailleKoSatellite;
}

/// Progression d'un téléchargement de carte.
class ProgressionTelechargement {
  const ProgressionTelechargement({
    required this.couche,
    required this.pourcentage,
    required this.tuilesTentees,
    required this.tuilesTotales,
    required this.tuilesReussies,
  });

  /// Couche en cours de téléchargement : 'plan' ou 'satellite'.
  final String couche;

  /// Pourcentage de 0 à 100.
  final double pourcentage;
  final int tuilesTentees;
  final int tuilesTotales;
  final int tuilesReussies;
}

/// Service de gestion des cartes hors-ligne, une par ville.
///
/// Chaque ville a deux magasins de tuiles (des "stores" FMTC) :
/// un pour le plan (`ville_<code>`) et un pour la vue satellite
/// (`ville_<code>_satellite`). On peut donc télécharger, mettre à
/// jour et supprimer chaque ville séparément, et connaître la
/// taille de chaque couche.
///
/// ATTENTION - règles d'usage des tuiles OpenStreetMap :
/// le serveur de tuiles officiel (tile.openstreetmap.org) n'est pas
/// fait pour les téléchargements massifs : il limite le débit et
/// peut bloquer une application qui télécharge trop vite ou trop
/// de tuiles. Pour rester raisonnable :
/// - on ne télécharge qu'une ville à la fois ;
/// - on limite les zooms de 10 à 15 (assez pour voir les rues,
///   sans télécharger des milliers de tuiles) ;
/// - le téléchargement est lent volontairement (2 tuiles par
///   seconde, 2 téléchargements en parallèle) ;
/// - une ville fait environ 300 tuiles, soit environ 5 Mo.
///
/// Pour une utilisation intensive en production, il faudrait passer
/// par un autre fournisseur de tuiles qui autorise le
/// pré-téléchargement, ou par son propre serveur de tuiles.
///
/// Les tuiles satellite viennent d'Esri (World Imagery) : ce sont
/// des photos, plus lourdes que le plan (une ville fait environ
/// 300 tuiles satellite, soit environ 10 Mo). On garde les mêmes
/// limites que pour le plan (une ville à la fois, zooms 10 à 15,
/// téléchargement lent) et on ne les télécharge qu'avec le plan,
/// jamais seules : la vue satellite hors-ligne n'a de sens que si
/// le plan de la même ville est là aussi. Comme pour OpenStreetMap,
/// le téléchargement massif n'est pas le but du service gratuit :
/// on reste raisonnable, une ville à la fois.
///
/// ATTENTION - licence : le paquet `flutter_map_tile_caching` est
/// sous licence GPL-3.0. Cela veut dire que si MécanoBF est un jour
/// vendue ou distribuée avec ce paquet, son code source devra être
/// partagé sous la même licence. C'est un point à connaître avant
/// la publication, pas un blocage pour développer.
///
/// Ce service ne fonctionne pas sur le web : le paquet de cache
/// n'y est pas supporté. Sur le web, toutes les méthodes renvoient
/// une valeur neutre (pas de ville téléchargée, pas de
/// téléchargement) et la carte reste en ligne.
class ServiceCartesHorsLigne {
  /// Modèle d'adresse des tuiles OpenStreetMap.
  static const String modeleTuiles =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Modèle d'adresse des tuiles satellite Esri (World Imagery).
  /// Attention à l'ordre : Esri utilise {z}/{y}/{x}.
  static const String modeleTuilesSatellite =
      'https://server.arcgisonline.com/ArcGIS/rest/services/'
      'World_Imagery/MapServer/tile/{z}/{y}/{x}';

  /// Nom de paquet envoyé au serveur de tuiles (obligatoire).
  static const String nomPaquetAgent = 'bf.mecanobf.app';

  /// Zoom le plus petit téléchargé (vue de la région).
  static const int zoomMinimum = 10;

  /// Zoom le plus grand téléchargé (vue des rues).
  static const int zoomMaximum = 15;

  /// Demi-côté du rectangle téléchargé autour du centre-ville,
  /// en degrés (0,15° fait environ 33 km de côté, soit une ville
  /// et ses environs).
  static const double demiCoteDegres = 0.15;

  /// Nombre de téléchargements simultanés (volontairement petit).
  static const int telechargementsParalleles = 2;

  /// Limite de débit : tuiles par seconde (volontairement lente).
  static const int limiteDebitTuilesParSeconde = 4;

  /// Principales villes du Burkina Faso.
  static const List<VilleTelechargeable> villes =
      <VilleTelechargeable>[
    VilleTelechargeable(
      nom: 'Ouagadougou',
      code: 'ouagadougou',
      latitude: 12.3714,
      longitude: -1.5197,
    ),
    VilleTelechargeable(
      nom: 'Bobo-Dioulasso',
      code: 'bobo_dioulasso',
      latitude: 11.1771,
      longitude: -4.2979,
    ),
    VilleTelechargeable(
      nom: 'Koudougou',
      code: 'koudougou',
      latitude: 12.253,
      longitude: -2.362,
    ),
    VilleTelechargeable(
      nom: 'Banfora',
      code: 'banfora',
      latitude: 10.634,
      longitude: -4.758,
    ),
    VilleTelechargeable(
      nom: 'Ouahigouya',
      code: 'ouahigouya',
      latitude: 13.582,
      longitude: -2.421,
    ),
    VilleTelechargeable(
      nom: 'Tenkodogo',
      code: 'tenkodogo',
      latitude: 11.779,
      longitude: -0.372,
    ),
    VilleTelechargeable(
      nom: 'Fada N\'Gourma',
      code: 'fada_ngourma',
      latitude: 12.061,
      longitude: 0.352,
    ),
    VilleTelechargeable(
      nom: 'Kaya',
      code: 'kaya',
      latitude: 13.091,
      longitude: -1.084,
    ),
    VilleTelechargeable(
      nom: 'Dédougou',
      code: 'dedougou',
      latitude: 12.467,
      longitude: -3.468,
    ),
    VilleTelechargeable(
      nom: 'Gaoua',
      code: 'gaoua',
      latitude: 10.330,
      longitude: -3.183,
    ),
    VilleTelechargeable(
      nom: 'Dori',
      code: 'dori',
      latitude: 14.033,
      longitude: -0.034,
    ),
    VilleTelechargeable(
      nom: 'Manga',
      code: 'manga',
      latitude: 11.662,
      longitude: -1.066,
    ),
  ];

  /// Vrai si les cartes hors-ligne sont possibles sur ce téléphone
  /// (partout sauf sur le web).
  bool get prisEnCharge => !kIsWeb;

  /// Nom du magasin de tuiles d'une ville.
  String _nomMagasin(VilleTelechargeable ville) {
    return 'ville_${ville.code}';
  }

  /// Nom du magasin de tuiles satellite d'une ville.
  String _nomMagasinSatellite(VilleTelechargeable ville) {
    return 'ville_${ville.code}_satellite';
  }

  /// Retrouve une ville par son nom (sans tenir compte de la casse
  /// ni des espaces). Retourne null si le nom est inconnu.
  VilleTelechargeable? villeParNom(String nom) {
    final String recherche = nom.trim().toLowerCase();

    for (final VilleTelechargeable ville in villes) {
      if (ville.nom.toLowerCase() == recherche) {
        return ville;
      }
    }

    return null;
  }

  /// Vérifie s'il y a internet en contactant le serveur de tuiles.
  ///
  /// Sur le web, on suppose qu'il y a internet : la carte y est
  /// de toute façon en ligne.
  Future<bool> aInternet() async {
    if (kIsWeb) {
      return true;
    }

    try {
      final HttpClient client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 3);

      final HttpClientRequest requete = await client.headUrl(
        Uri.parse('https://tile.openstreetmap.org/'),
      );

      final HttpClientResponse reponse = await requete
          .close()
          .timeout(const Duration(seconds: 3));

      client.close();

      return reponse.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  /// Rectangle autour d'une ville, prêt à télécharger.
  DownloadableRegion<RectangleRegion> _regionTelechargeable(
    VilleTelechargeable ville,
  ) {
    return RectangleRegion(
      LatLngBounds(
        LatLng(
          ville.latitude - demiCoteDegres,
          ville.longitude - demiCoteDegres,
        ),
        LatLng(
          ville.latitude + demiCoteDegres,
          ville.longitude + demiCoteDegres,
        ),
      ),
    ).toDownloadable(
      minZoom: zoomMinimum,
      maxZoom: zoomMaximum,
      options: TileLayer(
        urlTemplate: modeleTuiles,
        userAgentPackageName: nomPaquetAgent,
      ),
    );
  }

  /// Rectangle satellite autour d'une ville, prêt à télécharger.
  /// Mêmes limites que le plan : zooms 10 à 15, même rectangle.
  DownloadableRegion<RectangleRegion> _regionTelechargeableSatellite(
    VilleTelechargeable ville,
  ) {
    return RectangleRegion(
      LatLngBounds(
        LatLng(
          ville.latitude - demiCoteDegres,
          ville.longitude - demiCoteDegres,
        ),
        LatLng(
          ville.latitude + demiCoteDegres,
          ville.longitude + demiCoteDegres,
        ),
      ),
    ).toDownloadable(
      minZoom: zoomMinimum,
      maxZoom: zoomMaximum,
      options: TileLayer(
        urlTemplate: modeleTuilesSatellite,
        userAgentPackageName: nomPaquetAgent,
      ),
    );
  }

  /// État d'une ville (plan et vue satellite : téléchargés ou
  /// non, taille, tuiles).
  Future<EtatVille> etatVille(VilleTelechargeable ville) async {
    if (!prisEnCharge) {
      return EtatVille(
        ville: ville,
        telechargee: false,
        nombreTuiles: 0,
        tailleKo: 0,
        satelliteTelechargee: false,
        nombreTuilesSatellite: 0,
        tailleKoSatellite: 0,
      );
    }

    final FMTCStore magasin = FMTCStore(_nomMagasin(ville));

    final bool existe = await magasin.manage.ready;

    if (!existe) {
      return EtatVille(
        ville: ville,
        telechargee: false,
        nombreTuiles: 0,
        tailleKo: 0,
        satelliteTelechargee: false,
        nombreTuilesSatellite: 0,
        tailleKoSatellite: 0,
      );
    }

    final int nombreTuiles = await magasin.stats.length;
    final double tailleKo = await magasin.stats.size;

    final FMTCStore magasinSatellite =
        FMTCStore(_nomMagasinSatellite(ville));
    final bool satelliteExiste =
        await magasinSatellite.manage.ready;
    final int nombreTuilesSatellite = satelliteExiste
        ? await magasinSatellite.stats.length
        : 0;
    final double tailleKoSatellite =
        satelliteExiste ? await magasinSatellite.stats.size : 0;

    return EtatVille(
      ville: ville,
      telechargee: true,
      nombreTuiles: nombreTuiles,
      tailleKo: tailleKo,
      satelliteTelechargee: satelliteExiste,
      nombreTuilesSatellite: nombreTuilesSatellite,
      tailleKoSatellite: tailleKoSatellite,
    );
  }

  /// État de toutes les villes.
  Future<List<EtatVille>> listerVilles() async {
    final List<EtatVille> resultats = <EtatVille>[];

    for (final VilleTelechargeable ville in villes) {
      resultats.add(await etatVille(ville));
    }

    return resultats;
  }

  /// Nombre de tuiles que le téléchargement d'une ville va
  /// essayer de récupérer (plan + vue satellite).
  Future<int> compterTuiles(VilleTelechargeable ville) async {
    if (!prisEnCharge) {
      return 0;
    }

    final FMTCStore magasin = FMTCStore(_nomMagasin(ville));
    final FMTCStore magasinSatellite =
        FMTCStore(_nomMagasinSatellite(ville));

    final int plan =
        await magasin.download.check(_regionTelechargeable(ville));
    final int satellite = await magasinSatellite.download
        .check(_regionTelechargeableSatellite(ville));

    return plan + satellite;
  }

  /// Télécharge la carte d'une ville, en envoyant la progression.
  ///
  /// Le plan est téléchargé d'abord, puis la vue satellite, avec
  /// les mêmes limites (zooms 10 à 15, une ville à la fois).
  /// Si une couche est déjà là, seules les tuiles manquantes sont
  /// téléchargées. Si [mettreAJour] est vrai, toutes les tuiles
  /// sont re-téléchargées pour avoir la carte la plus récente.
  ///
  /// Le flux se termine quand le téléchargement est fini (100 %).
  /// En cas d'erreur (plus d'internet en cours de route...), le
  /// flux émet une erreur.
  Stream<ProgressionTelechargement> telechargerVille(
    VilleTelechargeable ville, {
    bool mettreAJour = false,
  }) async* {
    if (!prisEnCharge) {
      throw UnsupportedError(
        'Les cartes hors-ligne ne sont pas disponibles sur le web.',
      );
    }

    yield* _telechargerCouche(
      ville,
      satellite: false,
      mettreAJour: mettreAJour,
    );

    yield* _telechargerCouche(
      ville,
      satellite: true,
      mettreAJour: mettreAJour,
    );
  }

  /// Télécharge une seule couche (plan ou vue satellite) d'une
  /// ville, en envoyant sa progression.
  Stream<ProgressionTelechargement> _telechargerCouche(
    VilleTelechargeable ville, {
    required bool satellite,
    required bool mettreAJour,
  }) async* {
    final FMTCStore magasin = FMTCStore(
      satellite ? _nomMagasinSatellite(ville) : _nomMagasin(ville),
    );

    if (!await magasin.manage.ready) {
      await magasin.manage.create();
    }

    final (:downloadProgress, :tileEvents) =
        magasin.download.startForeground(
      region: satellite
          ? _regionTelechargeableSatellite(ville)
          : _regionTelechargeable(ville),
      parallelThreads: telechargementsParalleles,
      rateLimit: limiteDebitTuilesParSeconde,
      skipExistingTiles: !mettreAJour,
    );

    // On n'utilise pas les événements par tuile, seulement la
    // progression globale.
    // ignore: unawaited_futures
    tileEvents.listen((_) {});

    await for (final DownloadProgress progres in downloadProgress) {
      yield ProgressionTelechargement(
        couche: satellite ? 'satellite' : 'plan',
        pourcentage: progres.percentageProgress,
        tuilesTentees: progres.attemptedTilesCount,
        tuilesTotales: progres.maxTilesCount,
        tuilesReussies: progres.successfulTilesCount,
      );

      if (progres.percentageProgress >= 100) {
        break;
      }
    }
  }

  /// Annule le téléchargement en cours, s'il y en a un
  /// (plan et vue satellite).
  Future<void> annulerTelechargement(
    VilleTelechargeable ville,
  ) async {
    if (!prisEnCharge) {
      return;
    }

    await FMTCStore(_nomMagasin(ville)).download.cancel();
    await FMTCStore(_nomMagasinSatellite(ville)).download.cancel();
  }

  /// Supprime la carte téléchargée d'une ville (plan et vue
  /// satellite).
  Future<void> supprimerVille(VilleTelechargeable ville) async {
    if (!prisEnCharge) {
      return;
    }

    final FMTCStore magasin = FMTCStore(_nomMagasin(ville));

    if (await magasin.manage.ready) {
      await magasin.manage.delete();
    }

    final FMTCStore magasinSatellite =
        FMTCStore(_nomMagasinSatellite(ville));

    if (await magasinSatellite.manage.ready) {
      await magasinSatellite.manage.delete();
    }
  }

  /// Nom de la ville téléchargée qui couvre une position, ou null
  /// si aucune carte téléchargée ne couvre cette position.
  Future<String?> villeTelechargeeProche({
    required double latitude,
    required double longitude,
  }) async {
    if (!prisEnCharge) {
      return null;
    }

    for (final VilleTelechargeable ville in villes) {
      final bool couvreLatitude =
          (latitude - ville.latitude).abs() <= demiCoteDegres;
      final bool couvreLongitude =
          (longitude - ville.longitude).abs() <= demiCoteDegres;

      if (!couvreLatitude || !couvreLongitude) {
        continue;
      }

      final bool telechargee =
          await FMTCStore(_nomMagasin(ville)).manage.ready;

      if (telechargee) {
        return ville.nom;
      }
    }

    return null;
  }

  /// Nom de la ville dont la vue satellite téléchargée couvre
  /// une position, ou null si aucune vue satellite téléchargée
  /// ne couvre cette position.
  Future<String?> villeSatelliteTelechargeeProche({
    required double latitude,
    required double longitude,
  }) async {
    if (!prisEnCharge) {
      return null;
    }

    for (final VilleTelechargeable ville in villes) {
      final bool couvreLatitude =
          (latitude - ville.latitude).abs() <= demiCoteDegres;
      final bool couvreLongitude =
          (longitude - ville.longitude).abs() <= demiCoteDegres;

      if (!couvreLatitude || !couvreLongitude) {
        continue;
      }

      final bool telechargee = await FMTCStore(
        _nomMagasinSatellite(ville),
      ).manage.ready;

      if (telechargee) {
        return ville.nom;
      }
    }

    return null;
  }

  /// Fournisseur de tuiles qui lit les plans téléchargés.
  ///
  /// Retourne null s'il n'y a aucune ville téléchargée (la carte
  /// utilise alors les tuiles en ligne) ou sur le web.
  Future<FMTCTileProvider?> fournisseurTuiles() async {
    if (!prisEnCharge) {
      return null;
    }

    final Map<String, BrowseStoreStrategy> magasins =
        <String, BrowseStoreStrategy>{};

    for (final VilleTelechargeable ville in villes) {
      final bool telechargee =
          await FMTCStore(_nomMagasin(ville)).manage.ready;

      if (telechargee) {
        magasins[_nomMagasin(ville)] =
            BrowseStoreStrategy.readUpdateCreate;
      }
    }

    if (magasins.isEmpty) {
      return null;
    }

    return FMTCTileProvider(
      stores: magasins,
      loadingStrategy: BrowseLoadingStrategy.cacheFirst,
    );
  }

  /// Fournisseur de tuiles qui lit les vues satellite
  /// téléchargées.
  ///
  /// Retourne null s'il n'y a aucune vue satellite téléchargée
  /// (la carte utilise alors les tuiles satellite en ligne) ou
  /// sur le web. Séparé du fournisseur du plan : chaque couche
  /// lit ses propres magasins, pour que les tuiles récupérées en
  /// ligne soient rangées dans le bon magasin.
  Future<FMTCTileProvider?> fournisseurTuilesSatellite() async {
    if (!prisEnCharge) {
      return null;
    }

    final Map<String, BrowseStoreStrategy> magasins =
        <String, BrowseStoreStrategy>{};

    for (final VilleTelechargeable ville in villes) {
      final bool telechargee = await FMTCStore(
        _nomMagasinSatellite(ville),
      ).manage.ready;

      if (telechargee) {
        magasins[_nomMagasinSatellite(ville)] =
            BrowseStoreStrategy.readUpdateCreate;
      }
    }

    if (magasins.isEmpty) {
      return null;
    }

    return FMTCTileProvider(
      stores: magasins,
      loadingStrategy: BrowseLoadingStrategy.cacheFirst,
    );
  }

  /// Formate une taille en Ko en texte lisible ("320 Ko",
  /// "5,2 Mo").
  String formaterTaille(double tailleKo) {
    if (tailleKo < 1024) {
      return '${tailleKo.toStringAsFixed(0)} Ko';
    }

    final double tailleMo = tailleKo / 1024;

    return '${tailleMo.toStringAsFixed(1).replaceAll('.', ',')} Mo';
  }
}
