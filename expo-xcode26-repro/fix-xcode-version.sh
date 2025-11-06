#!/bin/bash
# fix-xcode-version.sh
# Workaround script for Expo Xcode 26 version mismatch bug
#
# This script updates the Xcode version metadata in the generated iOS project
# to match the currently installed Xcode version.
#
# Usage:
#   chmod +x fix-xcode-version.sh
#   ./fix-xcode-version.sh
#
# Run this after every `expo prebuild` until Expo fixes the bug.

set -e

echo "🔍 Detecting installed Xcode version..."

# Get current Xcode version
XCODE_VERSION=$(xcodebuild -version | head -1 | awk '{print $2}')
if [ -z "$XCODE_VERSION" ]; then
  echo "❌ Error: Could not detect Xcode version"
  echo "   Make sure Xcode is installed and xcodebuild is in your PATH"
  exit 1
fi

# Parse major and minor version
XCODE_MAJOR=$(echo $XCODE_VERSION | cut -d. -f1)
XCODE_MINOR=$(echo $XCODE_VERSION | cut -d. -f2)

# Calculate version number (MAJOR * 100 + MINOR * 10)
VERSION_NUMBER=$((XCODE_MAJOR * 100 + XCODE_MINOR * 10))

echo "✅ Detected Xcode $XCODE_VERSION → version number $VERSION_NUMBER"
echo ""

# Check if ios directory exists
if [ ! -d "ios" ]; then
  echo "❌ Error: ios directory not found"
  echo "   Run this script from your Expo project root"
  echo "   (the directory containing package.json)"
  exit 1
fi

echo "🔧 Updating Xcode version metadata..."
echo ""

# Count files before updating
SCHEME_FILES=$(find ios -name "*.xcscheme" | wc -l | tr -d ' ')
PROJECT_FILES=$(find ios -name "project.pbxproj" | wc -l | tr -d ' ')

echo "📝 Found $SCHEME_FILES scheme file(s) and $PROJECT_FILES project file(s)"
echo ""

# Update scheme files
echo "Updating scheme files..."
find ios -name "*.xcscheme" -exec sed -i '' \
  "s/LastUpgradeVersion = \"[0-9]*\"/LastUpgradeVersion = \"$VERSION_NUMBER\"/g" {} \;

# Update project files
echo "Updating project files..."
find ios -name "project.pbxproj" -exec sed -i '' \
  "s/LastUpgradeCheck = [0-9]*/LastUpgradeCheck = $VERSION_NUMBER/g" {} \;

echo ""
echo "✅ Successfully updated Xcode version metadata to $VERSION_NUMBER"
echo ""
echo "⚠️  Note: This is a workaround. The issue may still persist due to"
echo "   deeper compatibility problems between Xcode 26 and the generated project."
echo ""
echo "🧪 Test the build:"
echo "   npm run ios"
echo ""
