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

# Installer package: puts the stapled app in /Applications. Needs a Developer ID Installer certificate.
INSTALLER_ID="${RIGFORRED_INSTALLER_IDENTITY:-$(security find-identity -v | awk '/Developer ID Installer/ {print $2; exit}')}"
if [[ -z "$INSTALLER_ID" ]]; then echo "No Developer ID Installer certificate: skipping .pkg"; exit 0; fi
PKG="build/RigForRed-$VERSION.pkg"
rm -rf build/pkgroot build/component.plist build/component.pkg "$PKG"
mkdir -p build/pkgroot && ditto "$APP" "build/pkgroot/Rig for Red.app"
pkgbuild --analyze --root build/pkgroot build/component.plist
# Always install to /Applications, even if another copy of the app exists elsewhere on the Mac.
/usr/libexec/PlistBuddy -c 'Delete :0:BundleIsRelocatable' build/component.plist 2>/dev/null || true
/usr/libexec/PlistBuddy -c 'Add :0:BundleIsRelocatable bool false' build/component.plist
pkgbuild --root build/pkgroot --component-plist build/component.plist --identifier co.cisu.rigforred.pkg \
  --version "$VERSION" --install-location /Applications build/component.pkg
# Distribution with the CISU welcome page (installer/welcome.html) shown before Install.
productbuild --synthesize --package build/component.pkg build/distribution.xml
sed -i '' 's|<installer-gui-script minSpecVersion="[0-9]*">|&\
    <title>Rig for Red</title>\
    <welcome file="welcome.html" mime-type="text/html"/>|' build/distribution.xml
grep -q '<welcome file="welcome.html"' build/distribution.xml || { echo "Couldn't add the welcome page"; exit 1; }
productbuild --distribution build/distribution.xml --resources installer --package-path build \
  --sign "$INSTALLER_ID" --timestamp "$PKG"
xcrun notarytool submit "$PKG" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$PKG"
spctl --assess --type install --verbose "$PKG"
rm -rf build/pkgroot build/component.plist build/component.pkg build/distribution.xml
echo "Release pkg: $PKG"
