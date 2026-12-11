# Préparation + construction de l'APK (Windows PowerShell).
$ErrorActionPreference = "Stop"
if (-not (Test-Path android)) {
  flutter create --platforms=android --org com.luna --project-name luna .
}
dart run tool/setup_android.dart
flutter pub get
dart run flutter_launcher_icons
flutter build apk --release
Write-Host ""
Write-Host "APK : build\app\outputs\flutter-apk\app-release.apk"
