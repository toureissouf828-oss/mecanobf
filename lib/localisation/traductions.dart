/// Traductions de l'interface de MécanoBF.
///
/// Les trois langues de l'application sont :
/// - 'fr' : français ;
/// - 'dyu' : dioula (julakan) ;
/// - 'mos' : mooré (mòoré).
///
/// IMPORTANT : les traductions dioula et mooré sont une première
/// version, écrite au mieux à partir des mots courants. Elles doivent
/// être vérifiées et corrigées par un locuteur natif avant la mise en
/// production. Pour les termes techniques sans équivalent courant
/// (WhatsApp, GPS, e-mail, Supabase, latitude, longitude...), le mot
/// français est gardé tel quel.
///
/// La table française reprend exactement les chaînes utilisées dans
/// les écrans avant l'étape 5, pour que rien ne change pour les
/// utilisateurs qui restent en français.
class Traductions {
  const Traductions._();

  /// Retourne la chaîne demandée dans la langue demandée.
  ///
  /// Si la clé ou la langue est inconnue, la chaîne française est
  /// retournée. Si la clé n'existe même pas en français, la clé
  /// elle-même est retournée pour que le problème soit visible.
  static String texte(String langue, String cle) {
    final Map<String, String>? table = _tables[langue];
    final String? valeur = table?[cle];

    if (valeur != null) {
      return valeur;
    }

    final String? valeurFrancaise = fr[cle];

    if (valeurFrancaise != null) {
      return valeurFrancaise;
    }

    return cle;
  }

  /// Comme [texte], mais remplace les paramètres entre accolades.
  ///
  /// Exemple : `texteAvec('fr', 'erreur_inattendue',
  /// {'erreur': 'détail'})` retourne
  /// 'Une erreur inattendue est survenue : détail'.
  static String texteAvec(
    String langue,
    String cle,
    Map<String, String> valeurs,
  ) {
    String resultat = texte(langue, cle);

    for (final MapEntry<String, String> entree in valeurs.entries) {
      resultat = resultat.replaceAll(
        '{${entree.key}}',
        entree.value,
      );
    }

    return resultat;
  }

  static const Map<String, Map<String, String>> _tables =
      <String, Map<String, String>>{
    'fr': fr,
    'dyu': dyu,
    'mos': mos,
  };

  // ============================================================
  // Français
  // ============================================================

