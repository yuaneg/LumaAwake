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
stage=$(mktemp -d "$PWD/package.XXXXXX")
trap 'rm -rf "$stage"' EXIT
ditto 临时常亮.app "$stage/临时常亮.app"
ln -s /Applications "$stage/Applications"
hdiutil create -ov -fs HFS+ -format UDZO -volname "临时常亮" -srcfolder "$stage" LumaAwake-macOS.dmg
hdiutil verify LumaAwake-macOS.dmg
shasum -a 256 LumaAwake-macOS.dmg > SHA256SUMS.txt
