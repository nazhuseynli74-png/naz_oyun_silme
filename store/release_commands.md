# Release Commands

## Android App Bundle
```bash
flutter clean
flutter pub get
flutter build appbundle --release ^
  --dart-define-from-file=config/admob_prod.json
```

## Android APK (internal test)
```bash
flutter build apk --release ^
  --dart-define-from-file=config/admob_prod.json
```

## Quick Run (production IDs)
```bash
flutter run --dart-define-from-file=config/admob_prod.json
```

## If Build Fails with GradleWrapperMain
```bash
cd android
.\gradlew.bat -v
```
If it still fails, copy project to an ASCII-only path (example `C:\flutter-projects\word_master`) and build again.