  static const Map<String, String> fr = <String, String>{
    // Connexion.
    'connexion': 'Connexion',
    'connexion_slogan':
        'Trouvez rapidement un mécanicien au Burkina Faso.',
    'connexion_note_compte':
        'Compte client ou mécanicien obligatoire pour utiliser '
        'l’application.',
    'se_connecter': 'Se connecter',
    'creer_un_compte': 'Créer un compte',
    'creer_mon_compte': 'Créer mon compte',

    // Champs communs.
    'adresse_email': 'Adresse e-mail',
    'mot_de_passe': 'Mot de passe',
    'confirmer_mot_de_passe': 'Confirmer le mot de passe',
    'mot_de_passe_aide': 'Minimum 6 caractères.',
    'nom_complet': 'Nom complet',
    'numero_telephone': 'Numéro de téléphone',
    'ville_principale': 'Ville principale',
    'telephone': 'Téléphone',
    'adresse': 'Adresse',

    // Erreurs de formulaire.
    'erreur_email_vide': 'Saisissez votre adresse e-mail.',
    'erreur_email_invalide': 'Adresse e-mail invalide.',
    'erreur_mot_de_passe_vide': 'Saisissez votre mot de passe.',
    'erreur_mot_de_passe_court':
        'Le mot de passe doit contenir au moins 6 caractères.',
    'erreur_mots_de_passe_differents':
        'Les mots de passe ne correspondent pas.',
    'erreur_nom_complet': 'Saisissez votre nom complet.',
    'erreur_telephone_invalide':
        'Saisissez un numéro de téléphone valide.',
    'erreur_numero_invalide': 'Saisissez un numéro valide.',
    'erreur_ville_vide': 'Saisissez votre ville.',
    'erreur_nom_garage': 'Saisissez le nom du garage.',
    'erreur_adresse_garage': 'Saisissez l’adresse du garage.',
    'erreur_adresse_invalide': 'Saisissez une adresse valide.',
    'erreur_latitude_invalide': 'Latitude invalide.',
    'erreur_longitude_invalide': 'Longitude invalide.',
    'erreur_coordonnees_invalides':
        'Les coordonnées GPS sont invalides.',
    'erreur_specialite_vide':
        'Sélectionnez au moins une spécialité.',

    // Erreurs générales (avec {erreur}).
    'erreur_inattendue':
        'Une erreur inattendue est survenue : {erreur}',
    'erreur_profil_non_enregistre':
        'Le compte a été créé, mais le profil n’a pas pu être '
        'enregistré : {erreur}',
    'erreur_position':
        'Impossible d’obtenir votre position : {erreur}',
    'erreur_chargement_mecaniciens':
        'Impossible de charger les mécaniciens : {erreur}',
    'erreur_charger_profil':
        'Impossible de charger votre profil : {erreur}',
    'erreur_modifier_disponibilite':
        'Impossible de modifier la disponibilité : {erreur}',
    'erreur_enregistrer_modifications':
        'Impossible d’enregistrer les modifications : {erreur}',
    'erreur_publier_avis':
        'Impossible de publier l’avis : {erreur}',
    'erreur_charger_avis':
        'Impossible de charger les avis : {erreur}',
    'erreur_enregistrer_contact':
        'Le contact a été effectué, mais son enregistrement '
        'a échoué : {erreur}',

    // Erreurs de géolocalisation.
    'erreur_gps_desactive':
        'La localisation est désactivée. '
        'Activez le GPS puis réessayez.',
    'erreur_gps_refusee':
        'L’autorisation de localisation a été refusée.',
    'erreur_gps_bloquee':
        'L’autorisation de localisation est bloquée. '
        'Autorisez-la dans les paramètres du téléphone.',

    // Erreurs d'ouverture d'applications.
    'erreur_ouvrir_telephone':
        'Impossible d’ouvrir l’application téléphone.',
    'erreur_ouvrir_whatsapp': 'Impossible d’ouvrir WhatsApp.',
    'erreur_ouvrir_itineraire':
        'Impossible d’ouvrir l’itinéraire.',

    // Inscription.
    'infos_generales': 'Informations générales',
    'je_suis': 'Je suis :',
    'client': 'Client',
    'mecanicien': 'Mécanicien',
    'infos_mecanicien': 'Informations du mécanicien',
    'nom_garage': 'Nom du garage',
    'nom_mecanicien': 'Nom du mécanicien',
    'adresse_garage': 'Adresse du garage',
    'position_gps_garage': 'Position GPS du garage',
    'gps_aide_manuelle':
        'Pour cette étape, saisissez les coordonnées manuellement. '
        'La sélection sur la carte sera ajoutée à l’étape 3.',
    'latitude': 'Latitude',
    'longitude': 'Longitude',
    'specialites': 'Spécialités',
    'specialite_moto': 'Moto',
    'specialite_voiture': 'Voiture',
    'specialite_camion': 'Camion',
    'specialite_collage_chaud': 'Collage à chaud',
    'specialite_lavage': 'Lavage',
    'horaires_habituels': 'Horaires habituels',
    'horaires': 'Horaires',
    'horaires_ouverture': 'Horaires d’ouverture',
    'horaires_non_renseignes': 'Horaires non renseignés',
    'ouverture': 'Ouverture',
    'fermeture': 'Fermeture',
    'heure_ouverture': 'Heure d’ouverture',
    'heure_fermeture': 'Heure de fermeture',
    'disponible_maintenant': 'Disponible maintenant',
    'je_suis_disponible': 'Je suis disponible maintenant',
    'disponible': 'Disponible',
    'disponible_aide_oui':
        'Les clients peuvent voir que vous êtes disponible.',
    'disponible_aide_non': 'Vous apparaissez comme indisponible.',
    'disponibilite': 'Disponibilité',
    'mode_disponibilite': 'Mode de disponibilité',
    'mode_disponibilite_auto': 'Automatique (horaires)',
    'mode_disponibilite_manuel': 'Manuel (je choisis)',
    'mode_auto_aide':
        'Vous êtes disponible automatiquement pendant vos '
        'horaires d’ouverture.',
    'mode_manuel_aide':
        'Vous décidez vous-même : allumez quand vous arrivez '
        'au travail, éteignez quand vous partez.',
    'pas_disponible': 'Pas disponible',
    'ouvre_a_heure': 'Ouvre à {heure}',
    'ferme_a_heure': 'Ferme à {heure}',
    'disponibilite_auto_horaires':
        'Automatique : {ouverture} – {fermeture}',
    'disponibilite_manuel_texte': 'Manuel',
    'modifier_disponibilite': 'Modifier la disponibilité',
    'securite_compte': 'Sécurité du compte',
    'inscription_consentement':
        'En créant un compte, vous acceptez que vos données '
        'soient enregistrées pour permettre le fonctionnement '
        'de MécanoBF.',
    'compte_cree_succes': 'Compte créé avec succès.',

    // Langue.
    'langue': 'Langue',
    'langue_francais': 'Français',
    'langue_dioula': 'Dioula',
    'langue_moore': 'Mooré',
    'choisir_langue': 'Choisir la langue',
    'parametres': 'Paramètres',
    'theme': 'Thème',
    'theme_clair': 'Clair',
    'theme_sombre': 'Sombre',
    'theme_systeme': 'Système',
    'erreur_sauvegarde_langue':
        'La langue a été changée sur ce téléphone, mais elle n’a '
        'pas pu être enregistrée sur votre compte.',

    // Accueil et déconnexion.
    'deconnexion': 'Déconnexion',
    'deconnexion_confirmation':
        'Voulez-vous vraiment vous déconnecter ?',
    'annuler': 'Annuler',
    'deconnecter': 'Déconnecter',
    'se_deconnecter': 'Se déconnecter',
    'espace_mecanicien': 'Espace mécanicien',
    'profil_introuvable':
        'Votre compte existe, mais votre profil est introuvable.',
    'profil_mecanicien_introuvable':
        'Votre profil mécanicien est introuvable.',

    // Configuration Supabase.
    'config_supabase_manquante': 'Configuration Supabase manquante',
    'config_supabase_aide':
        'Lancez l’application avec SUPABASE_URL et '
        'SUPABASE_PUBLISHABLE_KEY.',

    // Carte et recherche.
    'mecaniciens_proches': 'Mécaniciens proches',
    'actualiser': 'Actualiser',
    'aucun_mecanicien_panne':
        'Aucun mécanicien n’a été trouvé autour de vous.',
    'mecanicien_recommande': 'Mécanicien recommandé',
    'voir_fiche_appeler': 'Voir la fiche et appeler',
    'recherche_indice': 'Rechercher un garage ou un mécanicien',
    'effacer': 'Effacer',
    'tous': 'Tous',
    'ouvert_maintenant': 'Ouvert maintenant',
    'ouvert': 'Ouvert',
    'ferme': 'Fermé',
    'je_suis_en_panne': 'Je suis en panne',
    'aucun_mecanicien_recherche':
        'Aucun mécanicien ne correspond à votre recherche.',
    'fermer': 'Fermer',
    'distance_km_de_vous': '{distance} km de vous',

    // Fiche du mécanicien.
    'fiche_mecanicien': 'Fiche du mécanicien',
    'appeler': 'Appeler',
    'voir_itineraire': 'Voir l’itinéraire',
    'distance': 'Distance',

    // Avis.
    'avis_clients': 'Avis des clients',
    'evaluer': 'Évaluer',
    'laisser_un_avis': 'Laisser un avis',
    'votre_note': 'Votre note',
    'commentaire_facultatif': 'Commentaire facultatif',
    'avis_indice_commentaire': 'Décrivez votre expérience...',
    'publier': 'Publier',
    'avis_publie_merci': 'Merci, votre avis a été publié.',
    'avis_contact_dabord':
        'Contactez ce mécanicien par téléphone ou WhatsApp '
        'pour pouvoir laisser un avis.',
    'aucun_avis': 'Aucun avis pour le moment.',
    'whatsapp_message': 'Bonjour, je vous contacte depuis MécanoBF.',

    // Espace mécanicien.
    'modifier_profil': 'Modifier le profil',
    'modifier_mon_profil': 'Modifier mon profil',
    'enregistrer_modifications': 'Enregistrer les modifications',

    // Jours de la semaine (noms complets).
    'jour_lundi': 'Lundi',
    'jour_mardi': 'Mardi',
    'jour_mercredi': 'Mercredi',
    'jour_jeudi': 'Jeudi',
    'jour_vendredi': 'Vendredi',
    'jour_samedi': 'Samedi',
    'jour_dimanche': 'Dimanche',

    // Jours de la semaine (abréviations).
    'jour_abr_lun': 'Lun.',
    'jour_abr_mar': 'Mar.',
    'jour_abr_mer': 'Mer.',
    'jour_abr_jeu': 'Jeu.',
    'jour_abr_ven': 'Ven.',
    'jour_abr_sam': 'Sam.',
    'jour_abr_dim': 'Dim.',

    // Cartes hors-ligne (étape 6).
    'cartes_hors_ligne': 'Cartes hors-ligne',
    'telecharger': 'Télécharger',
    'mettre_a_jour': 'Mettre à jour',
    'supprimer': 'Supprimer',
    'carte_telechargee': 'Carte téléchargée',
    'carte_non_telechargee': 'Carte non téléchargée',
    'taille_telechargee': 'Taille : {taille}',
    'nombre_tuiles': '{nombre} tuiles',
    'telechargement_en_cours': 'Téléchargement en cours…',
    'telechargement_termine': 'Téléchargement terminé',
    'telechargement_annule': 'Téléchargement annulé',
    'erreur_telechargement':
        'Le téléchargement a échoué : {erreur}',
    'pas_internet': 'Pas de connexion internet',
    'pas_internet_telecharger':
        'Connectez-vous à internet pour télécharger une carte.',
    'ville_telechargee_succes':
        'La carte de {ville} est téléchargée.',
    'ville_supprimee': 'La carte de {ville} a été supprimée.',
    'ville_mise_a_jour': 'La carte de {ville} est à jour.',
    'confirmer_supprimer_carte':
        'Supprimer la carte de {ville} ?',
    'confirmer_mettre_a_jour_carte':
        'Re-télécharger toute la carte de {ville} ? Cela peut prendre quelques minutes.',
    'carte_ville_non_telechargee':
        'La carte de cette zone n’est pas téléchargée et vous êtes hors-ligne.',
    'telecharger_carte_ville':
        'Télécharger la carte de cette ville',
    'proposer_carte_titre': 'Télécharger la carte de {ville} ?',
    'proposer_carte_message':
        'Avec la carte hors-ligne, vous pourrez voir les mécaniciens autour de {ville} même sans internet.',
    'aucune_ville_telechargee':
        'Aucune ville téléchargée pour le moment.',
    'villes_burkina': 'Villes du Burkina Faso',
    'hors_ligne_non_disponible_web':
        'Les cartes hors-ligne ne sont pas disponibles sur le web.',
    'progression_telechargement': '{actuel} / {total} tuiles',
    'satellite_telecharge': 'Vue satellite téléchargée',
    'satellite_non_telecharge': 'Vue satellite non téléchargée',
    'satellite_hors_ligne_non_telecharge':
        'La vue satellite de cette ville n’est pas téléchargée : le plan s’affiche.',
    'telechargement_plan': 'Plan',
    'telechargement_satellite': 'Vue satellite',
    'carte_plein_ecran': 'Carte plein écran',

    // Abonnements (étape 8).
    'abonnement': 'Abonnement',
    'mon_abonnement': 'Mon abonnement',
    'plan_mensuel': 'Plan mensuel',
    'statut_essai': 'Essai gratuit',
    'statut_actif': 'Actif',
    'statut_expire': 'Expiré',
    'statut_expire_bientot': 'Expire bientôt',
    'date_fin_abonnement': 'Fin de l’abonnement : {date}',
    'jours_restants': '{jours} jours restants',
    'jour_restant': '1 jour restant',
    'abonnement_expire_message':
        'Votre abonnement est expiré. Renouvelez-le pour apparaître de nouveau sur la carte.',
    'abonnement_expire_bientot_message':
        'Votre abonnement expire dans {jours} jours. Pensez à le renouveler.',
    'prix_mensuel': '{prix} FCFA / mois',
    'montant_fcfa': '{montant} FCFA',
    'montant_a_payer': 'Montant à payer',
    'renouveler': 'Renouveler',
    'renouveler_abonnement': 'Renouveler mon abonnement',
    'operateur_mobile_money': 'Opérateur',
    'numero_mobile_money': 'Numéro Mobile Money',
    'numero_mobile_money_aide':
        'Le numéro avec lequel vous avez payé (Orange Money ou Moov Money).',
    'reference_transaction': 'Référence de la transaction',
    'reference_transaction_aide':
        'Le numéro de référence reçu par SMS après le paiement.',
    'erreur_reference_vide':
        'Saisissez la référence de la transaction.',
    'envoyer_demande_paiement': 'Envoyer ma demande',
    'demande_paiement_envoyee':
        'Votre demande a été envoyée. Elle sera validée après vérification du paiement.',
    'historique_paiements': 'Historique des paiements',
    'aucun_paiement': 'Aucun paiement pour le moment.',
    'paiement_en_attente': 'En attente',
    'paiement_valide': 'Validé',
    'paiement_refuse': 'Refusé',
    'paye_le': 'Payé le {date}',
    'abonnement_non_trouve':
        'Aucun abonnement trouvé. Contactez l’administrateur.',
    'validation_paiements': 'Validation des paiements',
    'aucun_paiement_en_attente': 'Aucun paiement en attente.',
    'acces_admin_seulement': 'Réservé à l’administrateur.',
    'valider': 'Valider',
    'refuser': 'Refuser',
    'confirmer_valider_paiement':
        'Valider ce paiement de {montant} FCFA ? L’abonnement sera prolongé d’un mois.',
    'confirmer_refuser_paiement': 'Refuser ce paiement ?',
    'paiement_valide_succes':
        'Paiement validé. L’abonnement est prolongé d’un mois.',
    'paiement_refuse_succes': 'Paiement refusé.',
    'erreur_charger_abonnement':
        'Abonnement introuvable : {erreur}',
    'erreur_charger_paiements':
        'Paiements introuvables : {erreur}',
    'erreur_envoyer_paiement': 'Demande non envoyée : {erreur}',
    'erreur_valider_paiement': 'Validation impossible : {erreur}',

    // Mécaniciens hors-ligne et position GPS automatique (étape 9).
    'mecaniciens_hors_ligne_date':
        'Hors-ligne — mécaniciens du {date}. Les appels et WhatsApp restent possibles.',
    'position_gps_auto_titre':
        'Votre position sera enregistrée automatiquement',
    'position_gps_auto_message':
        'Rendez-vous à votre lieu de travail avant de créer votre compte. '
        'Quand vous serez sur place, votre position sera enregistrée '
        'automatiquement par le GPS de votre téléphone. '
        'Vous ne pouvez pas saisir la position à la main.',
    'enregistrer_ma_position': 'Enregistrer ma position',
    'position_enregistree': 'Position enregistrée',
    'coordonnees': 'Coordonnées : {latitude}, {longitude}',
    'precision_gps': 'Précision : environ {metres} m',
    'reprendre_position': 'Reprendre la position',
    'capture_position_en_cours':
        'Capture de votre position…',
    'erreur_position_manquante':
        'Enregistrez d’abord votre position GPS à votre lieu de travail.',
    'erreur_position_gps':
        'Impossible d’obtenir votre position : {erreur}',
    'mettre_a_jour_position': 'Mettre à jour ma position',
    'position_mise_a_jour': 'Votre position a été mise à jour.',
    'confirmer_position': 'Confirmer cette position',
    'erreur_enregistrer_position':
        'Impossible d’enregistrer votre position : {erreur}',

    // Étape 10 — vérification des mécaniciens.
    'confirmer_position_bouton': 'Je suis à mon garage, confirmer ma position',
    'confirmer_position_message': 'Allez à votre lieu de travail, activez le GPS et la connexion internet, puis appuyez sur le bouton. Votre position sera enregistrée directement quand vous êtes sur place. Vous ne pouvez pas saisir la position à la main.',
    'confirmer_position_succes': 'Votre position est confirmée. Votre garage apparaît maintenant sur la carte et dans la liste.',
    'confirmer_position_succes_a_verifier': 'Votre position est confirmée. Votre garage apparaîtra sur la carte dès que l’administrateur aura validé votre compte.',
    'confirmer_position_titre': 'Confirmer ma position au garage',
    'erreur_connexion_requise': 'Activez la connexion internet puis réessayez.',
    'inscription_verification_info': 'Après la création de votre compte, vous passerez une petite vérification (discussion et photo de votre garage), puis vous confirmerez votre position à votre garage.',
    'motif_refus_label': 'Motif : {motif}',
    'statut_a_verifier': 'À vérifier',
    'statut_en_attente': 'En attente',
    'statut_refuse': 'Refusé',
    'statut_verification': 'Vérification',
    'statut_verifie': 'Vérifié',
    'terminer': 'Terminer',
    'verification_a_verifier_message': 'Vos réponses et votre photo sont envoyées à l’administrateur. Il va les regarder et valider votre compte. Vous pouvez continuer : confirmez votre position à votre garage.',
    'verification_a_verifier_message_espace': 'Vos réponses et votre photo sont en cours de vérification par l’administrateur. Votre garage apparaîtra sur la carte dès qu’il aura validé votre compte et que votre position sera confirmée.',
    'verification_a_verifier_titre': 'En cours de vérification',
    'verification_assistant_nom': 'Assistant MécanoBF',
    'verification_cle_api_manquante': 'La vérification automatique n’est pas disponible pour le moment. Vos réponses et votre photo peuvent être envoyées à l’administrateur.',
    'verification_continuer': 'Continuer ma vérification',
    'verification_continuer_photo': 'Continuer vers la photo',
    'verification_continuer_position': 'Confirmer ma position au garage',
    'verification_en_attente_message': 'Terminez la vérification pour apparaître sur la carte : une petite discussion et une photo de votre garage suffisent.',
    'verification_en_cours': 'L’assistant regarde vos réponses et votre photo…',
    'verification_envoyer_admin': 'Envoyer à l’administrateur',
    'verification_erreur': 'La vérification n’a pas pu se faire : {erreur}',
    'verification_erreur_reseau': 'Pas de connexion internet. Activez la connexion puis réessayez.',
    'verification_etape_discussion': 'Vérification — discussion',
    'verification_etape_photo': 'Vérification — photo du garage',
    'verification_limite_atteinte': 'La vérification automatique a atteint sa limite du jour. Vos réponses et votre photo peuvent être envoyées à l’administrateur.',
    'verification_modele_indisponible': 'Le service de vérification est indisponible pour le moment. Réessayez plus tard.',
    'verification_photo_choisir': 'Choisir dans la galerie',
    'verification_photo_envoyee': 'Photo prête à envoyer.',
    'verification_photo_envoyer': 'Envoyer pour vérification',
    'verification_photo_manquante': 'Prenez ou choisissez d’abord une photo de votre garage.',
    'verification_photo_message': 'Prenez une photo de votre lieu de travail : on doit y voir que c’est vraiment un garage (outils, motos ou voitures en réparation, enseigne). La photo est seulement vue par l’administrateur.',
    'verification_photo_prendre': 'Prendre une photo',
    'verification_photo_titre': 'Photo de votre garage',
    'verification_photo_trop_lourde': 'La photo est trop lourde. Choisissez une photo de moins de 8 Mo.',
    'verification_question_1': 'Qu’est-ce que vous réparez le plus souvent : des motos, des voitures, des camions ? Donnez des exemples.',
    'verification_question_2': 'Quels outils utilisez-vous tous les jours dans votre garage ?',
    'verification_question_3': 'Un client arrive avec une moto qui ne démarre pas. Que vérifiez-vous en premier, et pourquoi ?',
    'verification_question_4': 'Racontez une panne difficile que vous avez déjà réparée, et comment vous vous y êtes pris.',
    'verification_question_suivante': 'Question suivante',
    'verification_refaire': 'Refaire la vérification',
    'verification_refuse_message': 'La vérification n’a pas pu confirmer que vous êtes mécanicien. Motif : {motif} Vous pouvez refaire la vérification avec des réponses plus détaillées.',
    'verification_refuse_message_espace': 'La vérification n’a pas confirmé que vous êtes mécanicien. Vous pouvez la refaire avec des réponses plus détaillées.',
    'verification_refuse_titre': 'Vérification refusée',
    'verification_reponse_trop_courte': 'Donnez une réponse un peu plus détaillée (au moins quelques mots).',
    'verification_terminer_plus_tard': 'Je le ferai plus tard',
    'verification_titre': 'Vérification du mécanicien',
    'verification_verifie_message': 'La vérification est terminée : vous êtes bien mécanicien. Continuez : confirmez votre position à votre garage.',
    'verification_verifie_message_espace': 'Votre compte est vérifié. Votre garage apparaît sur la carte et dans la liste.',
    'verification_verifie_position_message': 'Votre compte est vérifié. Il ne reste plus qu’à confirmer votre position à votre garage pour apparaître sur la carte.',
    'verification_verifie_titre': 'Compte vérifié',
    'verification_votre_reponse': 'Votre réponse…',
    'position_inconnue_ville': 'Position exacte inconnue — mécaniciens autour de {ville} affichés.',
    'reessayer': 'Réessayer',
  };

