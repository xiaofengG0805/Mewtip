#!/bin/zsh
# SPDX-License-Identifier: GPL-3.0-only
# Copyright (C) 2026 xiaofengG0805 and Mewtip contributors
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/tests
for suite in Interactions FullScreen Displays Feeding Stress; do
    echo "Running $suite"
    swiftc -target "$(uname -m)-apple-macosx14.0" -module-cache-path "$PWD/build/ModuleCache" \
        Sources/{Desktop,Motion}.swift "Tests/$suite/main.swift" -o "build/tests/$suite"
    "build/tests/$suite"
done
