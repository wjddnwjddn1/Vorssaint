#!/bin/zsh
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Vorssaint

# Builds SpringDesk, assembles the .app bundle, signs it and (with --install)
# installs it into /Applications.
#
# The bundle is staged in a temporary directory outside ~/Documents: folders synced
# by File Provider gain xattrs (com.apple.provenance etc.) that invalidate codesign.
set -euo pipefail
cd "$(dirname "$0")"

# Flags: --dev builds the local-only "SpringDesk (Developer)" variant (its own
# bundle id, so it coexists with the official app); --install puts it in /Applications.
DEV=0
INSTALL=0
TEST=0
for arg in "$@"; do
    case "$arg" in
        --dev)     DEV=1 ;;
        --install) INSTALL=1 ;;
        --test)    TEST=1 ;;
    esac
done

if (( DEV )); then
    APP_NAME="SpringDesk (Developer)"
    EXECUTABLE="SpringDeskDeveloper"
    APP_BUNDLE_ID="io.github.wjddnwjddn1.springdesk.dev"
    BUILD_VARIANT_FLAGS=(-D SPRINGDESK_DEVELOPMENT)
else
    APP_NAME="SpringDesk"
    EXECUTABLE="SpringDesk"
    APP_BUNDLE_ID="io.github.wjddnwjddn1.springdesk"
    BUILD_VARIANT_FLAGS=()
fi
TARGET_ARM64="arm64-apple-macosx14.0"
TARGET_X86_64="x86_64-apple-macosx14.0"
FAN_HELPER_ID="$APP_BUNDLE_ID.fan-control"
TARGET="arm64-apple-macosx14.0"
ENTITLEMENTS="Resources/SpringDesk.entitlements"
LEGACY_IDENTITY="SpringDesk Local Signing"

developer_id_identity() {
    return 0
}

finalize_installed_bundle_after_child() {
    local bundle="$1"
    local helper="$bundle/Contents/Library/LaunchServices/$FAN_HELPER_ID"
    local devid
    devid="$(developer_id_identity)"

    echo "▸ Finalizing installed signature…"
    sleep 3
    if [[ -n "$devid" ]]; then
        [[ -f "$helper" ]] && /usr/bin/codesign --force --strip-disallowed-xattrs \
            --options runtime --timestamp --identifier "$FAN_HELPER_ID" --sign "$devid" "$helper"
        /usr/bin/codesign --force --strip-disallowed-xattrs --options runtime --timestamp \
            --entitlements "$ENTITLEMENTS" --sign "$devid" "$bundle"
    elif security find-identity -p codesigning 2>/dev/null | grep -q "$LEGACY_IDENTITY"; then
        [[ -f "$helper" ]] && /usr/bin/codesign --force --strip-disallowed-xattrs \
            --identifier "$FAN_HELPER_ID" --sign "$LEGACY_IDENTITY" "$helper"
        /usr/bin/codesign --force --strip-disallowed-xattrs --sign "$LEGACY_IDENTITY" "$bundle"
    else
        [[ -f "$helper" ]] && /usr/bin/codesign --force --strip-disallowed-xattrs \
            --identifier "$FAN_HELPER_ID" --sign - "$helper"
        /usr/bin/codesign --force --strip-disallowed-xattrs --sign - "$bundle"
    fi
    [[ -f "$helper" ]] && /usr/bin/codesign --verify --strict "$helper"
    /usr/bin/codesign --verify --deep --strict "$bundle"
    echo "✓ Signature ready: $bundle"
}

if (( INSTALL && ! TEST )) && [[ "${SPRINGDESK_INSTALL_CHILD:-0}" != "1" ]]; then
    SPRINGDESK_INSTALL_CHILD=1 "$0" "$@"
    child_status=$?
    if (( child_status != 0 )); then
        exit "$child_status"
    fi
    finalize_installed_bundle_after_child "/Applications/$APP_NAME.app"
    exit 0
fi

