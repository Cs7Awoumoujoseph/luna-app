// Prépare le projet Android après `flutter create` :
//   - autorise Internet dans la version « release » (indispensable pour contacter le serveur)
//   - nomme l'application « Luna »
// Utilisation : dart run tool/setup_android.dart
import 'dart:io';

void main() {
  final f = File('android/app/src/main/AndroidManifest.xml');
  if (!f.existsSync()) {
    stderr.writeln('android/ introuvable. Lancez d’abord : flutter create --platforms=android --org com.luna --project-name luna .');
    exit(1);
  }
  var s = f.readAsStringSync();
  if (!s.contains('android.permission.INTERNET')) {
    s = s.replaceFirst('<application', '<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>\n    <application');
  }
  s = s.replaceFirstMapped(RegExp(r'android:label="[^"]*"'), (m) => 'android:label="Luna"');
  f.writeAsStringSync(s);
  stdout.writeln('AndroidManifest.xml mis à jour (Internet + nom Luna).');
}
