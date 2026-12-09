/// Working values that are easy to change once the product decisions are made.
///
/// The app name is a placeholder until the brand is chosen. Change it here,
/// in `android/app/src/main/AndroidManifest.xml` (android:label) and in
/// `ios/Runner/Info.plist` (CFBundleDisplayName).
class AppConfig {
  const AppConfig._();

  static const appName = 'Diary';

  /// Name of the premium feature.
  static const premiumName = 'My Lesson';

  /// Default journal created on first run.
  static const defaultJournalName = 'Personal';
}
