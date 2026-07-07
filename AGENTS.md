# sl3 — AGENTS.md

## What this is

A Flutter app that calculates US military (Air Force) retired pay — High-3 and BRS. It uses a static pay table (2023–2026) in `lib/paytbl.dart`.

## Entrypoints & layout

- `lib/main.dart` → `PaySimulatorApp` → `PayLookupScreen`
- `lib/paytbl.dart` — grade constants, TIS column indices, pay table data
- `test/widget_test.dart` — **stale** (references `MyApp` which no longer exists)

## Commands

```sh
flutter run               # launch on connected device/emulator
flutter test              # run all tests
flutter analyze           # lint + static analysis
flutter build apk         # Android release build
flutter build ios         # iOS release build
flutter pub get           # install dependencies
flutter pub upgrade       # upgrade dependencies
flutter pub outdated      # check for outdated deps
```

## App icon

Defined in `pubspec.yaml` under `flutter_launcher_icons`; source file is `icon/appicon.png`. Regenerate with:

```sh
dart run flutter_launcher_icons
```

## Known gotchas

- The widget test in `test/widget_test.dart` is the default Flutter counter template and will fail — it needs updating to match the current UI.
- The pay table covers 2023–2026. Years beyond `latestPayTableYear` (2026) are projected at 3% annually (`assumedAnnualRaise` in `lib/main.dart:76`).
- TIS (time-in-service) thresholds use strict `>` comparison (`tisYearsAsOf` in `lib/main.dart:62`).

## Pay table format

Each row: `[YYYYMMDD, gradeIdx, UNDER2, OVER2, ..., OVER40, SPECIAL, CAP]`. Values are monthly pay in cents (`-1` = not applicable for that grade/TIS combo).