# Prefer the macOS 26 SDK when present: the 27 SDK turns SwiftUI property wrappers
# into macros (SwiftUIMacros plugin) that the Command Line Tools cannot load yet.
PINNED_SDK="/Library/Developer/CommandLineTools/SDKs/MacOSX26.sdk"
if [[ -d "$PINNED_SDK" ]]; then
    SDK="$PINNED_SDK"
else
    SDK="$(xcrun --show-sdk-path)"
fi
SDK_COMPAT_FLAGS=()
if [[ "$SDK" == "$PINNED_SDK" ]]; then
    # Swift 6.4 can read the SDK 26 interfaces when given their compiler version.
    SDK_COMPAT_FLAGS=(-Xfrontend -interface-compiler-version -Xfrontend 6.3.2)
fi

# --test: compile and run the standalone unit tests (pure helpers only: metrics,
# Homebrew parsing, defaults, localization contracts; no app, no UI, no IOKit),
# then exit. Fast and deterministic; no XCTest needed.
if (( TEST )); then
    echo "▸ Building & running unit tests against $(basename "$SDK")…"
    rm -rf build
    mkdir -p build
    compile_test() {
        swiftc -whole-module-optimization -target "$1" -sdk "$SDK" "${SDK_COMPAT_FLAGS[@]}" \
        Sources/SpringDesk/Services/Media/MediaSupport.swift \
        Sources/SpringDesk/Core/Defaults.swift \
        Sources/SpringDesk/Core/FeatureCatalog.swift \
        Sources/SpringDesk/Core/FeaturePresets.swift \
        Sources/SpringDesk/Core/FeatureHubStrings.swift \
        Sources/SpringDesk/Core/SettingsBackupSupport.swift \
        Sources/SpringDesk/Core/BackupStrings.swift \
        Sources/SpringDesk/Core/SnippetStrings.swift \
        Sources/SpringDesk/Core/BrightnessStrings.swift \
        Sources/SpringDesk/Core/QuickToggleStrings.swift \
        Sources/SpringDesk/Core/ScreenshotStrings.swift \
        Sources/SpringDesk/Core/RecorderStrings.swift \
        Sources/SpringDesk/Core/CameraPreviewStrings.swift \
        Sources/SpringDesk/Core/ScratchpadStrings.swift \
        Sources/SpringDesk/Core/FinderRenameStrings.swift \
        Sources/SpringDesk/Core/CommandBarStrings.swift \
        Sources/SpringDesk/Core/FeedbackStrings.swift \
        Sources/SpringDesk/Core/RadialMenuStrings.swift \
        Sources/SpringDesk/Core/MenuBarAppearanceStrings.swift \
        Sources/SpringDesk/Core/AppAppearance.swift \
        Sources/SpringDesk/Core/AppearanceStrings.swift \
        Sources/SpringDesk/Core/BatteryTimeStrings.swift \
        Sources/SpringDesk/Core/KeepAwakeStrings.swift \
        Sources/SpringDesk/Core/PermissionGuideStrings.swift \
        Sources/SpringDesk/Core/FanControlStrings.swift \
        Sources/SpringDesk/Services/FanControl/FanControlSupport.swift \
        Sources/SpringDesk/Services/Snippets/TextSnippetSupport.swift \
        Sources/SpringDesk/Services/RadialMenu/RadialMenuSupport.swift \
        Sources/SpringDesk/Services/QuickTools/ScratchpadSupport.swift \
        Sources/SpringDesk/Services/Recorder/RecorderSupport.swift \
        Sources/SpringDesk/Services/Recorder/RecorderTakeStore.swift \
        Sources/SpringDesk/Services/Recorder/RecorderMotion.swift \
        Sources/SpringDesk/Services/Recorder/RecorderPointerTrack.swift \
        Sources/SpringDesk/Services/Recorder/RecorderTypingTrack.swift \
        Sources/SpringDesk/Services/Recorder/RecorderTimeline.swift \
        Sources/SpringDesk/Services/Recorder/RecorderTextOverlay.swift \
        Sources/SpringDesk/Services/Recorder/RecorderEditDocument.swift \
        Sources/SpringDesk/Core/AppInfo.swift \
        Sources/SpringDesk/Core/GlobalShortcut.swift \
        Sources/SpringDesk/Core/Localization.swift \
        Sources/SpringDesk/Core/Localizations/Strings+*.swift \
        Sources/SpringDesk/Core/FeatureStrings.swift \
        Sources/SpringDesk/Core/WhatsAppDownloadStrings.swift \
        Sources/SpringDesk/Core/WhatsAppOrganizerStrings.swift \
        Sources/SpringDesk/Core/ReleaseNotes.swift \
        Sources/SpringDesk/Core/URLCleaning.swift \
        Sources/SpringDesk/Services/GeneralPasteboardAccess.swift \
        Sources/SpringDesk/Services/Audio/MixerRoutingSupport.swift \
        Sources/SpringDesk/Services/Audio/BoostLimiter.swift \
        Sources/SpringDesk/Services/Audio/MixerRender.swift \
        Sources/SpringDesk/Services/DockPreview/DockPreviewSupport.swift \
        Sources/SpringDesk/Services/Homebrew/HomebrewSupport.swift \
        Sources/SpringDesk/Services/AppUpdates/AppUpdatesSupport.swift \
        Sources/SpringDesk/Core/AppUpdateStrings.swift \
        Sources/SpringDesk/Services/Clipboard/ClipboardHistorySupport.swift \
        Sources/SpringDesk/Services/AutoQuit/AutoQuitSupport.swift \
        Sources/SpringDesk/Services/Shelf/ShelfSupport.swift \
        Sources/SpringDesk/Services/Finder/FinderRenameSupport.swift \
        Sources/SpringDesk/Services/Update/UpdateInstallerSupport.swift \
        Sources/SpringDesk/Services/InstalledApps.swift \
        Sources/SpringDesk/Services/LaunchAtLoginSupport.swift \
        Sources/SpringDesk/UI/Settings/SettingsSearchSupport.swift \
        Sources/SpringDesk/UI/Settings/FeatureVisibilitySupport.swift \
        Sources/SpringDesk/App/MenuBarSpacingSupport.swift \
        Sources/SpringDesk/App/StatusItemAnchorSupport.swift \
        Sources/SpringDesk/Services/DockClick/DockClickSupport.swift \
        Sources/SpringDesk/Services/Finder/CutPasteProgressSupport.swift \
        Sources/SpringDesk/Services/Finder/FinderPasteImageSupport.swift \
        Sources/SpringDesk/Services/MiddleClick/MiddleClickSupport.swift \
        Sources/SpringDesk/Services/MouseNavigation/MouseNavigationSupport.swift \
        Sources/SpringDesk/Services/MouseButtons/MouseButtonShortcutSupport.swift \
        Sources/SpringDesk/Services/MouseExceptions/MouseAppExceptionSupport.swift \
        Sources/SpringDesk/Core/MouseButtonStrings.swift \
        Sources/SpringDesk/Core/MouseExceptionStrings.swift \
        Sources/SpringDesk/Core/ClipboardIgnoredAppsStrings.swift \
        Sources/SpringDesk/Core/WindowPreviewExclusionStrings.swift \
        Sources/SpringDesk/Core/SwitcherAppRulesStrings.swift \
        Sources/SpringDesk/Services/QuickTools/QuickToolsSupport.swift \
        Sources/SpringDesk/Services/CommandBar/CommandBarSupport.swift \
        Sources/SpringDesk/Services/CommandBar/CommandBarPreferences.swift \
        Sources/SpringDesk/Services/CommandBar/CommandBarMath.swift \
        Sources/SpringDesk/Services/CommandBar/CommandBarUnits.swift \
        Sources/SpringDesk/Services/CommandBar/CommandBarEmoji.swift \
        Sources/SpringDesk/Services/CommandBar/CommandBarLinks.swift \
        Sources/SpringDesk/Services/CommandBar/CommandBarDates.swift \
        Sources/SpringDesk/Services/CommandBar/CommandBarRowShortcuts.swift \
        Sources/SpringDesk/Services/QuickTools/MicMuteSupport.swift \
        Sources/SpringDesk/Services/QuickTools/QuickTogglesSupport.swift \
        Sources/SpringDesk/Services/QuickTools/ScreenshotCapturePolicy.swift \
        Sources/SpringDesk/Services/QuickTools/ScreenshotSupport.swift \
        Sources/SpringDesk/Services/QuickTools/ScreenshotSharingSupport.swift \
        Sources/SpringDesk/Services/KeyboardDebounce/KeyboardDebounceSupport.swift \
        Sources/SpringDesk/Services/SuperKey/SuperKeySupport.swift \
        Sources/SpringDesk/Core/SuperKeyStrings.swift \
        Sources/SpringDesk/Services/ScrollWheelSupport.swift \
        Sources/SpringDesk/Services/SmoothScrollSupport.swift \
        Sources/SpringDesk/Services/Switcher/SwitcherModels.swift \
        Sources/SpringDesk/Services/Switcher/SwitcherSupport.swift \
        Sources/SpringDesk/Services/Switcher/SpaceHopSupport.swift \
        Sources/SpringDesk/Services/Switcher/WindowUseOrder.swift \
        Sources/SpringDesk/Services/Metrics/MetricFormat.swift \
        Sources/SpringDesk/Services/KeepAwakeAutomationSupport.swift \
        Sources/SpringDesk/Services/SudoersSupport.swift \
        Sources/SpringDesk/Services/Metrics/BatteryTimeSupport.swift \
        Sources/SpringDesk/Services/Metrics/NetworkProcessSupport.swift \
        Sources/SpringDesk/Services/Metrics/PeripheralBatterySupport.swift \
        Sources/SpringDesk/Services/Metrics/DiskSupport.swift \
        Sources/SpringDesk/Services/Metrics/MonitorSamplingPolicy.swift \
        Sources/SpringDesk/Services/Metrics/MaxCapacityProbe.swift \
        Sources/SpringDesk/Services/Metrics/TemperatureSensorSelector.swift \
        Sources/SpringDesk/Services/Metrics/SustainedAlertGate.swift \
        Sources/SpringDesk/Services/WindowLayout/WindowLayoutSupport.swift \
        Sources/SpringDesk/Services/WindowLayout/WindowGestureSupport.swift \
        Sources/SpringDesk/Services/CleaningMode/CleaningUnlockCounter.swift \
        Sources/SpringDesk/Services/Display/ExtraBrightnessSupport.swift \
        Sources/SpringDesk/Services/Display/BrightnessSupport.swift \
        Sources/SpringDesk/Services/Cleaner/CleanerSupport.swift \
        Sources/SpringDesk/Services/Cleaner/CleanerPolicy.swift \
        Sources/SpringDesk/Services/Cleaner/CleanerSchedule.swift \
        Sources/SpringDesk/Services/Uninstall/UninstallerSupport.swift \
        Sources/SpringDesk/Services/ManagedDownloads/WhatsAppDownloadSupport.swift \
        Tests/MetricsTests.swift \
        -o "$2"
    }
    compile_test "$TARGET_X86_64" build/metrics-tests
    ./build/metrics-tests
    exit $?
