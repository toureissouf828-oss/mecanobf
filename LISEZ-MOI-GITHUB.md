# Construire l'APK sur GitHub

1. Supabase : créer un projet, puis exécuter les fichiers de `supabase/migrations/` de 001 à 007 (SQL Editor).
2. GitHub : créer un dépôt **privé**, puis y mettre tout le contenu de ce dossier, y compris `.github`.
3. Dépôt > Settings > Secrets and variables > Actions > New repository secret :
   `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `OPENROUTER_API_KEY`.
4. Onglet Actions > Construire l'APK MécanoBF > Run workflow.
5. À la fin, télécharger `mecanobf-apk` (section Artifacts), décompresser, installer.

Ne pas partager l'APK publiquement : la clé OpenRouter y est incluse.