  // ============================================================
  // Dioula (julakan)
  // ============================================================
  //
  // Première version, à faire vérifier par un locuteur natif.
  // Les mots français gardés (WhatsApp, GPS, e-mail, Supabase...)
  // sont ceux qui sont déjà utilisés tels quels au Burkina Faso.

  static const Map<String, String> dyu = <String, String>{
    // Connexion.
    'connexion': 'Dònni',
    'connexion_slogan':
        'Mekanisɛn sɔrɔ teliya la Burkina Faso.',
    'connexion_note_compte':
        'Kliyɛn walima mekanisɛn konto ka kan ka sɔrɔ walasa '
        'ka MécanoBF baara.',
    'se_connecter': 'Don',
    'creer_un_compte': 'Konto kura da',
    'creer_mon_compte': 'N ka konto da',

    // Champs communs.
    'adresse_email': 'E-mail adressi',
    'mot_de_passe': 'Dogolen',
    'confirmer_mot_de_passe': 'Dogolen segin',
    'mot_de_passe_aide': 'Lɛtɛrɛ 6 walima ka tɛmɛ.',
    'nom_complet': 'Tɔgɔ bɛɛ',
    'numero_telephone': 'Telefɔni nimɔrɔ',
    'ville_principale': 'Dugu',
    'telephone': 'Telefɔni',
    'adresse': 'Adresi',

    // Erreurs de formulaire.
    'erreur_email_vide': 'I ka e-mail adressi sɛbɛn.',
    'erreur_email_invalide': 'E-mail adressi tɛ tiɲɛ ye.',
    'erreur_mot_de_passe_vide': 'I ka dogolen sɛbɛn.',
    'erreur_mot_de_passe_court':
        'Dogolen ka kan ka kɛ lɛtɛrɛ 6 ye walima ka tɛmɛ o kan.',
    'erreur_mots_de_passe_differents':
        'Dogolen fila tɛ kelen ye.',
    'erreur_nom_complet': 'I ka tɔgɔ bɛɛ sɛbɛn.',
    'erreur_telephone_invalide':
        'Telefɔni nimɔrɔ tiɲɛlen sɛbɛn.',
    'erreur_numero_invalide': 'Nimɔrɔ tiɲɛlen sɛbɛn.',
    'erreur_ville_vide': 'I ka dugu sɛbɛn.',
    'erreur_nom_garage': 'Garaji tɔgɔ sɛbɛn.',
    'erreur_adresse_garage': 'Garaji adressi sɛbɛn.',
    'erreur_adresse_invalide': 'Adresi tiɲɛlen sɛbɛn.',
    'erreur_latitude_invalide': 'Latitude tiɲɛ ye.',
    'erreur_longitude_invalide': 'Longitude tiɲɛ ye.',
    'erreur_coordonnees_invalides': 'GPS koordinɛw tiɲɛ ye.',
    'erreur_specialite_vide':
        'Baara suguya kelen walima ka tɛmɛ sugandi.',

    // Erreurs générales (avec {erreur}).
    'erreur_inattendue': 'Filili dɔ kɛra : {erreur}',
    'erreur_profil_non_enregistre':
        'Konto dara, nka profil ma se ka mara : {erreur}',
    'erreur_position': 'I ka yɔrɔ sɔrɔli ma se ka kɛ : {erreur}',
    'erreur_chargement_mecaniciens':
        'Mekanisɛnw lɔli ma se ka kɛ : {erreur}',
    'erreur_charger_profil':
        'I ka profil lɔli ma se ka kɛ : {erreur}',
    'erreur_modifier_disponibilite':
        'Sɔrɔli yɛlɛmali ma se ka kɛ : {erreur}',
    'erreur_enregistrer_modifications':
        'Yɛlɛmaw marali ma se ka kɛ : {erreur}',
    'erreur_publier_avis': 'Hakili bili ma se ka kɛ : {erreur}',
    'erreur_charger_avis':
        'Hakilinaw lɔli ma se ka kɛ : {erreur}',
    'erreur_enregistrer_contact':
        'Kuma kɛra, nka a marali ma se ka kɛ : {erreur}',

    // Erreurs de géolocalisation.
    'erreur_gps_desactive':
        'GPS ma baara. GPS baara walasa ka segin.',
    'erreur_gps_refusee': 'Yɔrɔ sɔrɔli ma sɔn.',
    'erreur_gps_bloquee':
        'Yɔrɔ sɔrɔli bɔra. A yɛlɛma telefɔni paramɛtiriw la.',

    // Erreurs d'ouverture d'applications.
    'erreur_ouvrir_telephone':
        'Telefɔni dayɛlɛli ma se ka kɛ.',
    'erreur_ouvrir_whatsapp': 'WhatsApp dayɛlɛli ma se ka kɛ.',
    'erreur_ouvrir_itineraire': 'Sira dayɛlɛli ma se ka kɛ.',

    // Inscription.
    'infos_generales': 'Kunnafoni kunbɛnnen',
    'je_suis': 'Ne ye :',
    'client': 'Kliyɛn',
    'mecanicien': 'Mekanisɛn',
    'infos_mecanicien': 'Mekanisɛn kunnafoni',
    'nom_garage': 'Garaji tɔgɔ',
    'nom_mecanicien': 'Mekanisɛn tɔgɔ',
    'adresse_garage': 'Garaji adressi',
    'position_gps_garage': 'Garaji GPS yɔrɔ',
    'gps_aide_manuelle':
        'Sisan, koordinɛw sɛbɛn ni bolo ye. '
        'Karti kan sugandili bɛna fara a kan kɔfɛ.',
    'latitude': 'Latitude',
    'longitude': 'Longitude',
    'specialites': 'Baara suguya',
    'specialite_moto': 'Moto',
    'specialite_voiture': 'Mobili',
    'specialite_camion': 'Kamiyɔn',
    'specialite_collage_chaud': 'Nɛgɛsɔrɔ (collage à chaud)',
    'specialite_lavage': 'Ko-li (lavage)',
    'horaires_habituels': 'Baara waatiw',
    'horaires': 'Waatiw',
    'horaires_ouverture': 'Dawuli waatiw',
    'horaires_non_renseignes': 'Waatiw ma sɛbɛn.',
    'ouverture': 'Dawuli',
    'fermeture': 'Datugu',
    'heure_ouverture': 'Dawuli waati',
    'heure_fermeture': 'Datugu waati',
    'disponible_maintenant': 'Ne bɛ sɔrɔ sisan',
    'je_suis_disponible': 'Ne bɛ sɔrɔ sisan',
    'disponible': 'A bɛ sɔrɔ',
    'disponible_aide_oui':
        'Kliyɛnw bɛ se ka a ye ko i bɛ sɔrɔ.',
    'disponible_aide_non': 'I bɛ ye ko i tɛ sɔrɔ.',
    'disponibilite': 'Sɔrɔli',
    'mode_disponibilite': 'Sɔrɔli cogoya',
    'mode_disponibilite_auto': 'Yɛrɛma (waatiw)',
    'mode_disponibilite_manuel': 'Ne bolo (ne bɛ a sugandi)',
    'mode_auto_aide':
        'I bɛ sɔrɔ yɛrɛma i ka dawuli waatiw kɔnɔ.',
    'mode_manuel_aide':
        'I yɛrɛ bɛ a latigɛ : i bɛ a don i nana waati, '
        'i bɛ a bɔ i taara waati.',
    'pas_disponible': 'A tɛ sɔrɔ',
    'ouvre_a_heure': 'A dayɛlɛn {heure} la',
    'ferme_a_heure': 'A datugu {heure} la',
    'disponibilite_auto_horaires':
        'Yɛrɛma : {ouverture} – {fermeture}',
    'disponibilite_manuel_texte': 'Ne bolo',
    'modifier_disponibilite': 'Sɔrɔli yɛlɛma',
    'securite_compte': 'Konto lakana',
    'inscription_consentement':
        'Ni i ye konto da, i sɔnna ko i ka kunnafoniw bɛna mara '
        'walasa MécanoBF ka baara.',
    'compte_cree_succes': 'Konto dara ka ɲɛ.',

    // Langue.
    'langue': 'Kan',
    'langue_francais': 'Faransikan',
    'langue_dioula': 'Julakan',
    'langue_moore': 'Mòoré',
    'choisir_langue': 'Kan sugandi',
    'parametres': 'Paramɛtiriw',
    'theme': 'Ɲɛnabɔli',
    'theme_clair': 'Jɛman',
    'theme_sombre': 'Finman',
    'theme_systeme': 'Telefɔni',
    'erreur_sauvegarde_langue':
        'Kan yɛlɛmana telefɔn in na, nka a ma se ka mara '
        'i ka konto kan.',

    // Accueil et déconnexion.
    'deconnexion': 'Bɔli',
    'deconnexion_confirmation': 'I bɛ a fɛ ka bɔ tiɲɛ na wa?',
    'annuler': 'A to yen',
    'deconnecter': 'Bɔ',
    'se_deconnecter': 'Bɔ',
    'espace_mecanicien': 'Mekanisɛn yɔrɔ',
    'profil_introuvable': 'I ka konto bɛ yen, nka i ka profil tɛ yen.',
    'profil_mecanicien_introuvable':
        'I ka mekanisɛn profil tɛ yen.',

    // Configuration Supabase.
    'config_supabase_manquante': 'Supabase labɛnni tɛ yen',
    'config_supabase_aide':
        'Application daminɛ ni SUPABASE_URL ani '
        'SUPABASE_PUBLISHABLE_KEY ye.',

    // Carte et recherche.
    'mecaniciens_proches': 'Mekanisɛnw minnu bɛ i gɛrɛfɛ',
    'actualiser': 'A kuraya',
    'aucun_mecanicien_panne': 'Mekanisɛn si ma sɔrɔ i gɛrɛfɛ.',
    'mecanicien_recommande': 'Mekanisɛn min labɛnna',
    'voir_fiche_appeler': 'Fishi ye ani ka wele',
    'recherche_indice': 'Garaji walima mekanisɛn ɲini',
    'effacer': 'A jɔsi',
    'tous': 'Bɛɛ',
    'ouvert_maintenant': 'A dayɛlɛn sisan',
    'ouvert': 'A dayɛlɛn',
    'ferme': 'A datugulen',
    'je_suis_en_panne': 'N tiɲɛna',
    'aucun_mecanicien_recherche':
        'Mekanisɛn si tɛ bɛn i ka ɲinini ma.',
    'fermer': 'A datugu',
    'distance_km_de_vous': '{distance} km ka bɔ i la',

    // Fiche du mécanicien.
    'fiche_mecanicien': 'Mekanisɛn fishi',
    'appeler': 'Wele',
    'voir_itineraire': 'Sira ye',
    'distance': 'Janya',

    // Avis.
    'avis_clients': 'Kliyɛnw ka hakilinaw',
    'evaluer': 'Hakili di',
    'laisser_un_avis': 'Hakili di',
    'votre_note': 'I ka hakili',
    'commentaire_facultatif': 'Kumakan (a tɛ wajibi ye)',
    'avis_indice_commentaire': 'I ka ko kɛlen fɔ...',
    'publier': 'A bila',
    'avis_publie_merci': 'I ni ce, i ka hakili bɔra.',
    'avis_contact_dabord':
        'Mekanisɛn in wele walima ka WhatsApp ci a ma fɔlɔ, '
        'walasa i ka se ka hakili di.',
    'aucun_avis': 'Hakili si tɛ yen fɔlɔ.',
    'whatsapp_message': 'Aw ni ce, ne bɛ aw wele ka bɔ MécanoBF la.',

    // Espace mécanicien.
    'modifier_profil': 'Profil yɛlɛma',
    'modifier_mon_profil': 'N ka profil yɛlɛma',
    'enregistrer_modifications': 'Yɛlɛmaw mara',

    // Jours de la semaine (noms complets).
    'jour_lundi': 'Tɛnɛn',
    'jour_mardi': 'Tarata',
    'jour_mercredi': 'Araba',
    'jour_jeudi': 'Alamisa',
    'jour_vendredi': 'Juma',
    'jour_samedi': 'Sibiri',
    'jour_dimanche': 'Kari',

    // Jours de la semaine (abréviations).
    'jour_abr_lun': 'Tɛn.',
    'jour_abr_mar': 'Tar.',
    'jour_abr_mer': 'Ara.',
    'jour_abr_jeu': 'Ala.',
    'jour_abr_ven': 'Jum.',
    'jour_abr_sam': 'Sib.',
    'jour_abr_dim': 'Kar.',

    // Cartes hors-ligne (étape 6).
    'cartes_hors_ligne': 'Karti min bɛ sɔrɔ ɛntɛrinɛti kɔ',
    'telecharger': 'Jigi',
    'mettre_a_jour': 'Kura ye',
    'supprimer': 'Bɔ',
    'carte_telechargee': 'Karti jigira',
    'carte_non_telechargee': 'Karti ma jigi',
    'taille_telechargee': 'Hakɛ : {taille}',
    'nombre_tuiles': '{nombre} karti dɔgɔninw',
    'telechargement_en_cours': 'Karti jigili bɛ taama na',
    'telechargement_termine': 'Karti jigili banna',
    'telechargement_annule': 'Karti jigili jɔra',
    'erreur_telechargement': 'Karti jigili ma se : {erreur}',
    'pas_internet': 'Ɛntɛrinɛti tɛ yen',
    'pas_internet_telecharger':
        'Aw ye aw ka ɛntɛrinɛti siri walasa ka karti jigi.',
    'ville_telechargee_succes': '{ville} karti jigira.',
    'ville_supprimee': '{ville} karti bɔra.',
    'ville_mise_a_jour': '{ville} karti kura ye.',
    'confirmer_supprimer_carte':
        'Aw b’a fɛ ka {ville} karti bɔ wa?',
    'confirmer_mettre_a_jour_carte':
        'Aw b’a fɛ ka {ville} karti kura jigi wa? A bɛ se ka waati dɔ ta.',
    'carte_ville_non_telechargee':
        'Yɔrɔ in karti ma jigi, ani ɛntɛrinɛti tɛ yen.',
    'telecharger_carte_ville': 'Yɔrɔ in karti jigi',
    'proposer_carte_titre': 'Aw b’a fɛ ka {ville} karti jigi wa?',
    'proposer_carte_message':
        'Ni karti jigira, aw bɛ se ka mɛkanisɛnw ye {ville} kɛrɛfɛ hali ni ɛntɛrinɛti tɛ yen.',
    'aucune_ville_telechargee': 'Dugu si karti ma jigi fɔlɔ.',
    'villes_burkina': 'Burkina Faso duguw',
    'hors_ligne_non_disponible_web':
        'Karti min tɛ ɛntɛrinɛti kan, o tɛ sɔrɔ ɛntɛrinɛti kan.',
    'progression_telechargement':
        '{actuel} / {total} karti dɔgɔninw',
    'satellite_telecharge': 'Sanfɛ foto jigira',
    'satellite_non_telecharge': 'Sanfɛ foto ma jigi fɔlɔ',
    'satellite_hors_ligne_non_telecharge':
        'Dugu in sanfɛ foto ma jigi fɔlɔ : plan de bɛ jira.',
    'telechargement_plan': 'Plan',
    'telechargement_satellite': 'Sanfɛ foto',
    'carte_plein_ecran': 'Kartu fana bɛɛ',

    // Abonnmanw (sɛbɛn 8).
    'abonnement': 'Abonnman',
    'mon_abonnement': 'N ka abonnman',
    'plan_mensuel': 'Kalo o kalo sara',
    'statut_essai': 'A fɔlɔ dɔrɔn, a ma sara',
    'statut_actif': 'A bɛ baara',
    'statut_expire': 'A ban',
    'statut_expire_bientot': 'A bɛna ban sɔɔni',
    'date_fin_abonnement': 'Abonnman ban don : {date}',
    'jours_restants': 'Don {jours} bɛ to',
    'jour_restant': 'Don 1 bɛ to',
    'abonnement_expire_message':
        'I ka abonnman banra. A kura ta walisa i ka ye karti kan tugu.',
    'abonnement_expire_bientot_message':
        'I ka abonnman bɛna ban don {jours} kɔnɔ. A kura ta.',
    'prix_mensuel': 'FCFA {prix} / kalo',
    'montant_fcfa': 'FCFA {montant}',
    'montant_a_payer': 'Wari min ka kan ka sara',
    'renouveler': 'A kura ta',
    'renouveler_abonnement': 'N ka abonnman kura ta',
    'operateur_mobile_money': 'Mobile Money furaw',
    'numero_mobile_money': 'Mobile Money nimɔrɔ',
    'numero_mobile_money_aide':
        'Nimɔrɔ min na i ye sara kɛ (Orange Money walima Moov Money).',
    'reference_transaction': 'Sarako nimɔrɔ',
    'reference_transaction_aide':
        'Nimɔrɔ min sɔrɔla SMS kɔnɔ sara kɔfɛ.',
    'erreur_reference_vide': 'Sarako nimɔrɔ sɛbɛn.',
    'envoyer_demande_paiement': 'N ka ɲinini ci',
    'demande_paiement_envoyee':
        'I ka ɲinini cira. A bɛna lajɛ sara kɔfɛ.',
    'historique_paiements': 'Saraw tɛmɛnenw',
    'aucun_paiement': 'Sara si ma kɛ fɔlɔ.',
    'paiement_en_attente': 'A bɛ makɔnɔ',
    'paiement_valide': 'A sɔnna',
    'paiement_refuse': 'A banna',
    'paye_le': 'A sara don {date}',
    'abonnement_non_trouve':
        'Abonnman ma sɔrɔ. Kuntigila ɲininga.',
    'validation_paiements': 'Saraw lajɛli',
    'aucun_paiement_en_attente': 'Sara si tɛ makɔnɔ.',
    'acces_admin_seulement': 'Kuntigila dɔrɔn.',
    'valider': 'A sɔn',
    'refuser': 'A ban',
    'confirmer_valider_paiement':
        'I b’a fɛ ka FCFA {montant} sara in sɔn wa? Abonnman bɛna janya ni kalo 1 ye.',
    'confirmer_refuser_paiement': 'I b’a fɛ ka sara in ban wa?',
    'paiement_valide_succes':
        'Sara sɔnna. Abonnman janya ni kalo 1 ye.',
    'paiement_refuse_succes': 'Sara banna.',
    'erreur_charger_abonnement': 'Abonnman ma sɔrɔ : {erreur}',
    'erreur_charger_paiements': 'Saraw ma sɔrɔ : {erreur}',
    'erreur_envoyer_paiement': 'Ɲinini ma ci : {erreur}',
    'erreur_valider_paiement': 'A sɔnni ma se ka kɛ : {erreur}',

    // Mekanisɛnw ɛntɛrinɛti kɔ ani GPS yɔrɔ (sɛbɛn 9).
    'mecaniciens_hors_ligne_date':
        'Ɛntɛrinɛti tɛ yen — mekanisɛnw minnu maralen don {date}. Aw bɛ se ka wele ani ka WhatsApp ci.',
    'position_gps_auto_titre':
        'I ka yɔrɔ bɛna mara a yɛrɛma GPS fɛ',
    'position_gps_auto_message':
        'Taga i ka baara yɔrɔ la fɔlɔ sani i ka konto da. '
        'Ni i sera yen, i ka yɔrɔ bɛna mara a yɛrɛma i ka telefɔni GPS fɛ. '
        'I tɛ se ka yɔrɔ sɛbɛn ni bolo ye.',
    'enregistrer_ma_position': 'N ka yɔrɔ mara',
    'position_enregistree': 'Yɔrɔ maralen don',
    'coordonnees': 'Koordinɛw : {latitude}, {longitude}',
    'precision_gps': 'Tiɲɛni : mɛtɛrɛ {metres} ɲɔgɔn',
    'reprendre_position': 'Yɔrɔ segin ka mara',
    'capture_position_en_cours':
        'I ka yɔrɔ ɲinini bɛ taama na…',
    'erreur_position_manquante':
        'I ka yɔrɔ mara fɔlɔ ni GPS ye i ka baara yɔrɔ la.',
    'erreur_position_gps':
        'I ka yɔrɔ sɔrɔli ma se ka kɛ : {erreur}',
    'mettre_a_jour_position': 'N ka yɔrɔ kura ye',
    'position_mise_a_jour': 'I ka yɔrɔ kurayara.',
    'confirmer_position': 'Yɔrɔ in sɔn',
    'erreur_enregistrer_position':
        'I ka yɔrɔ marali ma se ka kɛ : {erreur}',

    // Étape 10 — vérification des mécaniciens.
    'confirmer_position_bouton': 'N be n ka garaji la, n zĩig sẽk',
    'confirmer_position_message': 'Taga i ka tʋʋm zĩig, GPS ni internet yeelen, ka digi butɔn kan. I zĩig na zãg a yɛrɛ ni i bɛ yɔrɔ min na. I te se ka zĩig sɛbɛ ni i bolo ye.',
    'confirmer_position_succes': 'I zĩig sẽkɛra. I garaji bɛ ye carte kan ani lisi kɔnɔ sisan.',
    'confirmer_position_succes_a_verifier': 'I zĩig sẽkɛra. I garaji na ye carte kan ni administrateur ye i ka compte sẽkɛ.',
    'confirmer_position_titre': 'N ka garaji zĩig sẽk',
    'erreur_connexion_requise': 'Internet yeelen, ka a segin kɛ tuguni.',
    'inscription_verification_info': 'Ni i ye i ka compte da, i na baro kɛ dɔɔnin ani i ka garaji ja, o kɔ i na i zĩig sẽkɛ i ka garaji la.',
    'motif_refus_label': 'Kun : {motif}',
    'statut_a_verifier': 'Ka sẽkɛ',
    'statut_en_attente': 'A be makɔnɔna',
    'statut_refuse': 'A ban na',
    'statut_verification': 'Sẽkɛli',
    'statut_verifie': 'A sẽkɛra',
    'terminer': 'Ka ban',
    'verification_a_verifier_message': 'I ka jaabiw ni i ka ja bɛ taa administrateur fɛ. A na a lajɛ ka i ka compte sẽkɛ. I bɛ se ka taa ɲɛ : i zĩig sẽkɛ i ka garaji la.',
    'verification_a_verifier_message_espace': 'Administrateur bɛ i ka jaabiw ni i ka ja lajɛ. I garaji na ye carte kan ni a ye i ka compte sẽkɛ ani ni i zĩig sẽkɛra.',
    'verification_a_verifier_titre': 'Sẽkɛli bɛ senna',
    'verification_assistant_nom': 'MécanoBF dɛmɛbaga',
    'verification_cle_api_manquante': 'Sẽkɛli yɛrɛma-yɛrɛma te se sisan. I ka jaabiw ni i ka ja bɛ se ka ci administrateur ma.',
    'verification_continuer': 'N ka sẽkɛli to a kan',
    'verification_continuer_photo': 'Taga ja la',
    'verification_continuer_position': 'N zĩig sẽkɛ n ka garaji la',
    'verification_en_attente_message': 'Ban sẽkɛli walasa ka ye carte kan : baro dɔɔnin ani i ka garaji ja dɔrɔn.',
    'verification_en_cours': 'Dɛmɛbaga bɛ i ka jaabiw ni i ka ja lajɛ…',
    'verification_envoyer_admin': 'Ci administrateur ma',
    'verification_erreur': 'Sẽkɛli ma se ka kɛ : {erreur}',
    'verification_erreur_reseau': 'Internet tɛ yen. Internet yeelen, ka a segin kɛ tuguni.',
    'verification_etape_discussion': 'Sẽkɛli — baro',
    'verification_etape_photo': 'Sẽkɛli — garaji ja',
    'verification_limite_atteinte': 'Sẽkɛli yɛrɛma-yɛrɛma dan sera bi. I ka jaabiw ni i ka ja bɛ se ka ci administrateur ma.',
    'verification_modele_indisponible': 'Sẽkɛli baara tɛ se sisan. A segin kɛ kɔfɛ.',
    'verification_photo_choisir': 'Sugandi galerie kɔnɔ',
    'verification_photo_envoyee': 'Ja labɛnna walasa ka ci.',
    'verification_photo_envoyer': 'Ci walasa ka sẽkɛ',
    'verification_photo_manquante': 'Ja ta walima i sugandi fɔlɔ i ka garaji la.',
    'verification_photo_message': 'I ka garaji ja ta : a ka kan ka ye ko garaji yɛrɛ ye (minanw, moto walima mobili minw bɛ labɛn, taamasyɛn). Administrateur dɔrɔn bɛ ja ye.',
    'verification_photo_prendre': 'Ja ta',
    'verification_photo_titre': 'I ka garaji ja',
    'verification_photo_trop_lourde': 'Ja ka gɛlɛn kojugu. Ja sugandi min ka dɔgɔ ni 8 Mo ye.',
    'verification_question_1': 'I bɛ mun labɛn tuma bɛɛ : moto, mobili, kamiyon ? Misaliw di.',
    'verification_question_2': 'I bɛ minanw jumenw de kɛ don o don i ka garaji la ?',
    'verification_question_3': 'Kiliyan bɛ na ni moto min tɛ wuli. I bɛ mun lajɛ fɔlɔ, ani mun na ?',
    'verification_question_4': 'Panne gɛlɛn min i ye a labɛn ka ban, o fɔ, ani i ye a kɛ cogo di.',
    'verification_question_suivante': 'Ɲiningali nata',
    'verification_refaire': 'Sẽkɛli kɛ tuguni',
    'verification_refuse_message': 'Sẽkɛli ma se ka a jira ko i ye mɛkanisiyɛn ye. Kun : {motif} I bɛ se ka sẽkɛli kɛ tuguni ni jaabi caman ye.',
    'verification_refuse_message_espace': 'Sẽkɛli ma a jira ko i ye mɛkanisiyɛn ye. I bɛ se ka a kɛ tuguni ni jaabi caman ye.',
    'verification_refuse_titre': 'Sẽkɛli banna',
    'verification_reponse_trop_courte': 'Jaabi caman di dɔɔnin (kuma dɔw).',
    'verification_terminer_plus_tard': 'N na a kɛ kɔfɛ',
    'verification_titre': 'Mɛkanisiyɛn sẽkɛli',
    'verification_verifie_message': 'Sẽkɛli banna : i ye mɛkanisiyɛn yɛrɛ ye. Taga ɲɛ : i zĩig sẽkɛ i ka garaji la.',
    'verification_verifie_message_espace': 'I ka compte sẽkɛra. I garaji bɛ ye carte kan ani lisi kɔnɔ.',
    'verification_verifie_position_message': 'I ka compte sẽkɛra. A tɔ ye ka i zĩig sẽkɛ i ka garaji la walasa ka ye carte kan.',
    'verification_verifie_titre': 'Compte sẽkɛra',
    'verification_votre_reponse': 'I ka jaabi…',
    'position_inconnue_ville': 'Zĩig yɛrɛ ma lɔn — {ville} mɛkanisiyɛnw bɛ jira.',
    'reessayer': 'A lajɛ tugun',
  };

