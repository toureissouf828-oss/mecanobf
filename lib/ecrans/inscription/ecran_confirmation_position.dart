import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../configuration/theme_mecanobf.dart';
import '../../donnees/modeles/mecanicien.dart';
import '../../donnees/services/service_geolocalisation.dart';
import '../../donnees/services/service_mecaniciens.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';

/// Écran de confirmation de la position au garage (étape 10,
/// étape 3 du parcours d'inscription du mécanicien).
///
/// Le mécanicien a déjà donné ses informations et passé la
/// vérification IA. Il doit maintenant se rendre à son lieu de
/// travail, avec le GPS et internet activés, et appuyer sur un
/// bouton : sa position est captée et enregistrée sur place.
/// Il pouvait faire les étapes 1 et 2 à la maison ; celle-ci
/// se fait forcément au garage.
///
/// L'écran retourne le mécanicien mis à jour quand la position
/// est confirmée, sinon rien. La position confirmée rend le
/// garage visible sur la carte, si le compte est vérifié (ou
/// dès que l'administrateur l'aura validé, pour les comptes
/// marqués 'a_verifier').
class EcranConfirmationPosition extends StatefulWidget {
  const EcranConfirmationPosition({
    required this.mecanicien,
    required this.serviceMecaniciens,
    super.key,
  });

  final Mecanicien mecanicien;
  final ServiceMecaniciens serviceMecaniciens;

  @override
  State<EcranConfirmationPosition> createState() =>
      _EcranConfirmationPositionState();
}

class _EcranConfirmationPositionState
    extends State<EcranConfirmationPosition> {
  PositionUtilisateur? _positionCapturee;
  bool _captureEnCours = false;
  bool _enregistrement = false;
  bool _confirme = false;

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

  Future<void> _capturerPosition() async {
    setState(() {
      _captureEnCours = true;
    });

    try {
      final PositionUtilisateur position =
          await ServiceGeolocalisation()
              .obtenirPositionActuelle();

      if (!mounted) {
        return;
      }

      setState(() {
        _positionCapturee = position;
      });
    } on GeolocalisationException catch (erreur) {
      _afficherMessage(
        _messageGeolocalisation(erreur),
      );
    } catch (erreur) {
      _afficherMessage(
        _tp(
          'erreur_position_gps',
          <String, String>{'erreur': '$erreur'},
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _captureEnCours = false;
        });
      }
    }
  }

  /// Traduit un message d'erreur de géolocalisation dans la
  /// langue de l'utilisateur.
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

  /// Enregistre la position capturée et marque la position
  /// comme confirmée sur place.
  Future<void> _confirmerPosition() async {
    final PositionUtilisateur? position = _positionCapturee;

    if (position == null) {
      return;
    }

    setState(() {
      _enregistrement = true;
    });

    try {
      final Mecanicien resultat =
          await widget.serviceMecaniciens.confirmerPosition(
        latitude: position.latitude,
        longitude: position.longitude,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _confirme = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t('position_mise_a_jour')),
          backgroundColor: CouleursMecanobf.vertForet,
        ),
      );

      // On garde le résultat pour le rendre à l'écran
      // précédent quand le mécanicien appuie sur Terminer.
      _mecanicienConfirme = resultat;
    } on PostgrestException catch (erreur) {
      _afficherMessage(erreur.message);
    } catch (erreur) {
      // Sans internet, l'enregistrement échoue : le message
      // rappelle d'activer la connexion avant de réessayer.
      _afficherMessage(
        '${_t('erreur_connexion_requise')} (${_tp(
          'erreur_enregistrer_position',
          <String, String>{'erreur': '$erreur'},
        )})',
      );
    } finally {
      if (mounted) {
        setState(() {
          _enregistrement = false;
        });
      }
    }
  }

  Mecanicien? _mecanicienConfirme;

  void _afficherMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// Petite carte en lecture seule : le marqueur est fixe, on
  /// ne peut ni déplacer la carte ni déplacer le marqueur.
  Widget _construireMiniCartePosition(
    PositionUtilisateur position,
  ) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 220,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: LatLng(
              position.latitude,
              position.longitude,
            ),
            initialZoom: 16,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
          ),
          children: <Widget>[
            TileLayer(
              urlTemplate:
                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'bf.mecanobf.app',
            ),
            MarkerLayer(
              markers: <Marker>[
                Marker(
                  point: LatLng(
                    position.latitude,
                    position.longitude,
                  ),
                  width: 50,
                  height: 50,
                  child: const Icon(
                    Icons.location_on,
                    size: 44,
                    color: CouleursMecanobf.vertForet,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _construireSucces() {
    final bool verifie =
        widget.mecanicien.statutVerification == 'verifie';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Icon(
              Icons.verified,
              size: 64,
              color: CouleursMecanobf.vertForet,
            ),
            const SizedBox(height: 16),
            Text(
              verifie
                  ? _t('confirmer_position_succes')
                  : _t('confirmer_position_succes_a_verifier'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(
                _mecanicienConfirme ?? widget.mecanicien,
              ),
              child: Text(_t('terminer')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_confirme) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_t('confirmer_position_titre')),
          automaticallyImplyLeading: false,
        ),
        body: SafeArea(child: _construireSucces()),
      );
    }

    final PositionUtilisateur? position = _positionCapturee;

    return Scaffold(
      appBar: AppBar(
        title: Text(_t('confirmer_position_titre')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            Container(
              decoration: BoxDecoration(
                color: CouleursMecanobf.vertForet,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.location_on,
                    color: CouleursMecanobf.vertLime,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _t('confirmer_position_titre'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: CouleursMecanobf.blancCasse,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _t('confirmer_position_message'),
                          style: TextStyle(
                            fontSize: 14,
                            color: CouleursMecanobf.blancCasse
                                .withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (position == null)
              FilledButton.icon(
                onPressed:
                    _captureEnCours ? null : _capturerPosition,
                icon: _captureEnCours
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: CouleursMecanobf.vertForet,
                        ),
                      )
                    : const Icon(Icons.my_location),
                label: Text(
                  _captureEnCours
                      ? _t('capture_position_en_cours')
                      : _t('confirmer_position_bouton'),
                ),
              )
            else ...<Widget>[
              _construireMiniCartePosition(position),
              const SizedBox(height: 8),
              Text(
                _t('position_enregistree'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: CouleursMecanobf.vertForet,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _tp(
                  'coordonnees',
                  <String, String>{
                    'latitude':
                        position.latitude.toStringAsFixed(6),
                    'longitude':
                        position.longitude.toStringAsFixed(6),
                  },
                ),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              Text(
                _tp(
                  'precision_gps',
                  <String, String>{
                    'metres': position.precisionMetres
                        .toStringAsFixed(0),
                  },
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed:
                    _captureEnCours ? null : _capturerPosition,
                icon: const Icon(Icons.refresh),
                label: Text(_t('reprendre_position')),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed:
                    _enregistrement ? null : _confirmerPosition,
                child: _enregistrement
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: CouleursMecanobf.vertForet,
                        ),
                      )
                    : Text(_t('confirmer_position')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
