// App configuration.
//
// The backend URL can be changed at build/run time without editing code:
//   flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000
//   flutter run -d <phone> --dart-define=API_BASE_URL=http://192.168.x.x:8000
// (On a phone, use the PC's LAN IP and start uvicorn with --host 0.0.0.0.)
const String apiBaseUrl =
    String.fromEnvironment('API_BASE_URL', defaultValue: 'http://127.0.0.1:8000');

const String appVersion = '1.0.0';
