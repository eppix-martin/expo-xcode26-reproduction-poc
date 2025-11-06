# Expo Xcode 26 Build Destination Bug - Proof of Concept

This directory contains a minimal reproducible example demonstrating a critical bug in Expo SDK 54 (and 55 canary) when building iOS projects on **macOS 26.0 with Xcode 26.1**.

## The Problem

When running `expo prebuild` on Xcode 26, the generated iOS project causes `xcodebuild` to report **"iOS 26.1 is not installed"** and shows **zero eligible build destinations** (no simulators or devices), blocking all native iOS development.

### Root Cause

`expo prebuild` generates Xcode projects with severely outdated version metadata:
- `LastUpgradeVersion = "1130"` (Xcode 11.3 from ~2019)
- `LastUpgradeCheck = 1130` (Xcode 11.3 from ~2019)

Xcode 26 appears to reject these projects as incompatible, causing destination validation to fail.

## Environment

```
macOS: 26.0 (Darwin 25.1.0)
Xcode: 26.1 (Build 17B55)
Node: 24.9.0
npm: 11.6.0
CocoaPods: 1.16.2
Expo SDK: 54.0.22 (also affects 55.0.0-canary)
React Native: 0.81.5
```

## Reproduction Steps

### 1. Verify iOS SDK is Installed

```bash
# Check that iOS 26.1 SDK exists
xcodebuild -showsdks | grep iOS
# Should show: iOS 26.1 SDK

# Verify SDK path
xcrun --sdk iphoneos26.1 --show-sdk-path
# Should return valid path

# Check simulators
xcrun simctl list devices | grep iPad
# Should list available iPad simulators
```

### 2. Create Fresh Expo Project

```bash
cd POC
npx create-expo-app@latest expo-xcode26-repro --template blank --yes
cd expo-xcode26-repro
```

### 3. Generate iOS Project with Prebuild

```bash
npx expo prebuild --platform ios
```

### 4. Verify the Bug

```bash
# Check generated Xcode version metadata
grep "LastUpgradeVersion" ios/*/xcshareddata/xcschemes/*.xcscheme
# Output: LastUpgradeVersion = "1130"  ⚠️ Xcode 11.3 (2019)

grep "LastUpgradeCheck" ios/*/project.pbxproj | head -1
# Output: LastUpgradeCheck = 1130  ⚠️ Xcode 11.3 (2019)

# Current Xcode version
xcodebuild -version
# Output: Xcode 26.1  ℹ️ But project thinks it's Xcode 11.3!
```

### 5. Attempt to Build

```bash
cd ios
xcodebuild -workspace *.xcworkspace -scheme * -showdestinations
```

**Expected Output:**
A list of available simulators and devices.

**Actual Output:**
```
Ineligible destinations for the "expoxcode26repro" scheme:
  { platform:iOS, id:dvtdevice-DVTiPhonePlaceholder-iphoneos:placeholder,
    name:Any iOS Device, error:iOS 26.1 is not installed. Please download
    and install the platform from Xcode > Settings > Components. }
```

NO simulators or devices shown as eligible! ❌

### 6. Try to Build

```bash
cd ..
npm run ios
```

**Result:**
```
CommandError: Failed to build iOS project. "xcodebuild" exited with error code 70.
xcodebuild: error: Unable to find a destination matching the provided destination specifier
```

## Attempted Workarounds

### Workaround 1: Update Version Numbers (Partial Fix)

```bash
cd ios

# Update scheme file
sed -i '' 's/LastUpgradeVersion = "1130"/LastUpgradeVersion = "2610"/g' \
  */xcshareddata/xcschemes/*.xcscheme

# Update project file
sed -i '' 's/LastUpgradeCheck = 1130/LastUpgradeCheck = 2610/g' \
  */project.pbxproj

# Update Pods project
sed -i '' 's/LastUpgradeCheck = 1600/LastUpgradeCheck = 2610/g' \
  Pods/Pods.xcodeproj/project.pbxproj

# Test again
xcodebuild -workspace *.xcworkspace -scheme * -showdestinations
```

**Result:** Issue persists even after version update. This suggests a deeper Xcode 26 compatibility problem beyond just version numbers.

### Workaround 2: Use Xcode GUI (Not Tested Yet)

Opening the project in Xcode GUI and letting it automatically migrate the project might work, but this is not a viable solution for:
- CI/CD pipelines
- Automated builds
- Command-line workflows
- First-time project setup

## Impact

This bug **blocks all iOS development** on macOS 26/Xcode 26:
- ❌ Cannot build iOS apps locally
- ❌ Cannot test native modules
- ❌ Cannot debug native code
- ❌ Cannot run on simulators or devices
- ❌ Affects both SDK 54 stable and SDK 55 canary
- ❌ Affects multiple developers (original reporter + coworker + this reproduction)

## Files in This POC

```
POC/
├── README.md                      # This file
├── INVESTIGATION.md               # Detailed investigation notes
├── .gitignore                     # Git ignore (keeps ios/, excludes build artifacts)
└── expo-xcode26-repro/            # Minimal Expo app demonstrating bug
    ├── ios/                       # ⭐ Generated iOS project (THE BUG IS HERE!)
    ├── App.js                     # Basic Expo app
    ├── package.json               # Dependencies (Expo SDK 54)
    ├── fix-xcode-version.sh       # Workaround script
    └── prebuild-output.log        # Log from expo prebuild
```

### ⚠️ Important: The `ios/` Directory is Intentionally Committed

The `ios/` directory is **intentionally included** in the repository because:
- ✅ **The bug is IN these generated files** - People need to see them
- ✅ **Enables instant verification** - Clone and immediately inspect the bug
- ✅ **Helps Expo team** - They can analyze the generated project structure
- ✅ **Proves the issue** - Shows exactly what `expo prebuild` generates

**What's excluded:**
- ❌ `ios/build/` - Build artifacts
- ❌ `ios/Pods/` - CocoaPods dependencies
- ❌ `node_modules/` - npm dependencies

This is **intentional** and necessary for this bug reproduction!

## Expected Fix

`expo prebuild` should detect the installed Xcode version and generate compatible projects:

```javascript
// In expo/expo prebuild code (pseudocode)
const xcodeVersion = execSync('xcodebuild -version').toString();
const versionNumber = parseXcodeVersion(xcodeVersion); // e.g., 2610 for Xcode 26.1

// Set in generated scheme file
LastUpgradeVersion = versionNumber;

// Set in generated project file
LastUpgradeCheck = versionNumber;
```

## Related GitHub Issues

- To be created in https://github.com/expo/expo/issues

## Contact

This POC was created as part of investigating iOS 26 build failures in a production React Native/Expo application.

## License

This POC is provided as-is for bug reproduction purposes.
