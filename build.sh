#!/bin/zsh
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 xiaofengG0805 and Mewtip contributors
set -euo pipefail
cd "$(dirname "$0")"
root="$PWD"
if [[ "$(uname -s)" != Darwin ]]; then
    echo "Build Mewtip on macOS." >&2
    exit 1
fi

# Keep the preview image, generated icon set and build cache out of Sources.
mkdir -p build
out="$root/build/Mewtip.app/Contents"
mkdir -p "$out/MacOS" "$out/Resources/Sounds" build/Paw.iconset
cp Resources/Info.plist "$out/"
cp Resources/Sounds/{meow,pat,land,roll,snack,purr}.wav Resources/Sounds/Credits.txt "$out/Resources/Sounds/"
cp LICENSE NOTICE.md "$out/Resources/"
python3 Beta/CoatStudio/build.py "$out/Resources/Studio.html" "$root/build/CoatPaths.swift"
for cpu in arm64 x86_64; do
    swiftc -target "${cpu}-apple-macosx14.0" -O -module-cache-path "$root/build/ModuleCache" \
        Beta/CoatStudio/{Vision,App}.swift "$root/build/CoatPaths.swift" \
        Sources/{Motion,CustomCoat,Art,Preview,Sounds,PanelArt,Settings,Adoption,Play,SingleInstance,Desktop,main}.swift \
        -o "$root/build/Mewtip-$cpu"
done
exe="$out/MacOS/Mewtip"
lipo -create build/Mewtip-arm64 build/Mewtip-x86_64 -output "$exe"
lipo "$exe" -verify_arch arm64 x86_64
codesign --force --sign - "$exe"

# --preview runs motion checks and generates the paw icon at each resolution.
cd build
"$out/MacOS/Mewtip" --preview "$PWD/Paw.iconset"
iconutil -c icns Paw.iconset -o "$out/Resources/Paw.icns"
codesign --force --sign - Mewtip.app
codesign --verify --all-architectures --deep --strict --verbose Mewtip.app
echo "Built $PWD/Mewtip.app"
