#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app="build/临时常亮.app"
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/"
mkdir -p build/AppIcon.iconset "$app/Contents/Resources"
swift Icon.swift
iconutil -c icns build/AppIcon.iconset -o "$app/Contents/Resources/AppIcon.icns"
swiftc Power.swift Check.swift -o build/check
build/check
for arch in arm64 x86_64; do
  swiftc -O -target "$arch-apple-macos13.0" App.swift Power.swift -o "build/$arch"
done
lipo -create build/arm64 build/x86_64 -output "$app/Contents/MacOS/LumaAwake"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
cd build
ditto -c -k --keepParent 临时常亮.app LumaAwake-macOS.zip
shasum -a 256 LumaAwake-macOS.zip > SHA256SUMS.txt
