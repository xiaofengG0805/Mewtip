#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

"""Compile the local editor page and shared vector shapes for Mewtip."""
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
WEB = HERE / "Web"


def resource(filename):
    return (WEB / filename).read_text(encoding="utf-8")


def replace_one(text, token, value):
    if text.count(token) != 1:
        raise ValueError(f"Expected one occurrence of {token}")
    return text.replace(token, value)


def assemble_page(paths):
    poses = json.loads(resource("poses.json"))
    if len(poses) != 2:
        raise ValueError("Expected standing and sitting poses")
    renderer = replace_one(resource("renderer.js"), "__POSES__", json.dumps(poses))
    renderer = replace_one(renderer, "__PATHS__", json.dumps(paths))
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


def swift_paths(paths):
    """Translate the absolute M/L/H/Q/C/Z subset used by our fixed artwork."""
    lines = ["// Generated from Web/paths.json. Do not edit.", "import CoreGraphics", "enum CoatPaths {"]
    for name, svg in paths.items():
        if not re.fullmatch("[a-zA-Z]+", name):
            raise ValueError(name)
        lines.extend([f"    static let {name}: CGPath = {{",
                      "        let p = CGMutablePath()"])
        # Every command is explicit, including repeated curves.
        if not svg.startswith("M") or "Z" in svg[:-1]:
            raise ValueError(svg)
        command = svg.rstrip("Z")
        for op, raw in re.findall(r"([A-Za-z])([^A-Za-z]*)", command):
            v = [float(n) for n in raw.split()]
            if len(v) != {"M": 2, "L": 2, "H": 1, "Q": 4, "C": 6}[op]:
                raise ValueError(svg)
            if op == "H":
                v.append(y)
            y = v[-1]
            pts = [f"CGPoint(x:{v[i]},y:{v[i+1]})" for i in range(0, len(v), 2)]
            method = {"M": "move", "H": "addLine", "L": "addLine",
                      "Q": "addQuadCurve", "C": "addCurve"}[op]
            args = [f"to:{pts[-1]}"]
            if op == "C":
                args.extend([f"control1:{pts[0]}", f"control2:{pts[1]}"])
            elif op == "Q":
                args.append(f"control:{pts[0]}")
            lines.append(f"        p.{method}({', '.join(args)})")
        lines.append("        p.closeSubpath()")
        lines.extend(["        return p", "    }()"])
    return "\n".join(lines + ["}", ""])


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("Usage: build.py Studio.html CoatPaths.swift")
    shapes = json.loads(resource("paths.json"))
    Path(sys.argv[1]).write_text(assemble_page(shapes), encoding="utf-8")
    Path(sys.argv[2]).write_text(swift_paths(shapes), encoding="utf-8")
