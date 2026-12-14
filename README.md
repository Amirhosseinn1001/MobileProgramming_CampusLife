# CampusLife

Offline academic planner for Android, built with Flutter. No account or backend is required.

## Features

- Manage courses, class sessions, deadlines, personal events and multi-phase projects.
- Browse a Solar Hijri calendar and weekly schedule.
- Switch between Persian and English and review archived terms.
- Schedule local reminders for unfinished activities (Android notification permission required).

## Run locally

Install Flutter stable with the Android SDK and a compatible JDK. Run `flutter doctor` and connect an Android device or emulator.

```sh
flutter pub get
flutter test
flutter run
```

## Build and release

`flutter build apk --release` produces `build/app/outputs/flutter-apk/app-release.apk`. The Android workflow tests and builds on pushes to `main`. Pushing `v1.0.0` publishes the APK to GitHub Releases after a successful build. Signing follows the Android Gradle configuration; this is a coursework build, not a Play Store distribution.

## History and credits

Earlier commits were imported in order from saved development snapshots, not backdated. `v0.7.0` marks a Dart source milestone before the Android host was imported. Use `main` or `v1.0.0` for Android builds.

Design reference: FigCraft. Bundled font notices and license files are under `assets/`.
