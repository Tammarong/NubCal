# NubCal

A personal Android app for logging meals, tracking steps and asking for workout or nutrition ideas. NubCal stores profile settings, confirmed meals and step snapshots in SQLite on the phone. It uses no sign-in or cloud database.

## Run the Android preview

Use Flutter 3.47 with the Android SDK and a connected Android device or emulator. Android 8 and later can open the app. Walking uses the built-in Health Connect service on Android 14 and later.

```sh
cd apps/mobile
flutter pub get
flutter run --dart-define=NUBCAL_FIXTURE_AI=true
```

Tap **+**, choose **Add Food via Photo**, then **Try sample meal** for a fixture you can edit and save. Open AI Coach from the hexagon on Home and choose **Workout** or **Nutrition** to try a sample reply. Add `--dart-define=NUBCAL_FIXTURE_STEPS=true` for sample steps. Sample step data stays separate from personal records.

Manual meals work offline. Choose an entry in the included starter catalog or enter calories per 100 g from a recipe or label. Catalog values are approximate. Photo analysis proposes food names and portions, then the app calculates calories after review. When an estimate does not match the starter catalog, enter its calorie density manually.

## Use Gemini 3.5 Flash-Lite

Run the Rust API on the development computer. By default it runs in fixture mode on `127.0.0.1:8787`. For live testing, use a Google AI Studio **Free Tier** project and set `GEMINI_API_KEY` in the server's environment. Set `NUBCAL_AI_MODE=gemini` to enable requests. The default `GEMINI_MODEL` is `gemini-3.5-flash-lite`.

```sh
cargo run --manifest-path services/api/Cargo.toml
adb reverse tcp:8787 tcp:8787
cd apps/mobile
flutter run --dart-define=NUBCAL_API_ORIGIN=http://127.0.0.1:8787
```

The HTTP bridge is restricted to loopback in debug builds. Use food-only photos and fictional information in Coach prompts during Free Tier testing. The app strips image EXIF before sending the photo. If the API returns a quota error, switch to manual entry or retry the preserved Coach draft later. The server never logs photo or prompt contents.

## Build and checks

```sh
cd apps/mobile
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug --dart-define=NUBCAL_FIXTURE_AI=true
```

Run `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings`, and `cargo test` in `services/api`. For a personal release, create your own Android signing key and configure a private `apps/mobile/android/key.properties` with `storeFile`, `keyAlias`, `keyPassword` and `storePassword`. Reuse the same key for updates. The standalone Android release supports local logging and Walking. The AI development bridge requires a debug build and USB forwarding.

## Levels, quests and medals

The globe on Home has three pages: calories, steps and a 3D plant that grows as you level up. Swipe to the plant and tap it to open **Your Progress**, with today's quests, your streak and your medals.

| Activity | XP |
| --- | --- |
| Log a meal | 10 each, up to 3 a day |
| Log 3 different foods in a day | 15 |
| Walk | 1 per 200 steps, up to 50 a day |

Points come only from logging, variety and walking. Calories never affect them, so eating less earns nothing. Everything is calculated from the local log, so there is no extra table and past records count. The rules are in `lib/domain/use_cases/game_rules.dart`.

The 3D scenes are drawn by a small mesh renderer in `lib/ui/core/scene3d`, with no native plugin or downloaded assets. Drag a scene sideways to turn it, or tap an earned medal to spin it. Scenes stop moving when idle and respect the system setting that removes animations.

## Look and feel

Colors, type and shared shapes live in `lib/ui/core/theme/theme.dart` and `lib/ui/core/widgets`. Labels and numbers use Rethink Sans; choices and sentences use PT Serif. Both fonts are bundled in `apps/mobile/assets/fonts` under the SIL Open Font License, with their license texts.

## App structure

The app uses MVVM with Riverpod. Dependencies point inward to `domain`, and `test/architecture_test.dart` checks this.

```text
apps/mobile/lib
  app/      app widget, routes and tab shell
  di/       connects each contract to its implementation
  domain/   models, repository and service contracts, use cases (plain Dart)
  data/     SQLite, Health Connect, photo picker, Gemini proxy and fixtures
  ui/
    core/       theme, shared widgets, shared state and the 3D renderer
    <feature>/  view_models/ hold state and actions, views/ hold widgets
```

A view watches its ViewModel and calls methods on it. A ViewModel uses repositories, services and use cases, and never imports widgets. To replace a data source, implement its contract and change one provider in `di/dependencies.dart`.