fi

echo "▸ Compiling (release) against $(basename "$SDK")…"
rm -rf build
mkdir -p build



swiftc -O -whole-module-optimization -target "$TARGET_X86_64" -sdk "$SDK" "${SDK_COMPAT_FLAGS[@]}" "${BUILD_VARIANT_FLAGS[@]}" \
    Sources/SpringDesk/**/*.swift \
    -o "build/${EXECUTABLE}_x86_64"

cp "build/${EXECUTABLE}_x86_64" "build/$EXECUTABLE"

echo "▸ Compiling protected fan helper…"



swiftc -O -whole-module-optimization -target "$TARGET_X86_64" -sdk "$SDK" \
    "${SDK_COMPAT_FLAGS[@]}" \
    "${BUILD_VARIANT_FLAGS[@]}" \
    Sources/SpringDesk/Services/FanControl/FanControlSupport.swift \
    Sources/SpringDesk/Services/FanControl/FanControlXPC.swift \
    Sources/SpringDesk/Services/SystemMonitor/SMCClient.swift \
    Sources/SpringDesk/Services/FanControl/FanControlHardware.swift \
    Sources/FanControlHelper/main.swift \
    -o "build/${FAN_HELPER_ID}_x86_64"

cp "build/${FAN_HELPER_ID}_x86_64" "build/$FAN_HELPER_ID"

