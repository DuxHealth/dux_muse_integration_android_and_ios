# iOS Setup Instructions

This document provides step-by-step instructions for setting up the Muse iOS project in Xcode.

## Setup Xcode

### 1. Open the Xcode Workspace

```bash
cd /path/to/muse_app/ios
open Runner.xcworkspace
```

**Important**: Always use `Runner.xcworkspace`, not `Runner.xcodeproj`. The workspace includes CocoaPods dependencies.

### 2. Add Custom Swift Files to Xcode

**Right-click on "Runner" in Xcode Project Navigator → "Add Files to 'Runner'"**

Navigate to: `/path/to/muse_app/ios/Runner/`

**Add these items (select multiple with Cmd+click):**
- `bridge/` folder
- `muse/` folder  
- `permissions/` folder
- `config/` folder
- `utils/` folder
- `MuseChannelHandler.swift` (individual file)

**Options to select:**
- ✅ **"Add to target: Runner"** (checked)
- ✅ **"Create groups"** (selected, NOT "Create folder references")
- ❌ **"Copy items if needed"** (unchecked - files are already in the right location)

### 3. Add Muse SDK Framework

**Right-click on "Runner" in Xcode Project Navigator → "Add Files to 'Runner'"**

Navigate to: `/path/to/muse_app/ios/`

**Add this item:**
- `Muse.framework/` folder

**Options to select:**
- ✅ **"Add to target: Runner"** (checked)
- ✅ **"Create groups"** (selected)
- ❌ **"Copy items if needed"** (unchecked)

### 4. Configure Frameworks, Libraries, and Embedded Content

1. **Select the "Runner" project** (blue icon at the top of Project Navigator)
2. **Select the "Runner" target** (under TARGETS)
3. **Go to "General" tab**
4. **Scroll down to "Frameworks, Libraries, and Embedded Content" section**

**Add the following frameworks:**

#### Required System Frameworks:
- `CoreBluetooth.framework` - **Embed & Sign**
- `AudioToolbox.framework` - **Do Not Embed**
- `AVFoundation.framework` - **Do Not Embed**
- `CoreAudioTypes.framework` - **Do Not Embed**

#### Muse SDK Framework:
- `Muse.framework` - **Embed & Sign**

**To add frameworks:**
1. Click the **"+"** button
2. Select the framework from the list
3. Click **"Add"**
4. Set the **Embed** option as specified above

### 5. Configure Build Phases

1. **Select the "Runner" target**
2. **Go to "Build Phases" tab**
3. **Expand "Link Binary With Libraries"**

**Ensure these libraries are present:**
- `CoreBluetooth.framework`
- `AudioToolbox.framework`
- `AVFoundation.framework`
- `CoreAudioTypes.framework`
- `Muse.framework`

**If any are missing:**
1. Click the **"+"** button
2. Select the framework
3. Click **"Add"**

### 6. Verify Project Structure

After setup, you should see this structure in Xcode Project Navigator:

```
Runner/
├── AppDelegate.swift (existing)
├── Info.plist (existing)
├── Assets.xcassets/ (existing)
├── Base.lproj/ (existing)
├── bridge/ (NEW)
│   ├── FlutterBridge.swift
│   └── events/
│       ├── AppEvent.swift
│       └── EventPayloadMapper.swift
├── muse/ (NEW)
│   ├── MuseService.swift
│   ├── DeviceRegistry.swift
│   ├── DeviceInfoMapper.swift
│   ├── DeviceInfo.swift
│   └── listeners/
│       ├── DataListenerFactory.swift
│       ├── ConnectionListenerAdapter.swift
│       └── ErrorListenerAdapter.swift
├── permissions/ (NEW)
│   └── PermissionManager.swift
├── config/ (NEW)
│   ├── Constants.swift
│   └── HsiPrecision.swift
├── utils/ (NEW)
│   ├── MainThread.swift
│   └── MuseLogger.swift
├── MuseChannelHandler.swift (NEW)
└── Muse.framework/ (NEW - SDK)
```

### 7. What NOT to Add

**Do NOT add these (they're already in Xcode or shouldn't be added):**
- `Flutter/` folder (Flutter framework - already managed)
- `Pods/` folder (CocoaPods dependencies - already managed)
- `Runner.xcodeproj/` (Xcode project file)
- `Runner.xcworkspace/` (Xcode workspace file)
- `RunnerTests/` (Test files - separate target)
- `AppDelegate.swift` (already in Xcode)
- `Info.plist` (already in Xcode)
- `Assets.xcassets/` (already in Xcode)
- `Base.lproj/` (already in Xcode)
- `GeneratedPluginRegistrant.h/m` (Flutter-generated)
- `Runner-Bridging-Header.h` (already in Xcode)

## Framework Configuration Details

### CoreBluetooth.framework
- **Purpose**: Required for Bluetooth communication with Muse devices
- **Embed**: **Yes** - Required for Muse SDK functionality
- **Build Phase**: Link Binary With Libraries

### AudioToolbox.framework
- **Purpose**: Audio processing capabilities
- **Embed**: **No** - System framework
- **Build Phase**: Link Binary With Libraries

### AVFoundation.framework
- **Purpose**: Audio/Video framework support
- **Embed**: **No** - System framework
- **Build Phase**: Link Binary With Libraries

### CoreAudioTypes.framework
- **Purpose**: Core Audio type definitions
- **Embed**: **No** - System framework
- **Build Phase**: Link Binary With Libraries

### Muse.framework
- **Purpose**: Muse SDK for EEG device communication
- **Embed**: **Yes** - Custom framework, must be embedded
- **Build Phase**: Link Binary With Libraries

## Troubleshooting

### Common Issues:

1. **"Cannot find type" errors**: Ensure all Swift classes are marked as `public`
2. **"Multiple commands produce Info.plist"**: Remove duplicate Info.plist references
3. **"Framework not found"**: Verify Muse.framework is properly added and embedded
4. **Build failures**: Clean build folder (Product → Clean Build Folder)

### Clean Build:
```bash
cd /path/to/muse_app
flutter clean
flutter pub get
```

Then in Xcode: Product → Clean Build Folder (Cmd+Shift+K)
