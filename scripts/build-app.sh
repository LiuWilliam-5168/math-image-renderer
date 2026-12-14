#!/bin/bash
# Builds "Math Image Renderer.app". Works with Command Line Tools alone, no Xcode required.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="${1:-release}"
APP="$ROOT/build/Math Image Renderer.app"

cd "$ROOT"
swift build -c "$CONFIG"
BIN="$(swift build -c "$CONFIG" --show-bin-path)/MathImageRenderer"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/MathImageRenderer"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/"
cp "$ROOT/Resources/renderer.html" "$APP/Contents/Resources/"
cp -R "$ROOT/Resources/mathjax" "$APP/Contents/Resources/"

# Ad-hoc signature: Apple silicon refuses to run unsigned apps.
codesign --force --sign - --timestamp=none "$APP"

echo "Built $APP"
