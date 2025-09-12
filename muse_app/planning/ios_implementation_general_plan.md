## Goal
Add full iOS support that mirrors the current Android app’s behavior and public Dart API, reusing the same `MuseController` facade and `MusePlatformChannel` contract. Keep changes minimal in Dart; only diverge where iOS platform constraints make it necessary.

## Architecture parity
- **Flutter ↔ Native bridge**: Keep channel names identical
  - MethodChannel: `muse_methods`
  - EventChannel: `muse_events`
- **Dart ownership**: Keep all higher-level logic in Dart (`MuseController` facade, retry, state, presets), with iOS acting as a thin bridge to Muse SDK, consistent with Android and our facade rule.
- **Event shapes**: Preserve existing event payload shapes used by Dart streams (deviceDiscovery, scanStatus, connectionStatus, dataPacket, ...Error), so no UI changes are needed.

### Android Kotlin architecture snapshot (for parity)
- `bridge/FlutterBridge.kt`: Sets up method/event channels; delegates to callbacks; centralizes platform I/O.
- `bridge/events/AppEvent.kt`, `EventPayloadMapper.kt`: Strongly typed events and mapping to payloads.
- `muse/MuseService.kt`: Core orchestration of Muse SDK (init, scan, connect, per-signal start/stop, presets, streaming).
- `muse/DeviceRegistry.kt`: Tracks discovered/connected devices by ID; resolves lookups.
- `muse/DeviceInfoMapper.kt`: Maps SDK objects/enums to Dart maps (model names, presets, etc.).
- `muse/listeners/*Factory.kt`: Creates SDK listeners (connection, data, error) with consistent logging.
- `permissions/PermissionManager.kt`: Runtime permission handling.
- `config/Constants.kt`, `config/HsiPrecision.kt`: Constants and feature toggles.
- `utils/DuxMuseLogger.kt`: Structured logger used everywhere.

## Native iOS implementation (Swift) – files and responsibilities
Mirror the Kotlin structure with Swift modules. Keep code minimal and readable; compose existing code incrementally (do not break current functionality while migrating).

- ios/Runner/bridge/FlutterBridge.swift
  - Owns `MethodChannel("muse_methods")` and `EventChannel("muse_events")`
  - Delegates to `MuseService` via a `Callbacks`-style protocol (parity with Kotlin)
  - Serializes events using `EventPayloadMapper`

- ios/Runner/bridge/events/AppEvent.swift
  - Swift enums/structs describing event types and payload contracts

- ios/Runner/bridge/events/EventPayloadMapper.swift
  - Maps typed events to the exact Dart payload shapes consumed today

- ios/Runner/muse/MuseService.swift
  - Core orchestration: init, scan, connect/disconnect, per-signal start/stop, presets, info
  - Depends on `DeviceRegistry`, `DeviceInfoMapper`, and listener adapters

- ios/Runner/muse/DeviceRegistry.swift
  - Tracks discovered and connected devices; resolves lookups by `deviceId`

- ios/Runner/muse/DeviceInfoMapper.swift
  - Maps `IXNMuse`/`IXNMuseModel`/`IXNMusePreset` to Dart-compatible maps/strings

- ios/Runner/muse/listeners/ConnectionListenerAdapter.swift
- ios/Runner/muse/listeners/DataListenerAdapter.swift
- ios/Runner/muse/listeners/ErrorListenerAdapter.swift
  - Small adapter classes implementing Muse SDK listener protocols; forward to `MuseService`

- ios/Runner/permissions/PermissionManager.swift
  - iOS-tailored permission no-ops/minimal checks (Bluetooth usage description present, etc.)

- ios/Runner/config/Constants.swift
  - Small constant set mirroring Android `Constants.kt` (defaults, event names)

- ios/Runner/utils/MuseLogger.swift
  - Already present; keep as shared logger across modules

- ios/Runner/platform/MuseChannelHandler.swift (temporary)
  - Thin compatibility layer to preserve current behavior while `FlutterBridge` is introduced. Will delegate to `FlutterBridge` and be phased out.

- ios/Runner/AppDelegate.swift (edit)
  - Acquire the `FlutterViewController` and register `FlutterBridge` once, after `GeneratedPluginRegistrant.register(with:)`

Muse SDK integration (Swift), using the bundled `Muse.framework` headers:
- Core types to use:
  - `IXNMuseManagerIos`, `IXNMuse`, `IXNMuseDataListener`, `IXNMuseConnectionListener`, `IXNMuseErrorListener`
  - `IXNMuseDataPacket`, `IXNMuseDataPacketType`, `IXNMusePreset`, `IXNMuseModel`
  - `IXNRunEventLoop`/`IXNEventLoop` as required by SDK to drive async delivery
