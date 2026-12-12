# MediFlow Mobile · Medic-Center Nürnberg

Independent Flutter work sample for the Medic-Center Nürnberg application process. This prototype explores how reception staff can track arrivals and call the next person from a phone. It is not an official product or a clinical system.

## Try the first workflow

On the mobile feature branch, open the waiting room and advance ticket A12 from waiting to called, then to completed. Check the counters and undo the last change. All tickets are fictional. Restarting resets the queue. No network, accounts or API keys are required at runtime.

## Run locally

Use stable Flutter with Dart 3.8+ and an Android emulator or iOS simulator (macOS with Xcode). Generate the native runners once if absent, keeping the existing Dart sources.

```sh
cd app
flutter create --no-pub --platforms=android,ios --org dev.ermert --project-name mediflow .
flutter pub get
flutter analyze
flutter test
flutter run
```

Open the app directory in IntelliJ IDEA with the Flutter plugin. Select a device and run lib/main.dart.

## Repository

- **app/** — Flutter client and tests. Material 3 adapts to system brightness. Riverpod owns the in-memory queue.
- **docs/** — scope, design decisions and review scenarios.
- **session-logs/** — sanitized records of actual development sessions.
- **.github/** — automated checks and review template.

Planned next steps include local persistence and location switching. No backend or AI service is connected. Keep this repository private until explicitly cleared for publication. No distribution license has been granted.
