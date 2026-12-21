# MécanoBF

**Trouver un mécanicien près de vous, au Burkina Faso.**

Application Flutter + Supabase : carte des mécaniciens autour de soi
(OpenStreetMap), liste triée par distance, appel / WhatsApp / itinéraire,
bouton « Je suis en panne », avis et notes, espace mécanicien, abonnements
payés par Mobile Money, langues français / dioula / mooré, cartes
hors-ligne par ville, vérification des mécaniciens par IA (discussion +
photo du garage) puis confirmation GPS sur place.

## Construire l'APK

À chaque push sur `main`, GitHub Actions construit l'APK
(voir `.github/workflows/build-apk.yml`). L'APK est disponible :

- comme artefact du workflow (« mecanobf-debug-apk » et
  « mecanobf-release-arm64-apk ») ;
- dans le dossier `build-output/` du dépôt, avec un fichier
  `build-status.txt` qui indique SUCCESS ou FAILURE.

## Configuration (vraies valeurs)

L'application lit sa configuration avec `--dart-define` (jamais de clé
en dur dans le code) :

- `SUPABASE_URL` : URL du projet Supabase MécanoBF.
- `SUPABASE_PUBLISHABLE_KEY` : clé publique (publishable) Supabase.
- `OPENROUTER_API_KEY` : clé OpenRouter pour la vérification IA des
  mécaniciens (modèles gratuits).

Tant que ces valeurs ne sont pas les vraies, l'application démarre sur
son écran « configuration manquante ».

Pour les mettre en place : créer le projet Supabase MécanoBF, appliquer
les migrations `supabase/migrations/001` à `006`, puis renseigner les
vraies valeurs dans les secrets GitHub et dans le workflow.

## Compiler en local

```sh
flutter pub get
flutter analyze
flutter build apk --debug \
  --dart-define=SUPABASE_URL=https://votre-projet.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=votre-cle-publique \
  --dart-define=OPENROUTER_API_KEY=votre-cle-openrouter
```
