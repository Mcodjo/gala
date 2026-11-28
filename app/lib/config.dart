/// Adresse de l'API. 10.0.2.2 = machine hote vue depuis l'emulateur Android.
/// Pour changer : flutter run --dart-define=API_BASE=https://mon-serveur/api
const apiBase = String.fromEnvironment('API_BASE', defaultValue: 'http://10.0.2.2:8000/api');
