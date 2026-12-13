#!/bin/bash
# Builds the Windows app and installer from macOS or Linux with MinGW-w64 and NSIS
# (macOS: brew install mingw-w64 makensis).
# Output: build/windows/RigForRed.exe and build/RigForRed-<version>-Setup.exe
# The version comes from Resources/Info.plist, so the Mac and Windows releases share one number.
# Neither file is code-signed: Windows SmartScreen warns on first run until it is signed with a
# Windows code signing certificate (set RIGFORRED_WIN_SIGN to a command that signs the file given as $1).
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="$(sed -n '/CFBundleShortVersionString/{n;s/.*<string>\(.*\)<\/string>.*/\1/p;}' Resources/Info.plist)"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+$ ]] || { echo "Expected a major.minor version in Info.plist, got '$VERSION'"; exit 1; }
OUT=build/windows
mkdir -p "$OUT"
cat > "$OUT/version.h" <<EOF
#define RFR_VERSION "$VERSION"
#define RFR_VERSION_W L"$VERSION"
#define RFR_VERSION_NUM ${VERSION%.*},${VERSION#*.},0,0
EOF

CC=x86_64-w64-mingw32-gcc
x86_64-w64-mingw32-windres -I "$OUT" -I windows windows/RigForRed.rc -O coff -o "$OUT/resources.o"
$CC -std=c11 -O2 -s -Wall -Wextra -municode -mwindows -D_WIN32_WINNT=0x0602 -DUNICODE -D_UNICODE \
  -I "$OUT" -I windows windows/RigForRed.c "$OUT/resources.o" -o "$OUT/RigForRed.exe" \
  -lcomctl32 -lshell32 -ladvapi32 -lole32 -luser32
if [[ -n "${RIGFORRED_WIN_SIGN:-}" ]]; then $RIGFORRED_WIN_SIGN "$OUT/RigForRed.exe"; fi

SETUP="build/RigForRed-$VERSION-Setup.exe"
# makensis aborts (std::bad_alloc) when the shell has no UTF-8 locale set.
LC_ALL=en_US.UTF-8 makensis -V2 -DVERSION="$VERSION" -DEXE="$PWD/$OUT/RigForRed.exe" -DOUTFILE="$PWD/$SETUP" windows/installer.nsi
if [[ -n "${RIGFORRED_WIN_SIGN:-}" ]]; then $RIGFORRED_WIN_SIGN "$SETUP"; fi
echo "Windows app: $OUT/RigForRed.exe"
echo "Windows installer: $SETUP"
