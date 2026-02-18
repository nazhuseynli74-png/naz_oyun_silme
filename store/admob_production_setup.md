# AdMob Production Setup

## 1) Replace Test App IDs in Native Files

### Android
File: `android/app/src/main/AndroidManifest.xml`
Replace:
`ca-app-pub-3940256099942544~3347511713`
with your real Android App ID.

### iOS
File: `ios/Runner/Info.plist`
Replace:
`ca-app-pub-3940256099942544~1458002511`
with your real iOS App ID.

## 2) Set Rewarded Unit IDs via dart-define
Create `config/admob_prod.json` from `config/admob_prod.example.json` and fill real values.

Run:
```bash
flutter run --dart-define-from-file=config/admob_prod.json
```

Release:
```bash
flutter build appbundle --release --dart-define-from-file=config/admob_prod.json
```

## 3) Validate Before Publish
- Rewarded ad loads on Android release build.
- Rewarded ad loads on iOS release build.
- No test ads in production.
- Ad requests visible in AdMob dashboard.
