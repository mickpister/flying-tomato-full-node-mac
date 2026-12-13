#!/bin/sh
# Builds `/Applications/Flying Tomato Node.app` (or custom path) for macOS Desktop.
# Includes NSAllowsLocalNetworking in Info.plist, generates AppIcon.icns from logo.png,
# compiles native Swift WKWebView + Menu Bar app when swiftc is installed, and ad-hoc signs
# the bundle with `codesign --force --deep --sign -` for Apple Silicon compatibility.
set -eu
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
OUT_APP="${1:-/Applications/Flying Tomato Node.app}"
GUI_PORT="${TOMATO_GUI_PORT:-8788}"

CONTENTS="${OUT_APP}/Contents"
MACOS_DIR="${CONTENTS}/MacOS"
RES_DIR="${CONTENTS}/Resources"

mkdir -p "$MACOS_DIR" "$RES_DIR"

cat >"${CONTENTS}/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>Flying Tomato Node</string>
  <key>CFBundleDisplayName</key>
  <string>Flying Tomato Node</string>
  <key>CFBundleIdentifier</key>
  <string>com.flyingtomato.node.desktop</string>
  <key>CFBundleVersion</key>
  <string>0.01</string>
  <key>CFBundleShortVersionString</key>
  <string>0.01</string>
  <key>CFBundleExecutable</key>
  <string>FlyingTomatoNode</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>LSMinimumSystemVersion</key>
  <string>12.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>NSMicrophoneUsageDescription</key>
  <string>Flying Tomato uses your microphone strictly for end-to-end post-quantum encrypted VoIP calls over I2P.</string>
  <key>NSAppTransportSecurity</key>
  <dict>
    <key>NSAllowsLocalNetworking</key>
    <true/>
  </dict>
</dict>
</plist>
EOF

# Generate macOS .icns icon from logo.png when sips + iconutil are available
if [ -f "${ROOT_DIR}/logo.png" ] && command -v sips >/dev/null 2>&1 && command -v iconutil >/dev/null 2>&1; then
  ICONSET="$(mktemp -d)/AppIcon.iconset"
  mkdir -p "$ICONSET"
  for sz in 16 32 128 256 512; do
    sips -z "$sz" "$sz" "${ROOT_DIR}/logo.png" --out "${ICONSET}/icon_${sz}x${sz}.png" >/dev/null 2>&1 || true
    dbl=$((sz * 2))
    sips -z "$dbl" "$dbl" "${ROOT_DIR}/logo.png" --out "${ICONSET}/icon_${sz}x${sz}@2x.png" >/dev/null 2>&1 || true
  done
  iconutil -c icns "$ICONSET" -o "${RES_DIR}/AppIcon.icns" >/dev/null 2>&1 || true
  rm -rf "$(dirname "$ICONSET")"
fi

if [ "$(uname -s)" = "Darwin" ] && command -v swiftc >/dev/null 2>&1; then
  swiftc -O "${SCRIPT_DIR}/FlyingTomatoApp.swift" -framework Cocoa -framework WebKit -framework Security -o "${MACOS_DIR}/FlyingTomatoNode"
  if command -v codesign >/dev/null 2>&1; then
    codesign --force --deep --sign - "$OUT_APP" >/dev/null 2>&1
  fi
  echo "Built and ad-hoc signed native Swift macOS app bundle: ${OUT_APP}"
else
  cat >"${MACOS_DIR}/FlyingTomatoNode" <<EOF
#!/bin/sh
echo "Flying Tomato Node native macOS .app requires macOS Xcode Command Line Tools (swiftc)." >&2
open "http://127.0.0.1:${GUI_PORT}/" 2>/dev/null || true
EOF
  chmod +x "${MACOS_DIR}/FlyingTomatoNode"
  echo "Built launcher macOS app bundle (install Xcode CLI Tools for native WKWebView): ${OUT_APP}"
fi
