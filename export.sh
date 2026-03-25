#!/usr/bin/env bash
set -euo pipefail

GAME_NAME="SudoQu"
LOVE_VERSION="11.5"
SRC_FILES=(*.lua)
BUILD_DIR="build"
LOVE_FILE="$BUILD_DIR/$GAME_NAME.love"

usage() {
    echo "Usage: $0 <platform>"
    echo ""
    echo "Platforms:"
    echo "  love     - Create .love file (cross-platform, requires Love2D installed)"
    echo "  macos    - Create macOS .app bundle"
    echo "  windows  - Create Windows executable"
    echo "  dmg      - Create macOS .dmg installer"
    echo "  all      - Build all platforms"
    echo ""
    echo "Prerequisites:"
    echo "  macos:   Love.app in /Applications"
    echo "  windows: Download love-${LOVE_VERSION}-win64.zip and place in ./love-win64/"
    exit 1
}

make_love() {
    echo "==> Creating .love file..."
    mkdir -p "$BUILD_DIR"
    zip -9 -r "$LOVE_FILE" "${SRC_FILES[@]}"
    echo "    $LOVE_FILE"
}

make_macos() {
    local LOVE_APP="/Applications/love.app"
    local OUT="$BUILD_DIR/${GAME_NAME}-macos"
    local APP="$OUT/${GAME_NAME}.app"

    if [ ! -d "$LOVE_APP" ]; then
        echo "Error: Love.app not found at $LOVE_APP"
        echo "Install Love2D from https://love2d.org"
        exit 1
    fi

    make_love

    echo "==> Building macOS app..."
    rm -rf "$OUT"
    mkdir -p "$OUT"
    cp -R "$LOVE_APP" "$APP"
    cp "$LOVE_FILE" "$APP/Contents/Resources/"

    /usr/libexec/PlistBuddy -c "Set :CFBundleName $GAME_NAME" "$APP/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.sudoqu.game" "$APP/Contents/Info.plist"

    echo "    $APP"
    echo "    (unsigned — users must right-click > Open on first launch)"
}

make_windows() {
    local WIN_DIR="love-win64"
    local OUT="$BUILD_DIR/${GAME_NAME}-windows"

    if [ ! -d "$WIN_DIR" ]; then
        echo "Error: $WIN_DIR/ not found"
        echo "Download love-${LOVE_VERSION}-win64.zip from https://love2d.org"
        echo "Extract it and rename the folder to $WIN_DIR/"
        exit 1
    fi

    make_love

    echo "==> Building Windows executable..."
    rm -rf "$OUT"
    mkdir -p "$OUT"

    local LOVE_EXE="$WIN_DIR/love.exe"
    if [ ! -f "$LOVE_EXE" ]; then
        echo "Error: love.exe not found in $WIN_DIR/"
        exit 1
    fi

    cat "$LOVE_EXE" "$LOVE_FILE" > "$OUT/${GAME_NAME}.exe"

    for f in "$WIN_DIR"/*.dll; do
        [ -f "$f" ] && cp "$f" "$OUT/"
    done
    [ -f "$WIN_DIR/license.txt" ] && cp "$WIN_DIR/license.txt" "$OUT/"

    echo "    $OUT/${GAME_NAME}.exe"
}

make_dmg() {
    make_macos

    local SRC="$BUILD_DIR/${GAME_NAME}-macos"
    local DMG="$BUILD_DIR/${GAME_NAME}.dmg"
    local TMP_DMG="$BUILD_DIR/${GAME_NAME}-tmp.dmg"
    local VOL="/Volumes/${GAME_NAME}"

    echo "==> Creating styled DMG..."
    rm -f "$DMG" "$TMP_DMG"

    # Clean up any stale mounts
    for vol in /Volumes/${GAME_NAME}*; do
        [ -d "$vol" ] && hdiutil detach "$vol" -force 2>/dev/null || true
    done

    hdiutil create -size 200m -fs HFS+ -volname "$GAME_NAME" -type UDIF "$TMP_DMG"

    local DEV
    DEV=$(hdiutil attach "$TMP_DMG" -mountpoint "$VOL" -nobrowse | grep '/Volumes/' | awk '{print $1}')

    cp -R "$SRC/${GAME_NAME}.app" "$VOL/"
    ln -s /Applications "$VOL/Applications"

    osascript <<'APPLESCRIPT'
tell application "Finder"
    tell disk "SudoQu"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set bounds of container window to {100, 100, 600, 440}
        set opts to the icon view options of container window
        set icon size of opts to 128
        set arrangement of opts to not arranged
        set position of item "SudoQu.app" of container window to {125, 165}
        set position of item "Applications" of container window to {375, 165}
        close
        open
        update without registering applications
        delay 1
        close
    end tell
end tell
APPLESCRIPT

    sleep 1
    hdiutil detach "$DEV" -force
    hdiutil convert "$TMP_DMG" -format UDZO -o "$DMG"
    rm -f "$TMP_DMG"

    echo "    $DMG"
}

[ $# -lt 1 ] && usage

case "$1" in
    love)    make_love ;;
    macos)   make_macos ;;
    dmg)     make_dmg ;;
    windows) make_windows ;;
    all)
        make_dmg
        make_windows
        echo ""
        echo "==> All builds in $BUILD_DIR/"
        ;;
    *) usage ;;
esac

echo "==> Done."
