#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WORK=$(mktemp -d "${TMPDIR:-/tmp}/calabel-status-item.XXXXXX")
trap 'rm -rf "$WORK"' EXIT HUP INT TERM
mkdir -p "$WORK/swift-modules" "$WORK/clang-modules"
export SWIFTPM_MODULECACHE_OVERRIDE="$WORK/swift-modules"
export CLANG_MODULE_CACHE_PATH="$WORK/clang-modules"

ARCH=$(uname -m)
swiftc -target "$ARCH-apple-macos14.0" -module-cache-path "$WORK/swift-modules" \
  "$ROOT/Tests/StatusItemGeometry/main.swift" -o "$WORK/status-item-geometry"
"$WORK/status-item-geometry" "$@"
