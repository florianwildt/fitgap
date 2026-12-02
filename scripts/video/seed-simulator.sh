#!/bin/zsh
# Prepare the "FITgap Video" simulator: language, clean status bar, app with the synthetic library and photos.
# Usage: scripts/video/seed-simulator.sh <de|en>
# Needs: generate-library.py output in .local/video/library, a Debug build in .local/video/DerivedData,
#        optional photos (JPEG with capture date and place) in .local/video/photos.
set -euo pipefail
cd "${0:A:h}/../.."
LANG_CODE=${1:?de or en}
NAME="FITgap Video"
APP=.local/video/DerivedData/Build/Products/Debug-iphonesimulator/FITgap.app
BUNDLE=$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$APP/Info.plist")

DEVICE=$(xcrun simctl list devices available | awk -v n="$NAME" -F '[()]' 'index($0, "    " n " (") == 1 {print $2; exit}')
if [[ -z "$DEVICE" ]]; then
  DEVICE=$(xcrun simctl create "$NAME" com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro-Max com.apple.CoreSimulator.SimRuntime.iOS-27-2)
fi
# Erase for a clean start: no Health data, photos or permissions from an earlier take.
xcrun simctl shutdown "$DEVICE" 2>/dev/null || true
xcrun simctl erase "$DEVICE"
if [[ $LANG_CODE == de ]]; then LOCALE=de_DE; else LOCALE=en_US; fi
PREFS=~/Library/Developer/CoreSimulator/Devices/$DEVICE/data/Library/Preferences/.GlobalPreferences.plist
mkdir -p "${PREFS:h}"
plutil -create xml1 "$PREFS" 2>/dev/null || true
plutil -replace AppleLanguages -json "[\"$LANG_CODE\"]" "$PREFS"
plutil -replace AppleLocale -string "$LOCALE" "$PREFS"
xcrun simctl boot "$DEVICE"
xcrun simctl bootstatus "$DEVICE" > /dev/null
xcrun simctl ui "$DEVICE" appearance light
xcrun simctl status_bar "$DEVICE" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100

xcrun simctl install "$DEVICE" "$APP"
xcrun simctl privacy "$DEVICE" grant photos "$BUNDLE"  # no permission prompt in the recording; Health is granted once in the app
CONTAINER=$(xcrun simctl get_app_container "$DEVICE" "$BUNDLE" data)
mkdir -p "$CONTAINER/Library/Application Support"
rm -rf "$CONTAINER/Library/Application Support/FITgap"
cp -R .local/video/library/FITgap "$CONTAINER/Library/Application Support/FITgap"

# The held-back ride lies in "On My iPhone" in the Files app for the import scene.
GROUPS_DIR=~/Library/Developer/CoreSimulator/Devices/$DEVICE/data/Containers/Shared/AppGroup
for group in $GROUPS_DIR/*(/); do
  if [[ $(/usr/libexec/PlistBuddy -c 'Print MCMMetadataIdentifier' "$group/.com.apple.mobile_container_manager.metadata.plist" 2>/dev/null) == group.com.apple.FileProvider.LocalStorage ]]; then
    mkdir -p "$group/File Provider Storage"
    cp .local/video/import/*.fit "$group/File Provider Storage/"
  fi
done

if [[ -d .local/video/photos ]] && ls .local/video/photos/*.jpg(N) > /dev/null; then
  xcrun simctl addmedia "$DEVICE" .local/video/photos/*.jpg
fi
echo "$DEVICE"
