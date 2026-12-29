#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

"""Build the standalone, offline Mac coat editor. The desktop app is untouched."""
import json
import platform
import plistlib
import shutil
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
BUILD = ROOT / "build"
WEB = HERE / "Web"
NAME = "Mewtip 花色定制（测试版）"


def resource(filename):
    return (WEB / filename).read_text(encoding="utf-8")


def replace_one(text, token, value):
    if text.count(token) != 1:
        raise ValueError(f"Expected one occurrence of {token}")
    return text.replace(token, value)


def assemble_page():
    poses = json.loads(resource("poses.json"))
    if len(poses) != 2:
        raise ValueError("Expected standing and sitting poses")
    renderer = replace_one(resource("renderer.js"), "__POSES__", json.dumps(poses))
    for module in ("sampling", "regions", "patches", "coat"):
        renderer += "\n" + resource(f"{module}.js")

    ui = resource("studio.js")
    # The placement helpers are included by highlight.js.
    for module in ("controls", "features", "result", "import", "highlight", "placement"):
        ui = replace_one(ui, f"/* include {module}.js */", resource(f"{module}.js"))
    if "/* include " in ui:
        raise ValueError("Unresolved editor module")

    page = replace_one(resource("index.html"), "__STYLE__", resource("studio.css"))
    page = replace_one(page, "__CAT__", renderer)
    return replace_one(page, "__INTERACTION__", ui)


def build():
    if platform.system() != "Darwin" or platform.machine() != "arm64":
        raise SystemExit("Use an Apple silicon Mac in a native arm64 shell.")
    page = assemble_page()
    app = BUILD / f"{NAME}.app"
    contents = app / "Contents"
    resources = contents / "Resources"
    binary = contents / "MacOS" / "Studio"
    resources.mkdir(parents=True, exist_ok=True)
    binary.parent.mkdir(parents=True, exist_ok=True)
    info = dict(
        CFBundleName=NAME,
        CFBundleDisplayName=NAME,
        CFBundleIdentifier="com.github.xiaofengG0805.Mewtip.CoatStudioBeta",
        CFBundleVersion="1",
        CFBundleShortVersionString="0.2.0",
        CFBundleExecutable=binary.name,
        CFBundlePackageType="APPL",
        NSHighResolutionCapable=True,
        LSMinimumSystemVersion="14.0",
        CFBundleDevelopmentRegion="zh_CN",
        NSPrincipalClass="NSApplication",
        LSMultipleInstancesProhibited=True,
    )
    # Reuse the generated paw if present. Building the desktop app is optional.
    paw = BUILD / "Mewtip.app" / "Contents" / "Resources" / "Paw.icns"
    if paw.is_file():
        shutil.copyfile(paw, resources / paw.name)
        info["CFBundleIconFile"] = paw.name

    (contents / "Info.plist").write_bytes(plistlib.dumps(info))
    (resources / "Studio.html").write_text(page, encoding="utf-8")
    for filename in ("LICENSE", "NOTICE.md"):
        shutil.copyfile(ROOT / filename, resources / filename)
    subprocess.run([
        "swiftc", "-target", "arm64-apple-macosx14.0", "-swift-version", "5",
        "-O", "-module-cache-path", str(BUILD / "CoatStudioCache"),
        str(HERE / "Vision.swift"), str(HERE / "App.swift"), "-o", str(binary),
    ], check=True)
    subprocess.run(["codesign", "--sign", "-", "--force", "--timestamp=none", str(app)], check=True)
    subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
    print(f"Built {app}")


if __name__ == "__main__":
    build()
