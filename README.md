# nitro_type_coverage

An integration-test plugin for the [Nitrogen](https://github.com/shreemanarjunsahu/nitro_ecosystem) code generator. It exercises every type, annotation, and platform path the generator supports, from simple scalars to `@NitroVariant`, `@NitroResult`, and `@NitroOwned`, and verifies them end to end on Android, iOS, macOS, Windows, Linux, and web.

The package core is pure Dart. Flutter is only used by the example application and by the `flutter.plugin` metadata that Flutter tooling reads. The same plugin also runs under DartNative on Android and iOS.

## Architecture

- `lib/` contains the pure Dart core: the Nitrogen specs, generated FFI bindings, platform shims, and public exports. It does not import `package:flutter` or `dart:ui`.
- `android/` contains the Kotlin implementations, a host-neutral `NitroTypeCoveragePlugin` that implements only `FlutterPlugin`, and a self-contained Groovy Gradle module.
- `ios/` contains the Swift implementations and generated bridges. The implementation classes adopt the generated `NitroTypeCoverageImplementationProvider` and `TcSecondImplementationProvider` protocols and register through the generated registries, so no Flutter plugin class is required.
- `macos/` uses the shared C++ implementation through `NativeImpl.cpp`; its bridge auto-registers on library load.
- `src/` contains the shared C++ implementation plus the Apple and desktop sources. `linux/` and `windows/` carry their own desktop C++ implementations. `web/src/` carries the WASM implementation.
- `assets/web/` holds the built WASM modules used by the Flutter web example.
- `example/` is the Flutter demo application and integration-test suite.

## Supported platforms

| Host | Android | iOS | macOS | Windows | Linux | Web |
|---|---|---|---|---|---|---|
| Flutter | yes | yes | yes | yes | yes | yes |
| DartNative | yes, build verified | yes, build verified | no | no | no | no |

## DartNative support

DartNative apps can depend on the pure Dart core directly:

```yaml
dependencies:
  dartnative: ^1.0.0
  dartnative_ios: ^1.0.0
  dartnative_android: ^1.0.0
  nitro: ^1.1.0
  nitro_type_coverage: ^0.0.1
```

Call `DartNativePluginRegistrant.registerAll()` before using the API:

```dart
import 'package:dartnative/dartnative.dart';
import 'package:nitro_type_coverage/nitro_type_coverage.dart';

import 'dartnative_plugin_registrant.dart';

void main() {
  DartNativePluginRegistrant.registerAll();
  runApp(const MyApp());
}
```

On Android, `NitroTypeCoveragePlugin` loads the native libraries, registers the generated JNI factories with the application context, and tracks the foreground Activity through `Application.ActivityLifecycleCallbacks`. It does not use `ActivityAware` or Flutter result listeners. On iOS, `NitroTypeCoverageModuleImpl` and `TcSecondModuleImpl` are marked with `@objc` and conform to the generated implementation provider protocols; the generated registries discover and register them without a Flutter plugin registrar.

DartNative limitations for this package:

- DartNative targets Android and iOS. The macOS, Windows, Linux, and web targets are Flutter or standalone Dart paths.
- `@NitroEntryPoint` background jobs and OS-driven Patrol tests depend on the Flutter engine embedding. They are covered by the Flutter integration suite, not by the DartNative build probe.
- Web support loads the WASM modules through Flutter assets, so it is not available in DartNative apps.

## Nitro 1.1.0 changes

All constraints target `nitro`, `nitro_generator`, `nitro_annotations`, and `nitrogen_cli` 1.1.0.

- `DateTime` crosses the bridge as `int64_t` microseconds since the Unix epoch on every path: sync, `@nitroAsync`, `@nitroNativeAsync`, callbacks, streams, struct fields, native, and web.
- Generated C and C++ identifiers are module-scoped, and generated headers are safe to include after Foundation or UIKit imports. Hand-written C++ and Swift code uses the scoped names and regenerated signatures.
- Custom codecs use the unified `NitroByteCodec<T>` contract with `NitroWireCodec<T>`, while `NitroFfiCodec<T>` remains the native alias.
- Generated bridges were refreshed with `nitrogen generate`, and platform files were synced with `nitrogen link`.

## Repository layout

```
nitro_type_coverage/
├── lib/
│   ├── nitro_type_coverage.dart
│   ├── nitro_type_coverage_bindings_generated.dart
│   └── src/
│       ├── nitro_type_coverage.native.dart
│       ├── tc_second.native.dart
│       ├── tc_shared.native.dart
│       └── generated/
│           ├── swift/
│           ├── kotlin/
│           ├── cpp/
│           ├── cmake/
│           └── web/
├── android/src/main/kotlin/nitro/nitro_type_coverage/
├── ios/Classes/
├── macos/Classes/
├── src/
├── linux/src/
├── windows/src/
├── web/src/
├── example/
└── scripts/
```

## Verification commands

Run Dart analysis and unit tests in the package root:

```sh
dart pub get
nitrogen generate
nitrogen link
dart analyze
dart test
```

Build the web modules and run both browser compilers from the package root:

```sh
./web/build_web.sh
dart test -p chrome
dart test -p chrome -c dart2wasm
```

Run Flutter analysis and release builds in `example/`:

```sh
flutter analyze
flutter test
flutter build macos --release
flutter build apk --release
flutter build ios --release --no-codesign
```

Build a DartNative probe application that depends on this package by path:

```sh
dn pub get
dn build apk --debug
dn build apk --release
dn build ios --debug --simulator
dn build ios --release --no-codesign
```

## Integration tests and release smoke checks

`scripts/run_tests.sh` regenerates bridges, runs `nitrogen link`, detects available devices, and runs the integration tests. Device runs require a connected emulator, simulator, or physical device.

`example/lib/release_smoke_main.dart` is a headless release target for checking the release bridge on a device:

```sh
cd example
flutter run --release -d <device> -t lib/release_smoke_main.dart
```

Watch for `TC_RELEASE|OK` on macOS or Android. On iOS, copy `Documents/tc_release_smoke.txt` from the app container with `xcrun devicectl`.

## Coverage areas

- Scalar types, nullable scalars, and multi-parameter methods in sync and async forms.
- All ten `TypedData` variants, zero-copy buffers, and nullable typed data.
- `@HybridStruct` flat and non-flat layouts, nested structs, nullable scalar fields, and WASM field slots.
- `@HybridRecord`, nested and deep records, records with enum fields, typed-data fields, and `@NitroTuple`.
- `@HybridEnum`, `@NitroVariant`, `@NitroResult`, `@NitroOwned`, `@NitroVariant` streams, and `Map` and `NitroAnyMap` values.
- `@nitroAsync`, `@nitroNativeAsync`, `@nitroFast`, `@NitroStream` backpressure modes, callbacks, properties, and annotated getters.
- `@NitroEntryPoint` background jobs: entry points taking every parameter kind, persistence, failure propagation, and streams.

## License

MIT. See `LICENSE`.
