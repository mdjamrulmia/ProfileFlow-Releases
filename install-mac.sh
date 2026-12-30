#!/bin/bash
# ProfileFlow — Smart Zero-Gatekeeper macOS Installer
# Automatically finds Chrome Profile Switcher.app or its downloaded .zip anywhere on your Mac
# (Downloads, Desktop, Documents, or Spotlight), or downloads the latest build automatically,
# clears macOS quarantine, installs to /Applications, and launches it!
#
# Usage:
#   curl -fsSL https://profileflow.infinicoredataworks.com/install-mac.sh | bash

set -e

ZIP_URL="https://github.com/mdjamrulmia/ProfileFlow-Releases/releases/latest/download/Chrome-Profile-Switcher-macOS-MenuBar-v1.6.2.zip"
TMP_DIR="$(mktemp -d /tmp/profileflow-macos.XXXXXX)"
DEST_APP="/Applications/Chrome Profile Switcher.app"

cleanup() {
  rm -rf "$TMP_DIR" 2>/dev/null || true
}
trap cleanup EXIT

echo ""
echo "============================================================"
echo " ProfileFlow — Smart macOS Companion Installer"
echo "============================================================"

SRC_APP=""

# 1. Search Downloads, Desktop, Documents for an already-extracted Chrome Profile Switcher.app
for dir in "$HOME/Downloads" "$HOME/Desktop" "$HOME/Documents"; do
  if [ -d "$dir" ]; then
    FOUND="$(find "$dir" -maxdepth 3 -type d -name "Chrome Profile Switcher.app" 2>/dev/null | head -n 1 || true)"
    if [ -n "$FOUND" ]; then
      SRC_APP="$FOUND"
      echo "✓ Found downloaded app at: $SRC_APP"
      break
    fi
  fi
done

# 2. If not extracted yet, search Downloads, Desktop, Documents (and Spotlight) for the downloaded ZIP
if [ -z "$SRC_APP" ]; then
  FOUND_ZIP=""
  for dir in "$HOME/Downloads" "$HOME/Desktop" "$HOME/Documents"; do
    if [ -d "$dir" ]; then
      FOUND_ZIP="$(find "$dir" -maxdepth 3 -type f -name "Chrome-Profile-Switcher-macOS-MenuBar*.zip" 2>/dev/null | head -n 1 || true)"
      if [ -n "$FOUND_ZIP" ]; then
        break
      fi
    fi
  done

  if [ -z "$FOUND_ZIP" ] && command -v mdfind >/dev/null 2>&1; then
    FOUND_ZIP="$(mdfind 'kMDItemFSName == "Chrome-Profile-Switcher-macOS-MenuBar*.zip"' 2>/dev/null | grep -E "^$HOME/" | head -n 1 || true)"
  fi

  if [ -n "$FOUND_ZIP" ]; then
    echo "✓ Found downloaded ZIP at: $FOUND_ZIP"
    echo "  Extracting..."
    ditto -x -k "$FOUND_ZIP" "$TMP_DIR/extracted"
    SRC_APP="$(find "$TMP_DIR/extracted" -maxdepth 3 -type d -name "Chrome Profile Switcher.app" 2>/dev/null | head -n 1 || true)"
  fi
fi

# 3. If not found locally anywhere, download latest Universal build directly from GitHub Releases
if [ -z "$SRC_APP" ]; then
  echo "1. Downloading latest Universal macOS Menu Bar App..."
  curl -fL --progress-bar "$ZIP_URL" -o "$TMP_DIR/ProfileFlow-macOS.zip"
  echo "2. Extracting app bundle..."
  ditto -x -k "$TMP_DIR/ProfileFlow-macOS.zip" "$TMP_DIR/extracted"
  SRC_APP="$(find "$TMP_DIR/extracted" -maxdepth 3 -type d -name "Chrome Profile Switcher.app" 2>/dev/null | head -n 1 || true)"
fi

if [ -z "$SRC_APP" ] || [ ! -d "$SRC_APP" ]; then
  echo "❌ Could not locate Chrome Profile Switcher.app."
  exit 1
fi

echo "3. Installing to /Applications/Chrome Profile Switcher.app (clearing Gatekeeper flag)..."
killall ChromeProfileSwitcher 2>/dev/null || true
sleep 0.4

if [ -w "/Applications" ]; then
  rm -rf "$DEST_APP"
  cp -R "$SRC_APP" "$DEST_APP"
  xattr -cr "$DEST_APP" 2>/dev/null || true
else
  sudo rm -rf "$DEST_APP"
  sudo cp -R "$SRC_APP" "$DEST_APP"
  sudo xattr -cr "$DEST_APP" 2>/dev/null || true
fi

echo "4. Launching Chrome Profile Switcher (auto-registers Chrome Native Messaging Host)..."
open "$DEST_APP"
sleep 1.2

echo ""
echo "✅ SUCCESS! ProfileFlow macOS Companion is active in your top Menu Bar!"
echo "   Open Chrome -> click ProfileFlow -> click 'Sync' for instant 1-click switching."
echo ""