"build/$FAN_HELPER_ID" --selftest

echo "▸ Generating app icon…"
swift Tools/MakeIcon.swift build/AppIcon.iconset
xattr -c -r build/AppIcon.iconset build/AppIcon.icns build/MenuBarIcon.png build/MenuBarIcon@2x.png build/BrandMark.png 2>/dev/null || true

echo "▸ Assembling and signing bundle…"
STAGE="$(mktemp -d)/$APP_NAME.app"
mkdir -p "$STAGE/Contents/MacOS" "$STAGE/Contents/Resources" \
    "$STAGE/Contents/Library/LaunchDaemons" "$STAGE/Contents/Library/LaunchServices"
cp "build/$EXECUTABLE" "$STAGE/Contents/MacOS/$EXECUTABLE"
cp "build/$FAN_HELPER_ID" "$STAGE/Contents/Library/LaunchServices/$FAN_HELPER_ID"
cp Resources/io.github.wjddnwjddn1.springdesk.fan-control.plist \
    "$STAGE/Contents/Library/LaunchDaemons/$FAN_HELPER_ID.plist"
cp Resources/Info.plist "$STAGE/Contents/Info.plist"
cp CHANGELOG.md "$STAGE/Contents/Resources/CHANGELOG.md"
for lproj in Resources/*.lproj(N); do
    cp -R "$lproj" "$STAGE/Contents/Resources/"
done
if (( DEV )); then
    # A distinct identity so the Developer build installs and runs next to the
    # official app, with its own permissions, preferences and login item.
    /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier io.github.wjddnwjddn1.springdesk.dev" "$STAGE/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleName SpringDesk (Developer)" "$STAGE/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName SpringDesk (Developer)" "$STAGE/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleExecutable $EXECUTABLE" "$STAGE/Contents/Info.plist"
    FAN_PLIST="$STAGE/Contents/Library/LaunchDaemons/$FAN_HELPER_ID.plist"
    /usr/libexec/PlistBuddy -c "Set :Label $FAN_HELPER_ID" "$FAN_PLIST"
    /usr/libexec/PlistBuddy -c "Set :BundleProgram Contents/Library/LaunchServices/$FAN_HELPER_ID" "$FAN_PLIST"
    /usr/libexec/PlistBuddy -c "Delete :MachServices:io.github.wjddnwjddn1.springdesk.fan-control" "$FAN_PLIST"
    /usr/libexec/PlistBuddy -c "Add :MachServices:$FAN_HELPER_ID bool true" "$FAN_PLIST"
    # Stamp the source commit + build time so the running dev app shows (in About)
    # exactly which code it was compiled from. Lets you verify it matches HEAD before
    # testing, instead of unknowingly running a stale build. Dev-only; never shipped.
    SHA="$(git rev-parse --short HEAD 2>/dev/null || echo unknown)"
    [[ -n "$(git status --porcelain 2>/dev/null)" ]] && SHA="$SHA-dirty"
    /usr/libexec/PlistBuddy -c "Add :SpringDeskBuildCommit string '$SHA · $(date '+%Y-%m-%d %H:%M')'" "$STAGE/Contents/Info.plist"
    echo "  stamped dev build: $SHA"
fi
FAN_HELPER_VERSION="$(/usr/bin/shasum -a 256 \
    "$STAGE/Contents/Library/LaunchServices/$FAN_HELPER_ID" \
    "$STAGE/Contents/Library/LaunchDaemons/$FAN_HELPER_ID.plist" \
    | /usr/bin/awk '{print $1}' | /usr/bin/shasum -a 256 \
    | /usr/bin/awk '{print $1}')"
/usr/libexec/PlistBuddy -c "Add :SpringDeskFanControlHelperVersion string '$FAN_HELPER_VERSION'" \
    "$STAGE/Contents/Info.plist"
printf 'APPL????' > "$STAGE/Contents/PkgInfo"
cp build/AppIcon.icns "$STAGE/Contents/Resources/AppIcon.icns"
cp build/MenuBarIcon.png build/MenuBarIcon@2x.png build/BrandMark.png "$STAGE/Contents/Resources/"
if [[ -d Resources/Gifs ]]; then
    mkdir -p "$STAGE/Contents/Resources/Gifs"
    cp Resources/Gifs/*.gif "$STAGE/Contents/Resources/Gifs/"
fi
if [[ -d Resources/Images ]]; then
    mkdir -p "$STAGE/Contents/Resources/Images"
    cp Resources/Images/* "$STAGE/Contents/Resources/Images/"
fi
xattr -c -r "$STAGE" 2>/dev/null || true

# Signing, in order of preference:
#   1. Developer ID Application — the real, Apple-issued identity used for
#      notarized releases. Signed with the hardened runtime (required for
#      notarization), the app's entitlements and a secure timestamp. Gives a
#      stable, team-based designated requirement, so permissions persist across
#      updates AND Gatekeeper shows no "unverified developer" warning.
#   2. "SpringDesk Utils Signing" — the legacy stable self-signed identity, kept
#      as a fallback so contributors without a Developer ID still get a constant
#      designated requirement across their local builds.
#   3. Ad-hoc — fresh clone with no identity at all.
DEVID="$(developer_id_identity)"
codesign_app() {
    local target="$1"
    if [[ -n "$DEVID" ]]; then
        codesign --force --strip-disallowed-xattrs --options runtime --timestamp \
            --entitlements "$ENTITLEMENTS" --sign "$DEVID" "$target"
    elif security find-identity -p codesigning 2>/dev/null | grep -q "$LEGACY_IDENTITY"; then
        codesign --force --strip-disallowed-xattrs \
            --entitlements "$ENTITLEMENTS" \
            --sign "$LEGACY_IDENTITY" "$target"
    else
        codesign --force --strip-disallowed-xattrs \
            --entitlements "$ENTITLEMENTS" \
            --sign - "$target"
    fi
}

codesign_fan_helper() {
    local target="$1"
    if [[ -n "$DEVID" ]]; then
        codesign --force --strip-disallowed-xattrs --options runtime --timestamp \
            --identifier "$FAN_HELPER_ID" --sign "$DEVID" "$target"
    elif security find-identity -p codesigning 2>/dev/null | grep -q "$LEGACY_IDENTITY"; then
        codesign --force --strip-disallowed-xattrs --identifier "$FAN_HELPER_ID" \
            --sign "$LEGACY_IDENTITY" "$target"
    else
        codesign --force --strip-disallowed-xattrs --identifier "$FAN_HELPER_ID" --sign - "$target"
    fi
}

sign_bundle() {
    local bundle="$1"
    local executable="$bundle/Contents/MacOS/$EXECUTABLE"
    local helper="$bundle/Contents/Library/LaunchServices/$FAN_HELPER_ID"

    if [[ -n "$DEVID" ]]; then
        echo "  signing with Developer ID (hardened runtime): $DEVID"
    elif security find-identity -p codesigning 2>/dev/null | grep -q "$LEGACY_IDENTITY"; then
        echo "  signing with legacy self-signed identity: $LEGACY_IDENTITY"
    else
        echo "  signing ad-hoc (no identity installed — run Tools/setup-signing.sh)"
    fi
    [[ -f "$helper" ]] && codesign_fan_helper "$helper"
    codesign_app "$bundle"

    # If local filesystem metadata invalidates the first signature, sign once
    # more. The installed Developer bundle is signed again after the final copy.
    if ! codesign --verify --deep --strict "$bundle" >/dev/null 2>&1; then
        echo "  re-signing after filesystem metadata settled"
        xattr -c -r "$bundle" 2>/dev/null || true
        [[ -f "$helper" ]] && codesign_fan_helper "$helper"
        codesign_app "$bundle"
    fi
    [[ -f "$executable" ]] && codesign --verify --strict "$executable"
    [[ -f "$helper" ]] && codesign --verify --strict "$helper"
    codesign --verify --deep --strict "$bundle"
}

sign_installed_bundle() {
    local bundle="$1"
    wait_for_install_metadata "$bundle"
    sign_bundle "$bundle"
}

sign_bundle "$STAGE"

process_is_running() {
    local proc="$1"
    if (( ${#proc} > 15 )); then
        pgrep -f "/Contents/MacOS/$proc" >/dev/null 2>&1
    else
        pgrep -x "$proc" >/dev/null 2>&1
    fi
}

stop_process() {
    local proc="$1"
    if (( ${#proc} > 15 )); then
        pkill -f "/Contents/MacOS/$proc" 2>/dev/null || true
    else
        pkill -x "$proc" 2>/dev/null || true
    fi
    for _ in {1..50}; do
        if ! process_is_running "$proc"; then
            return 0
        fi
        sleep 0.1
    done
    echo "✗ $proc is still running — quit it and retry" >&2
    return 1
}

wait_for_install_metadata() {
    local bundle="$1"
    local missing
    for _ in {1..50}; do
        missing=0
        while IFS= read -r file; do
            if ! xattr -p com.apple.provenance "$file" >/dev/null 2>&1; then
                missing=1
                break
            fi
        done < <(find "$bundle/Contents" -type f ! -path "*/_CodeSignature/*")
        if (( missing == 0 )); then
            return 0
        fi
        sleep 0.1
    done
}

mkdir -p "build/stage"
BUILD_STAGE="build/stage/$APP_NAME.app"
rm -rf "$BUILD_STAGE"
ditto --noextattr --noqtn "$STAGE" "$BUILD_STAGE"
xattr -c -r "$BUILD_STAGE" 2>/dev/null || true
if ! codesign --verify --deep --strict "$BUILD_STAGE" >/dev/null 2>&1; then
    if xattr -lr "$BUILD_STAGE" 2>/dev/null | grep -Eq 'com\.apple\.(FinderInfo|ResourceFork|provenance|fileprovider)'; then
        echo "  build/stage copy has local filesystem metadata; temp bundle was verified"
    else
        codesign --verify --deep --strict "$BUILD_STAGE"
    fi
fi
echo "✓ Bundle ready: $BUILD_STAGE"

if (( INSTALL )); then
    echo "▸ Installing into /Applications…"
    stop_process "$EXECUTABLE"
    # Remove the pre-rename apps so two menu bar items never coexist. Same bundle
    # id, so macOS keeps the granted permissions for the new bundle.
    for legacy in "Vorss:Vorss" "SpringDesk Utils:SpringDeskUtils"; do
        name="${legacy%%:*}"; proc="${legacy##*:}"
        if [[ -d "/Applications/$name.app" ]]; then
            stop_process "$proc"
            rm -rf "/Applications/$name.app"
            echo "  (legacy $name.app removed)"
        fi
    done
    INSTALL_DEST="/Applications/$APP_NAME.app"
    rm -rf "$INSTALL_DEST"
    ditto --noextattr --noqtn "$STAGE" "$INSTALL_DEST"
    sign_installed_bundle "$INSTALL_DEST"
    echo "✓ Installed: $INSTALL_DEST"
fi
