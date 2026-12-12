/// Base URL of the MediTrack API. Override at build/run time:
/// `flutter run --dart-define=API_BASE_URL=https://your-app.vercel.app`
/// The default works on a USB-connected phone after `adb reverse tcp:3000 tcp:3000`.
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:3000',
);
