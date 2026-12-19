#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="${1:-build}/Tempo.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
cp Tempo.icns "$app/Contents/Resources/"
# Prefer the installed 15.4 SDK when the local 26.2 AVFoundation overlay fails.
legacy=/Library/Developer/CommandLineTools/SDKs/MacOSX15.4.sdk
if [[ -z "${SDKROOT:-}" && -d "$legacy" ]]; then export SDKROOT="$legacy"; fi
swiftc -swift-version 5 -target "$(uname -m)-apple-macosx14.0" Sources/*.swift -o "$app/Contents/MacOS/Tempo"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
