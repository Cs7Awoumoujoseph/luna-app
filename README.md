# Luna — application Android (Flutter)

Version Flutter du front Vue « Luna » (suivi du cycle et du SOPK).
Elle parle au même serveur : `https://sopk-cycle-api-render.onrender.com/api/v1`
(modifiable dans `lib/core/config.dart` ou avec `--dart-define=API_URL=...`).

## Obtenir l'APK à installer sur les téléphones

Prérequis : Flutter (stable) et le SDK Android (Android Studio), `flutter doctor` sans erreur sur « Android toolchain ».

```bash
# Linux / macOS / Git Bash
./setup.sh
# Windows PowerShell
./setup.ps1
```

Le script : crée le dossier `android/` (`flutter create`), autorise Internet et nomme l'app « Luna »,
installe les dépendances, génère l'icône, puis construit l'APK.

Résultat : `build/app/outputs/flutter-apk/app-release.apk`
(ajoutez `--split-per-abi` à `flutter build apk` pour des fichiers plus légers).

Installer sur un téléphone : envoyez l'APK (WhatsApp, Drive, câble USB…), ouvrez-le et autorisez
« Installer des applications inconnues » pour l'application utilisée. Aucun Play Store nécessaire.
Pour tester en direct sur un téléphone branché : `flutter run --release`.

## Mode hors ligne

- La **première connexion** nécessite Internet (création / connexion du compte, chargement des listes).
  Ensuite l'application s'ouvre et fonctionne **sans réseau** tant que la session est enregistrée.
- Hors ligne, on peut : voir l'accueil et la prédiction (calculée sur le téléphone), le calendrier,
  l'historique des cycles, saisir règles / flux / humeurs / symptômes / observations SOPK, modifier le profil,
  lire les statistiques (calculées sur le téléphone) et les articles déjà préchargés.
- Les saisies hors ligne sont mises en file d'attente (icône horloge + bandeau) et **envoyées automatiquement**
  au retour du réseau, à l'ouverture de l'app et toutes les 30 s. Tirer l'écran vers le bas force la synchronisation.
- Nécessitent Internet : connexion / inscription, assistant IA, mot de passe, suppression du compte,
  activation / pause du suivi SOPK, espace de gestion, recherche d'articles non préchargés.
- Si le serveur refuse une saisie (règle de validation), elle est annulée, un message s'affiche
  et les données sont rechargées depuis le serveur.
- Se déconnecter efface les données locales (une confirmation avertit s'il reste des saisies non envoyées).

Le serveur gratuit Render « s'endort » : la première requête peut prendre jusqu'à une minute.

## Structure

- `lib/data/` : API (jetons + rafraîchissement), base locale JSON, `repo.dart` (miroir + file d'attente), calculs hors ligne.
- `lib/ui/` : design (icônes, cartes, boutons, feuilles, barre flottante) repris de `styles.css`.
- `lib/screens/` : un fichier par groupe d'écrans, équivalents des vues Vue.
- Polices : Fraunces et Plus Jakarta Sans (téléchargées puis mises en cache au premier lancement).

## Non repris du front Vue

- Connexion avec Google (nécessite une configuration OAuth Android propre).