- Discovery/scan
  - On `startDeviceScan`, call `IXNMuseManagerIos.sharedManager()` to begin BLE scan
  - On device updates, emit EventChannel event with type `deviceDiscovery` and data shape:
    - `devices: [ { id, name, address, isConnected, connectionState, rssi, model, firmwareVersion, batteryLevel, lastSeen, isPaired } ]`
    - `scanActive: true/false`
- Connect/disconnect
  - `connectDevice({deviceId})` finds matching `IXNMuse` and calls connect; attach listeners
  - Emit `connectionStatus` with `{ id, connectionState }` on state changes (CONNECTED, CONNECTING, DISCONNECTED, DISCONNECTING)
  - Known SDK quirk: wait ~1s before reconnecting after DISCONNECTED to avoid stray packet types
- Data/event streaming
  - Keep a single EventChannel; emit a unified event:
    - `{ type: 'dataPacket', data: { deviceId, type, payload, app_timestamp } }`
  - Map Muse packet types to existing Dart expectations:
    - EEG → `EEG` with `payload.channels: { EEG1, EEG2, EEG3, EEG4, AUX_* when present }`
    - PPG → `PPG` with `payload.channels: { AMBIENT, IR, RED }`
    - Optics → `OPTICS` (fNIRS)
    - Battery → `BATTERY` with `payload.battery_level`
    - Artifacts → `ARTIFACTS` with `{ headbandOn, blink, jawClench }`
    - EEG quality → `IS_GOOD` with `{ channels: { EEG1..EEG4: bool } }`
    - PPG quality → `IS_PPG_GOOD` with `{ channels: { AMBIENT, IR, RED: bool } }`
    - Heart quality → `IS_HEART_GOOD` with `{ channels: { HEART: bool } }`
    - Quantization → `QUANTIZATION` if available (values 1–16; otherwise no-op methods returning false)
    - EEG-derived (HSI/BandPowers/Notch/Variance) → map to `HSI_PRECISION`, `ALPHA_*`, `BETA_*`, `THETA_*`, `DELTA_*`, `GAMMA_*`, `NOTCH_FILTERED_EEG`, `VARIANCE_*` when available
  - Error events → emit types ending with `Error` and payload `{ code, message, deviceId, operation, timestamp }`

## MethodChannel surface (must match Dart)
Implement the following methods in Swift, returning the same shapes/types as Android:
- SDK/Scan
  - `initializeSDK() -> bool | { status: 'permissions_required' }` (iOS typically returns true; no manual permission dialog)
  - `startDeviceScan() -> bool`
  - `stopDeviceScan() -> bool`
  - `scanDevices() -> List<Map>` (optional parity)
- Device/session
  - `connectDevice({ deviceId }) -> bool`
  - `disconnectDevice({ deviceId? }) -> bool`
  - `startDataStream({ deviceId? }) -> bool` (start `runAsynchronously` and listeners gating)
  - `stopDataStream({ deviceId? }) -> bool`
- Per-signal start/stop (return `bool`)
  - `startEeg` / `stopEeg`
  - `startPpg` / `stopPpg`
  - `startFnir` / `stopFnir`
  - `startEegQuality` / `stopEegQuality`
  - `startPpgQuality` / `stopPpgQuality`
  - `startFnirQuality` / `stopFnirQuality`
  - `startArtifacts` / `stopArtifacts`
  - `startHsiPrecision` / `stopHsiPrecision` (no-op if unsupported)
  - `startBandPowers` / `stopBandPowers` (no-op if unsupported)
  - `startEegDerived` / `stopEegDerived` (no-op if unsupported)
  - `startQuantization` / `stopQuantization` (no-op if unsupported)
- Presets
  - `getSupportedPresets({ deviceId }) -> List< PresetOption-like map >` (derive from `IXNMuseModel`)
  - `getCurrentPreset({ deviceId }) -> String?`
  - `setPreset({ deviceId, presetName }) -> bool`
- Device info
  - `getDeviceInfo({ deviceId? }) -> Map`
  - `getAllDeviceInfo() -> List<Map>`

## Event payload shapes (must match Dart filtering already in lib/services/muse_platform_channel.dart)
- deviceDiscovery
  - `{ type: 'deviceDiscovery', data: { devices: [..], scanActive: bool } }`
