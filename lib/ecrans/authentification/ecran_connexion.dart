import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../configuration/theme_mecanobf.dart';
import '../../donnees/modeles/profil.dart';
import '../../donnees/services/service_authentification.dart';
import '../../localisation/service_langue.dart';
import '../../localisation/traductions.dart';
import '../parametres/ecran_choix_langue.dart';
import 'ecran_inscription.dart';

class EcranConnexion extends StatefulWidget {
  const EcranConnexion({
    required this.serviceAuthentification,
    super.key,
  });

  final ServiceAuthentification serviceAuthentification;

  @override
  State<EcranConnexion> createState() => _EcranConnexionState();
}

class _EcranConnexionState extends State<EcranConnexion> {
  final GlobalKey<FormState> _cleFormulaire = GlobalKey<FormState>();

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _motDePasseController = TextEditingController();

  bool _chargement = false;
  bool _motDePasseVisible = false;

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
  void dispose() {
    _emailController.dispose();
    _motDePasseController.dispose();
    super.dispose();
  }

  Future<void> _seConnecter() async {
    if (!_cleFormulaire.currentState!.validate()) {
      return;
    }

    setState(() {
      _chargement = true;
    });

    try {
      await widget.serviceAuthentification.connecter(
        email: _emailController.text,
        motDePasse: _motDePasseController.text,
      );
    } on AuthException catch (erreur) {
      // Le message vient de Supabase : il est affiché tel quel.
      _afficherErreur(erreur.message);
    } catch (erreur) {
      _afficherErreur(
        _tp(
          'erreur_inattendue',
          <String, String>{'erreur': '$erreur'},
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _chargement = false;
        });
      }
    }
  }

  void _afficherErreur(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: CouleursMecanobf.rougeBrique,
      ),
    );
  }

  Future<void> _ouvrirInscription() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return EcranInscription(
            serviceAuthentification: widget.serviceAuthentification,
          );
        },
      ),
    );
  }

  Future<void> _ouvrirChoixLangue() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const EcranChoixLangue();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('connexion')),
        actions: <Widget>[
          IconButton(
            tooltip: _t('langue'),
            onPressed: _ouvrirChoixLangue,
            icon: const Icon(Icons.language),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Bandeau vert forêt : le nom du produit et ce qu'il
              // fait, alignés à gauche. Pas d'icône décorative, pas
              // de pile centrée : le titre porte l'écran.
              Container(
                color: CouleursMecanobf.vertForet,
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'MécanoBF',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: CouleursMecanobf.blancCasse,
                        letterSpacing: -0.5,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _t('connexion_slogan'),
                      style: TextStyle(
                        fontSize: 16,
                        color: CouleursMecanobf.blancCasse
                            .withValues(alpha: 0.85),
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 480,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    child: Form(
                      key: _cleFormulaire,
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.stretch,
                        children: <Widget>[
                          TextFormField(
                            controller: _emailController,
                            keyboardType:
                                TextInputType.emailAddress,
                            autofillHints: const <String>[
                              AutofillHints.email,
                            ],
                            decoration: InputDecoration(
                              labelText: _t('adresse_email'),
                              prefixIcon: const Icon(
                                Icons.email_outlined,
                                color:
                                    CouleursMecanobf.vertForet,
                              ),
                            ),
                            validator: (String? valeur) {
                              if (valeur == null ||
                                  valeur.trim().isEmpty) {
                                return _t('erreur_email_vide');
                              }

                              if (!valeur.contains('@')) {
                                return _t(
                                  'erreur_email_invalide',
                                );
                              }

                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _motDePasseController,
                            obscureText: !_motDePasseVisible,
                            autofillHints: const <String>[
                              AutofillHints.password,
                            ],
                            decoration: InputDecoration(
                              labelText: _t('mot_de_passe'),
                              prefixIcon: const Icon(
                                Icons.lock_outline,
                                color:
                                    CouleursMecanobf.vertForet,
                              ),
                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    _motDePasseVisible =
                                        !_motDePasseVisible;
                                  });
                                },
                                icon: Icon(
                                  _motDePasseVisible
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                              ),
                            ),
                            validator: (String? valeur) {
                              if (valeur == null ||
                                  valeur.isEmpty) {
                                return _t(
                                  'erreur_mot_de_passe_vide',
                                );
                              }

                              return null;
                            },
                            onFieldSubmitted: (_) {
                              _seConnecter();
                            },
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed:
                                _chargement ? null : _seConnecter,
                            child: _chargement
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: CouleursMecanobf
                                          .vertForet,
                                    ),
                                  )
                                : Text(_t('se_connecter')),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _chargement
                                ? null
                                : _ouvrirInscription,
                            child: Text(_t('creer_un_compte')),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            _t('connexion_note_compte'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
