#!/bin/zsh
# Builds, notarizes and staples "Rig for Red.app", then zips it for a GitHub release.
# Needs a Developer ID Application certificate and a notarytool keychain profile:
#   xcrun notarytool store-credentials notary --apple-id "<you>" --team-id "<TEAM>"
# Output: build/RigForRed-<version>.zip
set -euo pipefail
cd "$(dirname "$0")"
NOTARY_PROFILE="${NOTARY_PROFILE:-notary}"
APP="build/Rig for Red.app"
./build.sh
[[ "$(codesign -dvv "$APP" 2>&1)" == *"Developer ID Application"* ]] || { echo "Not signed with Developer ID: can't notarize"; exit 1; }
VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Contents/Info.plist")"
ZIP="build/RigForRed-$VERSION.zip"
ditto -c -k --keepParent "$APP" build/notarize.zip
xcrun notarytool submit build/notarize.zip --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$APP"
spctl --assess --type execute --verbose "$APP"
rm -f build/notarize.zip "$ZIP"
ditto -c -k --keepParent "$APP" "$ZIP"
echo "Release zip: $ZIP"
