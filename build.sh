#!/bin/zsh
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 xiaofengG0805 and Mewtip contributors
set -euo pipefail
cd "$(dirname "$0")"
root="$PWD"
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
    echo "Build Mewtip on an Apple silicon Mac in a native arm64 shell." >&2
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
swiftc -target arm64-apple-macosx14.0 -O -module-cache-path "$root/build/ModuleCache" \
    Beta/CoatStudio/{Vision,App}.swift "$root/build/CoatPaths.swift" \
    Sources/{Motion,CustomCoat,Art,Preview,Sounds,PanelArt,Settings,Adoption,Play,SingleInstance,Desktop,main}.swift \
    -o "$out/MacOS/Mewtip"

# --preview runs motion checks and generates the paw icon at each resolution.
cd build
"$out/MacOS/Mewtip" --preview "$PWD/Paw.iconset"
iconutil -c icns Paw.iconset -o "$out/Resources/Paw.icns"
codesign --force --sign - Mewtip.app
codesign --verify --deep --strict --verbose Mewtip.app
echo "Built $PWD/Mewtip.app"
