# Diary app (working name)

An offline-first Flutter diary. Anyone can write, draw, add photos, speak an
entry and have it read aloud, for free. The premium **My Lesson** feature
turns those entries into insights and weekly, monthly and yearly reports.

"Diary" is a placeholder until the brand is chosen. To rename, change
`lib/app/app_config.dart`, `android:label` in
`android/app/src/main/AndroidManifest.xml`, and `CFBundleDisplayName` in
`ios/Runner/Info.plist`. The Android application id and iOS bundle id are
`com.yashkavaiya.diary_app`; change them before the first store upload,
because they can't change afterwards.

## What works in this first version

| Area | Status |
|------|--------|
| Timeline of entries, newest first, with mood, snippets and thumbnails | Working |
| Entry editor mixing text, drawings, photos and dictated text in one entry | Working |
| Mood check-in (5 faces) and activity chips | Working |
| Drawing canvas: colours, stroke width, eraser, undo, redo, saved as vector JSON | Working |
| Photos from the gallery or camera, resized to 1600 px, kept in the app's private folder | Working |
| Speech-to-text with the phone's recogniser (short dictation) | Working |
| Read an entry aloud (text-to-speech) | Working |
| Encrypted local database (drift + SQLite3MultipleCiphers, key in Keystore/Keychain) | Working |
| Outbox table that queues every change for the future sync engine | Working |
| My Lesson: entry count, streak, average mood, mood vs activity patterns | Working, computed on the phone |
| My Lesson weekly letter written by Gemini | Not yet (needs Firebase) |
| Subscriptions (RevenueCat) | Not yet; a developer toggle in Settings stands in |
| Sign-in, encrypted cloud backup, app lock, export | Not yet |

## Architecture

Feature-first folders, Riverpod (with code generation) for state, go_router
for navigation, and drift as the on-device source of truth.

```
lib/
  app/            app shell, router, theme, working config
  core/database/  drift tables, encrypted connection, provider
  core/security/  database key in the platform keystore
  features/
    entries/      domain models (entry, blocks) and repository
    timeline/     home screen
    editor/       entry editor, mood picker
    drawing/      stroke model, canvas, thumbnails
    media/        photo picking and storage
    voice/        speech-to-text and text-to-speech services
    my_lesson/    on-device stats, entitlement, insights screen
    settings/
```

An entry is a container of ordered blocks (`text`, `drawing`, `image`,
`transcript`), stored as type plus JSON payload, so one entry can mix every
mode.

## Develop

```
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # after changing tables or providers
flutter analyze
flutter test
flutter run
```

Generated `*.g.dart` files are committed; CI fails if they are out of date.

## CI builds

`.github/workflows/build.yml` runs on every push to `main`, on pull requests
and by hand (Actions → Build → Run workflow). It:

1. Analyzes and tests the code.
2. Builds a release APK on Ubuntu → artifact `diary-app-android-apk`.
3. Builds an unsigned iOS app on macOS and zips it as an `.ipa` →
   artifact `diary-app-ios-unsigned`.

4. On pushes to `main`, publishes both files as a GitHub release
   (`build-<run number>`). The newest APK is always at
   `https://github.com/Yash-Kavaiya/flutter-diary-app/releases/latest/download/diary-app.apk`
   (the repo is private, so you must be signed in to GitHub to download).

They are also in the workflow run's **Artifacts** section. The APK installs
on any Android phone (allow installs from unknown sources). The iOS file is
unsigned, so it can't be installed until it's signed.

### What to add later for signed store builds

Nothing secret is in this repo. For signed builds, add these as GitHub
Actions secrets and extend the workflow:

- **Android (Play Store):** an upload keystore (`ANDROID_KEYSTORE_BASE64`,
  `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`),
  a `signingConfigs.release` block in `android/app/build.gradle.kts`, and
  `flutter build appbundle` for an `.aab`.
- **iOS (TestFlight / App Store):** an Apple Developer account, a
  distribution certificate (`.p12` + password), a provisioning profile for
  the bundle id, and an App Store Connect API key; then `flutter build ipa`
  with an `ExportOptions.plist`.
- **Firebase (later phase):** `google-services.json` and
  `GoogleService-Info.plist` per environment, kept out of git and written in
  CI from secrets.

## Next steps from the plan

App lock, export and delete-all, Google sign-in with encrypted backup,
per-entry AI tagging, the Gemini weekly letter through Cloud Functions in
asia-south1, and the paywall with a 7-day trial.
