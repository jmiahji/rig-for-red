#!/bin/zsh
# Builds "Rig for Red.app" as a universal (Apple silicon + Intel) app and signs it.
#   ./build.sh            build and sign (Developer ID if you have one, otherwise ad-hoc)
#   ./build.sh install    also copy it to ~/Applications and launch it
# Use release.sh to notarize and zip it for sharing.
set -euo pipefail
cd "$(dirname "$0")"
APP="build/Rig for Red.app"
BUNDLE_ID=ca.feelsgoodmedia.rigforred
rm -rf "$APP" build/obj
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/obj
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
for arch in arm64 x86_64; do
  swiftc -O -swift-version 5 -target $arch-apple-macos13.0 \
    -framework AppKit -framework Carbon -framework ServiceManagement \
    -o build/obj/RigForRed-$arch Sources/*.swift
done
lipo -create build/obj/RigForRed-arm64 build/obj/RigForRed-x86_64 -output "$APP/Contents/MacOS/RigForRed"

# Prefer a Developer ID certificate (needed for notarization); fall back to any signing certificate, then ad-hoc.
IDENTITY="${RIGFORRED_SIGN_IDENTITY:-$(security find-identity -p codesigning -v | awk '/Developer ID Application/ {print $2; exit}')}"
[[ -z "$IDENTITY" ]] && IDENTITY="$(security find-identity -p codesigning -v | awk '$2 ~ /^[0-9A-F]{40}$/ {print $2; exit}')"
if [[ -z "$IDENTITY" ]]; then IDENTITY="-"; echo "No signing certificate found: ad-hoc signature"; fi
# perl alarm: give up after 30 s if codesign waits on a Keychain prompt, and fall back to ad-hoc
if ! perl -e 'alarm 30; exec @ARGV' codesign --force --options runtime --timestamp --sign "$IDENTITY" --identifier $BUNDLE_ID "$APP"; then
  echo "Signing with $IDENTITY failed: ad-hoc signature"; codesign --force --sign - --identifier $BUNDLE_ID "$APP"
fi
codesign --verify --strict --verbose=1 "$APP"
lipo -archs "$APP/Contents/MacOS/RigForRed"

if [[ "${1:-}" == "install" ]]; then
  mkdir -p ~/Applications
  pkill -x RigForRed || true
  rm -rf ~/Applications/"Rig for Red.app"
  cp -R "$APP" ~/Applications/"Rig for Red.app"
  open ~/Applications/"Rig for Red.app"
  echo "Installed $HOME/Applications/Rig for Red.app"
fi
