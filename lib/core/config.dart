/// Adresse de l'API (backend Django hébergé sur Render).
/// Pour la changer sans modifier le code :
///   flutter build apk --release --dart-define=API_URL=https://mon-serveur/api/v1
const String kApiBase = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://sopk-cycle-api-render.onrender.com/api/v1',
);
const String kAppName = 'Luna';