- scanStatus
  - `{ type: 'scanStatus', data: { status: 'started'|'stopped', message: String } }`
- connectionStatus
  - `{ type: 'connectionStatus', data: { id: String, connectionState: String } }`
- dataPacket
  - `{ type: 'dataPacket', data: { deviceId, type, payload: { timestamp, channels... or fields }, app_timestamp } }`
- Errors (connectionError, scanError, discoveryError, ...)
  - `{ type: 'connectionError'|..., data: { code, message, deviceId?, operation?, timestamp } }`

## iOS-specific considerations
- Device identifier
  - iOS does not expose BLE MAC addresses. Use a stable device identifier from `IXNMuse` (e.g., SDK-provided identifier) and surface it as `id` (and `address` for parity if available)
  - Dart currently validates MAC format in `MusePlatformChannel.validateDeviceId`; plan to relax/branch validation to accept iOS identifiers while preserving Android behavior
- Threading/event loop
  - Start the SDK event loop (`IXNRunEventLoop`) and ensure listeners are attached on the right thread; avoid UI-thread blocking
  - On DISCONNECTED, delay ~1s before reconnect to avoid the SDK “strange type: 0” flood
- PPG quality stability
  - For `IS_PPG_GOOD` and `IS_HEART_GOOD`, build payloads from packet values arrays, not single-channel getters, to avoid null/type mismatches (parity with Android crash fix)

## Permissions, entitlements, and project config
- `ios/Runner/Info.plist`
  - Add `NSBluetoothAlwaysUsageDescription` with a user-facing reason
  - If targeting older iOS versions, also include `NSBluetoothPeripheralUsageDescription`
  - Add `Privacy - Local Network` only if SDK requires (unlikely); avoid location permissions
- Background modes
  - Not required unless streaming in background; if needed, add `bluetooth-central` to `UIBackgroundModes`
- Embed framework
  - Ensure `Muse.framework` is linked and set to “Embed & Sign” in Runner target
  - Verify `Framework Search Paths` include `$(PROJECT_DIR)/Muse.framework`
- Swift bridging
  - Import `Muse` in Swift (`import Muse`); keep `Runner-Bridging-Header.h` unchanged

## Minimal Dart adjustments (only where iOS differs)
- `lib/services/muse_platform_channel.dart`
  - Relax `validateDeviceId` to allow non-MAC identifiers on iOS (platform check)
  - No other API changes; continue emitting/consuming the same event shapes
- Documentation
  - Update `lib/README.md` to note iOS identifier differences and event parity

## Testing plan (incremental, green at each step)
- Reuse existing Dart tests (many validate `MethodChannel('muse_methods')` calls and stream accessors)
- Add focused Dart tests for relaxed device ID validation on iOS
- Manual on-device validation (real Muse headband) per milestone below

## Milestones (minimal, buildable increments)
1) Baseline iOS app build/run (empty)
- Goal: Get a blank Flutter iOS app building and running on a physical iPhone, with no Muse functionality yet.
- Implementation note: Write only the minimal required code to achieve this; keep code simple, readable, and modular, and mirror the Android architecture where applicable.
- Steps:
  - Ensure CocoaPods installed (`pod --version`), Flutter set up (`flutter doctor`), and Xcode selected (`sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer`).
  - Open Xcode: `open ios/Runner.xcworkspace` → select `Runner` target → Signing & Capabilities → check "Automatically manage signing" → choose your Team → ensure a unique Bundle Identsifier.
  - Trust developer certificate on device if prompted (Settings → General → VPN & Device Management).
- Build:
  - `flutter clean && flutter pub get`
  - `flutter run -d <iOS device udid>` (or `flutter build ios --no-codesign` to validate compilation only)

2) Channels + Initialize + Scan
- Implementation note: Implement only the minimal channel and scan code; keep the iOS side a thin bridge and preserve the same channel names and event shapes as Android.
- Files: `AppDelegate.swift` (register handler), `MuseChannelHandler.swift`
- Implement: `initializeSDK`, `startDeviceScan`, `stopDeviceScan`, `deviceDiscovery` events
- Build: `flutter build ios` and run on device; verify discovered devices stream in UI