  // ============================================================
  // Mooré (mòoré)
  // ============================================================
  //
  // Première version, à faire vérifier par un locuteur natif.
  // Les mots français gardés (WhatsApp, GPS, e-mail, Supabase...)
  // sont ceux qui sont déjà utilisés tels quels au Burkina Faso.

  static const Map<String, String> mos = <String, String>{
    // Connexion.
    'connexion': 'Kẽebo',
    'connexion_slogan': 'Mekanisẽ yã tẽnga Burkina Faso pʋgẽ.',
    'connexion_note_compte':
        'Konto yaa tɩlɛ tɩ MécanoBF tʋʋmde, '
        'kliyɛ wã mekanisẽ.',
    'se_connecter': 'Kẽ',
    'creer_un_compte': 'Konto paale maan',
    'creer_mon_compte': 'M konto maan',

    // Champs communs.
    'adresse_email': 'E-mail adres',
    'mot_de_passe': 'Sʋgdg',
    'confirmer_mot_de_passe': 'Sʋgdg lebg',
    'mot_de_passe_aide': 'Lɛtɛr 6 bɩɩ yɩɩd.',
    'nom_complet': 'Yʋʋr fãa',
    'numero_telephone': 'Telefõ namba',
    'ville_principale': 'Tẽng',
    'telephone': 'Telefõ',
    'adresse': 'Adres',

    // Erreurs de formulaire.
    'erreur_email_vide': 'Fo e-mail adres gʋls.',
    'erreur_email_invalide': 'E-mail adres ka sɩd ye.',
    'erreur_mot_de_passe_vide': 'Fo sʋgdg gʋls.',
    'erreur_mot_de_passe_court':
        'Sʋgdg na wao lɛtɛr 6 bɩɩ yɩɩd.',
    'erreur_mots_de_passe_differents':
        'Sʋgdg a yiib ka yembr ye.',
    'erreur_nom_complet': 'Fo yʋʋr fãa gʋls.',
    'erreur_telephone_invalide': 'Telefõ namba sɩd gʋls.',
    'erreur_numero_invalide': 'Namba sɩd gʋls.',
    'erreur_ville_vide': 'Fo tẽng gʋls.',
    'erreur_nom_garage': 'Garaz yʋʋr gʋls.',
    'erreur_adresse_garage': 'Garaz adres gʋls.',
    'erreur_adresse_invalide': 'Adres sɩd gʋls.',
    'erreur_latitude_invalide': 'Latitude ka sɩd ye.',
    'erreur_longitude_invalide': 'Longitude ka sɩd ye.',
    'erreur_coordonnees_invalides': 'GPS namba ka sɩd ye.',
    'erreur_specialite_vide': 'Tʋʋmdu buud a yembr sẽk.',

    // Erreurs générales (avec {erreur}).
    'erreur_inattendue': 'Yel sɩd kabe : {erreur}',
    'erreur_profil_non_enregistre':
        'Konto maana, la profil pa zãg ye : {erreur}',
    'erreur_position': 'Fo zĩig yãe ma tõe ye : {erreur}',
    'erreur_chargement_mecaniciens':
        'Mekanisẽb paas ma tõe ye : {erreur}',
    'erreur_charger_profil': 'Fo profil paas ma tõe ye : {erreur}',
    'erreur_modifier_disponibilite':
        'Beẽb yelg ma tõe ye : {erreur}',
    'erreur_enregistrer_modifications':
        'Yelg zãg ma tõe ye : {erreur}',
    'erreur_publier_avis': 'Yam kɩt ma tõe ye : {erreur}',
    'erreur_charger_avis': 'Yam paas ma tõe ye : {erreur}',
    'erreur_enregistrer_contact':
        'Gomde paasa, la a zãg ma tõe ye : {erreur}',

    // Erreurs de géolocalisation.
    'erreur_gps_desactive':
        'GPS pa tʋʋmd ye. GPS tʋʋm la lebg.',
    'erreur_gps_refusee': 'Zĩig yãe pa sẽk ye.',
    'erreur_gps_bloquee':
        'Zĩig yãe pʋgda. A yelg telefõ sɩd pʋgẽ.',

    // Erreurs d'ouverture d'applications.
    'erreur_ouvrir_telephone': 'Telefõ yaood ma tõe ye.',
    'erreur_ouvrir_whatsapp': 'WhatsApp yaood ma tõe ye.',
    'erreur_ouvrir_itineraire': 'Sor yaood ma tõe ye.',

    // Inscription.
    'infos_generales': 'Bãngr fãa',
    'je_suis': 'Mam ya:',
    'client': 'Kliyɛ',
    'mecanicien': 'Mekanisẽ',
    'infos_mecanicien': 'Mekanisẽ bãngr',
    'nom_garage': 'Garaz yʋʋr',
    'nom_mecanicien': 'Mekanisẽ yʋʋr',
    'adresse_garage': 'Garaz adres',
    'position_gps_garage': 'Garaz GPS zĩig',
    'gps_aide_manuelle':
        'Yao, GPS namba gʋls ne nugu. '
        'Karta zugu sẽk ye naag wa paas a poorẽ.',
    'latitude': 'Latitude',
    'longitude': 'Longitude',
    'specialites': 'Tʋʋmdu buud',
    'specialite_moto': 'Moto',
    'specialite_voiture': 'Looto',
    'specialite_camion': 'Kamiyõ',
    'specialite_collage_chaud': 'Fũug-kʋdg tʋʋm (collage)',
    'specialite_lavage': 'Pekr (lavage)',
    'horaires_habituels': 'Tʋʋm waakat',
    'horaires': 'Waakat',
    'horaires_ouverture': 'Yaood waakat',
    'horaires_non_renseignes': 'Waakat pa gʋls ye.',
    'ouverture': 'Yaood',
    'fermeture': 'Pʋgdg',
    'heure_ouverture': 'Yaood waakat',
    'heure_fermeture': 'Pʋgdg waakat',
    'disponible_maintenant': 'Mam beẽ yao',
    'je_suis_disponible': 'Mam beẽ yao',
    'disponible': 'A beẽ',
    'disponible_aide_oui': 'Kliyɛb na yã tɩ fo beẽ.',
    'disponible_aide_non': 'Fo ye tɩ fo pa beẽ ye.',
    'disponibilite': 'Beẽ',
    'mode_disponibilite': 'Beẽ soré',
    'mode_disponibilite_auto': 'Menga (waakat)',
    'mode_disponibilite_manuel': 'Mam nuga (mam sugda)',
    'mode_auto_aide':
        'Fo beẽ menga fo yaood waakat pʋgẽ.',
    'mode_manuel_aide':
        'Fo menga n yã waakat ning fo beẽ : fo beẽ fo wa '
        'waati, fo pa beẽ fo kẽn waati.',
    'pas_disponible': 'A pa beẽ',
    'ouvre_a_heure': 'A yaood {heure} la',
    'ferme_a_heure': 'A paga {heure} la',
    'disponibilite_auto_horaires':
        'Menga : {ouverture} – {fermeture}',
    'disponibilite_manuel_texte': 'Mam nuga',
    'modifier_disponibilite': 'Beẽ lebg',
    'securite_compte': 'Konto gũud',
    'inscription_consentement':
        'Fo konto maan, fo sẽkame tɩ fo bãngr na zãg '
        'tɩ MécanoBF tʋʋmde.',
    'compte_cree_succes': 'Konto maana sõma.',

    // Langue.
    'langue': 'Langue',
    'langue_francais': 'Farãse',
    'langue_dioula': 'Julakan',
    'langue_moore': 'Mòoré',
    'choisir_langue': 'Langue sẽk',
    'parametres': 'Paramɛtr rãmbã',
    'theme': 'Yalem',
    'theme_clair': 'Peelem',
    'theme_sombre': 'Sablga',
    'theme_systeme': 'Telefõ',
    'erreur_sauvegarde_langue':
        'Langue yɛlɛmana telefõ in na, nka a zãg ma tõe ye '
        'i ka konto pʋgẽ.',

    // Accueil et déconnexion.
    'deconnexion': 'Yit',
    'deconnexion_confirmation': 'Fo rɩt tɩ fo na yit sɩd-sɩda?',
    'annuler': 'Bas',
    'deconnecter': 'Yit',
    'se_deconnecter': 'Yit',
    'espace_mecanicien': 'Mekanisẽ zĩig',
    'profil_introuvable': 'Fo konto beẽ, la fo profil pa beẽ ye.',
    'profil_mecanicien_introuvable':
        'Fo mekanisẽ profil pa beẽ ye.',

    // Configuration Supabase.
    'config_supabase_manquante': 'Supabase sɩd pa beẽ ye',
    'config_supabase_aide':
        'Application sɩng ne SUPABASE_URL la '
        'SUPABASE_PUBLISHABLE_KEY.',

    // Carte et recherche.
    'mecaniciens_proches': 'Mekanisẽb sɩɩ fo tẽng pʋgẽ',
    'actualiser': 'A paaleg',
    'aucun_mecanicien_panne': 'Mekanisẽ a yembr pa yãe fo tẽng pʋgẽ.',
    'mecanicien_recommande': 'Mekanisẽ sɩɩ b sɩd',
    'voir_fiche_appeler': 'Fis ye la bʋʋl',
    'recherche_indice': 'Garaz wã mekanisẽ bao',
    'effacer': 'A pʋg',
    'tous': 'Fãa',
    'ouvert_maintenant': 'A yaood yao',
    'ouvert': 'A yaood',
    'ferme': 'A pʋgdga',
    'je_suis_en_panne': 'Mam be zãb pʋgẽ',
    'aucun_mecanicien_recherche':
        'Mekanisẽ a yembr pa bɛnd fo bao ma.',
    'fermer': 'Pʋg',
    'distance_km_de_vous': '{distance} km y fo zĩig',

    // Fiche du mécanicien.
    'fiche_mecanicien': 'Mekanisẽ fis',
    'appeler': 'Bʋʋl',
    'voir_itineraire': 'Sor ye',
    'distance': 'Zãag',

    // Avis.
    'avis_clients': 'Kliyɛb yam',
    'evaluer': 'Yam kɔ',
    'laisser_un_avis': 'Yam kɔ',
    'votre_note': 'Fo yam',
    'commentaire_facultatif': 'Gom-biis (ka tɩlɛ ye)',
    'avis_indice_commentaire': 'Fo yam fãa gʋls...',
    'publier': 'A kɩt',
    'avis_publie_merci': 'Barka, fo yam paasa.',
    'avis_contact_dabord':
        'Mekanisẽ wã bʋʋl wã WhatsApp tʋm fɔlɔ, '
        'tɩ fo na tõe yam kɔ.',
    'aucun_avis': 'Yam a yembr pa beẽ ye.',
    'whatsapp_message':
        'Ne y yibeogo, mam bʋʋl lame ka MécanoBF yĩnga.',

    // Espace mécanicien.
    'modifier_profil': 'Profil yelg',
    'modifier_mon_profil': 'M profil yelg',
    'enregistrer_modifications': 'Yelg zãg',

    // Jours de la semaine (noms complets).
    'jour_lundi': 'Tẽne',
    'jour_mardi': 'Talaata',
    'jour_mercredi': 'Larba',
    'jour_jeudi': 'Alamisa',
    'jour_vendredi': 'Arzuma',
    'jour_samedi': 'Sibiri',
    'jour_dimanche': 'Alahadi',

    // Jours de la semaine (abréviations).
    'jour_abr_lun': 'Tẽn.',
    'jour_abr_mar': 'Tal.',
    'jour_abr_mer': 'Lar.',
    'jour_abr_jeu': 'Alm.',
    'jour_abr_ven': 'Arz.',
    'jour_abr_sam': 'Sib.',
    'jour_abr_dim': 'Alh.',

    // Cartes hors-ligne (étape 6).
    'cartes_hors_ligne': 'Karte nina internet kãab pʋgẽ',
    'telecharger': 'Yik',
    'mettre_a_jour': 'Pʋg-yi',
    'supprimer': 'Loeg',
    'carte_telechargee': 'Karte yikame',
    'carte_non_telechargee': 'Karte pa yik ye',
    'taille_telechargee': 'Zãalga : {taille}',
    'nombre_tuiles': '{nombre} karte biisi',
    'telechargement_en_cours': 'Karte yikre n beoogo',
    'telechargement_termine': 'Karte yikre saame',
    'telechargement_annule': 'Karte yikre basame',
    'erreur_telechargement': 'Karte yikre pa toog ye : {erreur}',
    'pas_internet': 'Internet pa be',
    'pas_internet_telecharger':
        'Yaa internet sʋʋg n yi karte yik.',
    'ville_telechargee_succes': '{ville} karte yikame.',
    'ville_supprimee': '{ville} karte loegame.',
    'ville_mise_a_jour': '{ville} karte pʋg-yame.',
    'confirmer_supprimer_carte':
        'Fo ratame tɩ b loeg {ville} karte wa?',
    'confirmer_mettre_a_jour_carte':
        'Fo ratame tɩ b yik {ville} karte paalle wa? A na yõ waati bɩɩga.',
    'carte_ville_non_telechargee':
        'Zĩig ning karte pa yik ye, la internet pa be.',
    'telecharger_carte_ville': 'Zĩig ning karte yik',
    'proposer_carte_titre': 'Fo ratame tɩ b yik {ville} karte wa?',
    'proposer_carte_message':
        'Ni karte yikame, fo na tõog n ye mɛkanisɛnse {ville} pʋgẽ hali ni internet pa be.',
    'aucune_ville_telechargee': 'Tẽng aye karte pa yik ye.',
    'villes_burkina': 'Burkina Faso tẽnse',
    'hors_ligne_non_disponible_web':
        'Karte nina internet kãab pʋgẽ pa be internet zugu.',
    'progression_telechargement': '{actuel} / {total} karte biisi',
    'satellite_telecharge': 'Yĩngr foto rɩkame',
    'satellite_non_telecharge': 'Yĩngr foto ka rɩk ye',
    'satellite_hors_ligne_non_telecharge':
        'Tẽng kãnga yĩngr foto ka rɩk ye : plan la b wilgda.',
    'telechargement_plan': 'Plan',
    'telechargement_satellite': 'Yĩngr foto',
    'carte_plein_ecran': 'Kartã zãnga',

    // Abonnma (stap 8).
    'abonnement': 'Abonnma',
    'mon_abonnement': 'M abonnma',
    'plan_mensuel': 'Kiuugu paal',
    'statut_essai': 'Yelg fɔlɔ, ligdi pa sãnd ye',
    'statut_actif': 'A beẽ',
    'statut_expire': 'A saame',
    'statut_expire_bientot': 'A na sa sɩɩg n beoogo',
    'date_fin_abonnement': 'Abonnma saalg daar : {date}',
    'jours_restants': 'Daar {jours} sẽn beẽ',
    'jour_restant': 'Daar 1 sẽn beẽ',
    'abonnement_expire_message':
        'Fo abonnma saame. A paaleg tɩ b na le ye fo karte zugu.',
    'abonnement_expire_bientot_message':
        'Fo abonnma na sa daar {jours} pʋgẽ. A paaleg.',
    'prix_mensuel': 'FCFA {prix} / kiuugu',
    'montant_fcfa': 'FCFA {montant}',
    'montant_a_payer': 'Ligdi sẽn na yao',
    'renouveler': 'A paaleg',
    'renouveler_abonnement': 'M abonnma paaleg',
    'operateur_mobile_money': 'Mobile Money',
    'numero_mobile_money': 'Mobile Money namba',
    'numero_mobile_money_aide':
        'Namba ning fo sãnda ne (Orange Money bɩ Moov Money).',
    'reference_transaction': 'Sãnd namba',
    'reference_transaction_aide':
        'Namba ning fo paama SMS pʋgẽ sãnd poorẽ.',
    'erreur_reference_vide': 'Sãnd namba gʋls.',
    'envoyer_demande_paiement': 'M kosg toom',
    'demande_paiement_envoyee':
        'Fo kosg toomame. A na paaleg sãnd yaood poorẽ.',
    'historique_paiements': 'Sãnd sɩɩ kʋʋd',
    'aucun_paiement': 'Sãnd a yembr pa beẽ ye.',
    'paiement_en_attente': 'A beẽ teedg pʋgẽ',
    'paiement_valide': 'A sẽkame',
    'paiement_refuse': 'A pʋgdg',
    'paye_le': 'A sãndame {date} daar',
    'abonnement_non_trouve':
        'Abonnma pa yãe. Nedsob yao.',
    'validation_paiements': 'Sãnd sẽk',
    'aucun_paiement_en_attente':
        'Sãnd a yembr pa beẽ teedg pʋgẽ ye.',
    'acces_admin_seulement': 'Nedsob yao.',
    'valider': 'A sẽk',
    'refuser': 'A pʋg',
    'confirmer_valider_paiement':
        'Fo ratame tɩ b sẽk FCFA {montant} sãnd wa? Abonnma na yõ kiuugu 1.',
    'confirmer_refuser_paiement': 'Fo ratame tɩ b pʋg sãnd wa?',
    'paiement_valide_succes':
        'Sãnd sẽkame. Abonnma yõ kiuugu 1.',
    'paiement_refuse_succes': 'Sãnd pʋgdame.',
    'erreur_charger_abonnement': 'Abonnma pa yãe : {erreur}',
    'erreur_charger_paiements': 'Sãnd pa yãe : {erreur}',
    'erreur_envoyer_paiement': 'Kosg pa toom ye : {erreur}',
    'erreur_valider_paiement': 'Sẽk pa toog ye : {erreur}',

    // Mekanisẽb internet kãab pʋgẽ la GPS zĩig (stap 9).
    'mecaniciens_hors_ligne_date':
        'Internet pa be — mekanisẽb sẽn zãg {date} daar. Fo na tõog n bʋʋl la WhatsApp tʋm.',
    'position_gps_auto_titre': 'Fo zĩig na zãg a menga GPS fɛ',
    'position_gps_auto_message':
        'Kẽng fo tʋʋm zĩig fɔlɔ sɩɩ fo na maan konto. '
        'Fo sã n ta be, fo zĩig na zãg a menga fo telefõ GPS fɛ. '
        'Fo pa tõe n gʋls zĩig ne nugu ye.',
    'enregistrer_ma_position': 'M zĩig zãg',
    'position_enregistree': 'Zĩig zãgame',
    'coordonnees': 'Koordinɛw : {latitude}, {longitude}',
    'precision_gps': 'Sɩdga : mɛtɛr {metres} yembr',
    'reprendre_position': 'Zĩig lebg n zãg',
    'capture_position_en_cours': 'Fo zĩig bao n beoogo…',
    'erreur_position_manquante':
        'Zãg fo zĩig fɔlɔ ne GPS fo tʋʋm zĩig.',
    'erreur_position_gps': 'Fo zĩig yãe ma tõe ye : {erreur}',
    'mettre_a_jour_position': 'M zĩig paaleg',
    'position_mise_a_jour': 'Fo zĩig paalegame.',
    'confirmer_position': 'Zĩig ning sẽk',
    'erreur_enregistrer_position':
        'Fo zĩig zãg ma tõe ye : {erreur}',

    // Étape 10 — vérification des mécaniciens.
    'confirmer_position_bouton': 'M be m tʋʋm zĩig, m zĩig sẽk',
    'confirmer_position_message': 'Kẽng fo tʋʋm zĩig, GPS ne internet yeel, la dig butõ wã. Fo zĩig na zãg a menga fo sẽn be zĩig ning. Fo pa tõe n gʋls zĩig ne nugu ye.',
    'confirmer_position_succes': 'Fo zĩig sẽkame. Fo garaj bɛ ye kartã la zugu la lisi pʋgẽ sãnda.',
    'confirmer_position_succes_a_verifier': 'Fo zĩig sẽkame. Fo garaj na ye kartã la zugu sã n administrateur sẽk fo konto.',
    'confirmer_position_titre': 'M tʋʋm zĩig sẽk',
    'erreur_connexion_requise': 'Internet yeel la lebg n maan a yao.',
    'inscription_verification_info': 'Fo sã n maan fo konto, fo na gomd ne a dẽgd la, la fo garaj foto, la fo na sẽk fo zĩig fo tʋʋm zĩig.',
    'motif_refus_label': 'Yɛl : {motif}',
    'statut_a_verifier': 'B sẽk',
    'statut_en_attente': 'A be gũudm',
    'statut_refuse': 'B zãgse',
    'statut_verification': 'Sẽk',
    'statut_verifie': 'B sẽkame',
    'terminer': 'Baas',
    'verification_a_verifier_message': 'Fo gomd la fo foto tʋʋmame n kẽng administrateur nengẽ. A na ges-a la a sẽk fo konto. Fo tõe n kẽng taoore : sẽk fo zĩig fo tʋʋm zĩig.',
    'verification_a_verifier_message_espace': 'Administrateur gesda fo gomd la fo foto. Fo garaj na ye kartã la zugu sã n a sẽk fo konto la fo zĩig sẽkame.',
    'verification_a_verifier_titre': 'Sẽk be tʋʋmdẽ',
    'verification_assistant_nom': 'MécanoBF sõngd',
    'verification_cle_api_manquante': 'Sẽk menga pa tõe sãnda. Fo gomd la fo foto tõe n tʋʋm administrateur nengẽ.',
    'verification_continuer': 'M sẽk kẽng taoore',
    'verification_continuer_photo': 'Kẽng foto nengẽ',
    'verification_continuer_position': 'M zĩig sẽk m tʋʋm zĩig',
    'verification_en_attente_message': 'Baas sẽk wã tɩ fo ye kartã la zugu : gomd bilfu la fo garaj foto bal.',
    'verification_en_cours': 'Sõngd gesda fo gomd la fo foto…',
    'verification_envoyer_admin': 'Tʋʋm administrateur nengẽ',
    'verification_erreur': 'Sẽk pa tõe n maan ye : {erreur}',
    'verification_erreur_reseau': 'Internet ka be ye. Internet yeel la lebg n maan a yao.',
    'verification_etape_discussion': 'Sẽk — gomd',
    'verification_etape_photo': 'Sẽk — garaj foto',
    'verification_limite_atteinte': 'Sẽk menga sɛb sẽkame rũnd. Fo gomd la fo foto tõe n tʋʋm administrateur nengẽ.',
    'verification_modele_indisponible': 'Sẽk tʋʋmd pa tõe sãnda. Lebg n maan a yao.',
    'verification_photo_choisir': 'Yaook galerie pʋgẽ',
    'verification_photo_envoyee': 'Foto sʋrlem tɩ b tʋʋm.',
    'verification_photo_envoyer': 'Tʋʋm tɩ b sẽk',
    'verification_photo_manquante': 'Yaook wala yaook foto fɔlɔ fo garaj.',
    'verification_photo_message': 'Yaook fo tʋʋm zĩig foto : b na ges tɩ ya garaj yɛ (tʋʋm bũmb, moto wala loorẽ sẽn be labgẽ, yʋʋr sɛb). Administrateur bal n gesda foto.',
    'verification_photo_prendre': 'Yaook foto',
    'verification_photo_titre': 'Fo garaj foto',
    'verification_photo_trop_lourde': 'Foto zɩɩdame. Yaook foto sẽn ka zɩɩd 8 Mo.',
    'verification_question_1': 'Fo labgda bũmb ning yʋʋm wʋsg : moto, loor, kamiyõ ? Koeeg lebge.',
    'verification_question_2': 'Fo tʋʋmda bũmb ning daar fãa fo garaj pʋgẽ ?',
    'verification_question_3': 'Ned sẽn wa ne moto sẽn pa wʋkd. Fo gesda bũmb ning fɔlɔ, la bõ yĩnga ?',
    'verification_question_4': 'Panne sẽn ya toog sẽn fo labg ka baas, togs-a, la fo maan-a woto.',
    'verification_question_suivante': 'Sõk-to sẽn pʋgd',
    'verification_refaire': 'Sẽk lebg n maan',
    'verification_refuse_message': 'Sẽk pa tõe n wilg tɩ fo ya mɛkanisiyẽ ye. Yɛl : {motif} Fo tõe n sẽk lebg n maan ne gomd wʋsg.',
    'verification_refuse_message_espace': 'Sẽk pa wilg tɩ fo ya mɛkanisiyẽ ye. Fo tõe n sẽk lebg n maan ne gomd wʋsg.',
    'verification_refuse_titre': 'Sẽk zãgse',
    'verification_reponse_trop_courte': 'Koeeg gomd wʋsg bilfu (gomd bĩis).',
    'verification_terminer_plus_tard': 'M na maan-a yao',
    'verification_titre': 'Mɛkanisiyẽ sẽk',
    'verification_verifie_message': 'Sẽk baasame : fo ya mɛkanisiyẽ yɛ. Kẽng taoore : sẽk fo zĩig fo tʋʋm zĩig.',
    'verification_verifie_message_espace': 'Fo konto sẽkame. Fo garaj bɛ ye kartã la zugu la lisi pʋgẽ.',
    'verification_verifie_position_message': 'Fo konto sẽkame. A kelg n ya tɩ fo sẽk fo zĩig fo tʋʋm zĩig tɩ fo ye kartã la zugu.',
    'verification_verifie_titre': 'Konto sẽkame',
    'verification_votre_reponse': 'Fo gomd…',
    'position_inconnue_ville': 'Zĩig meng ka mi ye — {ville} mɛkanisiyẽ rãmb la b wilgda.',
    'reessayer': 'Lebaas n lebg n ges',
  };
}
