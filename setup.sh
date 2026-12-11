#!/usr/bin/env bash
# Préparation + construction de l'APK (Linux / macOS / Git Bash).
set -e
if [ ! -d android ]; then
  flutter create --platforms=android --org com.luna --project-name luna .
fi
dart run tool/setup_android.dart
flutter pub get
dart run flutter_launcher_icons
flutter build apk --release
echo
echo "APK : build/app/outputs/flutter-apk/app-release.apk"