3) Swift architecture stubs (buildable, no-op)
- Goal: Create a buildable skeleton that mirrors the Kotlin architecture with Swift files, classes, and method signatures. No behavior changes; wire through to current working implementation to avoid regressions.
- Implementation note: Keep code minimal and modular. Maintain Android parity for names and responsibilities. Prefer protocols for inversion of control.
- Files to add (empty or minimal stubs that compile):
  - `bridge/FlutterBridge.swift` with `Callbacks` protocol matching Kotlin surface (initializeSdk, startDeviceScan, connectDevice, disconnectDevice, start/stop per-signal, presets, device info)
  - `bridge/events/AppEvent.swift`, `bridge/events/EventPayloadMapper.swift`
  - `muse/MuseService.swift` exposing the same public methods as callbacks
  - `muse/DeviceRegistry.swift`, `muse/DeviceInfoMapper.swift`
  - `muse/listeners/*Adapter.swift` (connection, data, error)
  - `permissions/PermissionManager.swift`, `config/Constants.swift`
  - `platform/MuseChannelHandler.swift` updated to delegate to `FlutterBridge` (no logic change yet)
- Build: Ensure project compiles and runs on device; existing flows remain functional.
- Tests: Add minimal Swift unit test targets for file existence and simple instantiation (build verification).

4) Connect/Disconnect + ConnectionStatus
- Implementation note: Add only the minimal connect/disconnect logic and event mapping; keep code small and modular, aligned with Android’s architecture.
- Implement: `connectDevice`, `disconnectDevice`, `connectionStatus` events
- Verify: Connect/Disconnect lifecycle, reconnect delay

5) EEG streaming (first data path)
- Implementation note: Stream essential EEG data including AUX channels; keep the mapping minimal and mirror Android's packet shapes.
- Implement: `startDataStream`, `stopDataStream`, `startEeg`/`stopEeg`, map `EEG` data packets with AUX channels
- Verify: Dart `eegStream` receives packets with EEG1-4 and AUX channels; counts increment in `DeviceSignalState`

6) PPG + quality + artifacts
- Implementation note: Add the smallest surface to emit PPG and quality/artifact events; reuse existing event types and structures.
- Implement: `startPpg`/`stopPpg`, quality (`IS_PPG_GOOD`, `IS_HEART_GOOD`), `ARTIFACTS`
- Verify: PPG stream and quality streams deliver boolean maps

7) fNIRS (Optics)
- Implementation note: Implement only optics start/stop and basic packet mapping, consistent with Android naming.
- Implement: `startFnir`/`stopFnir`, map `OPTICS` packets
- Verify: `fnirStream` receives packets

8) Presets
- Implementation note: Keep preset APIs minimal and mirror Android behavior; avoid extra logic beyond mapping to SDK calls.
- Implement: `getSupportedPresets`, `getCurrentPreset`, `setPreset`
- Verify: Controller `PresetManager` flows work unchanged; auto-stop unsupported signals

9) Device info
- Implementation note: Expose only the fields the Dart layer already consumes; keep mapping small and clear.
- Implement: `getDeviceInfo`, `getAllDeviceInfo`
- Verify: Battery and channels reflected in UI; AUX mapping matches device

10) Advanced/Derived (HSI, BandPowers, Quantization)
- Implementation note: Add features only if available; otherwise return safe no-ops. Keep code modular to drop-in later.
- Implement if available; otherwise safe no-ops returning `false`
- Verify: Streams present or methods return `false` without errors

11) Hardening
- Implementation note: Keep fixes targeted and contained; preserve the simple bridge pattern and Android parity.
- Error mapping (`...Error`), reconnection delay, memory/thread cleanup on disconnect
- Documentation updates (`lib/README.md` iOS notes)

## Build/run checklist per milestone
- `flutter clean && flutter pub get`
- Open Xcode once to confirm Signing & Capabilities: select a Development Team (automatic signing) and unique Bundle ID
- `flutter build ios --config-only` (first time) then `flutter run -d <iOS device>`
- Verify Info.plist keys; framework embedded and signed

## Exact file changes to expect
- Add: `ios/Runner/MuseChannelHandler.swift`
- Edit: `ios/Runner/AppDelegate.swift` (register handler)
- Edit (minor, iOS-conditional): `lib/services/muse_platform_channel.dart` (device ID validation)
- Edit: `lib/README.md` (iOS ID differences)
- No changes to `MuseController` logic; remains a facade to `MusePlatformChannel`

## Risks/unknowns
- Availability of Elements-derived streams (HSI/BandPowers) in current iOS SDK
- Stable device identifier choice on iOS; confirm best from `IXNMuse`

## Next action
- Implement Milestone 3 (Swift architecture stubs) to generate buildable skeletons mirroring Kotlin modules, then keep subsequent milestones focused on filling those stubs with logic.
