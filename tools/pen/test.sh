#!/usr/bin/env bash
# Validate the shipped patches, compile the Android app, and run host-side behavior tests.
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-"$HOME/Android/Sdk"}}
java_bin=${JAVA_HOME:+"$JAVA_HOME/bin/"}
platform="$sdk/platforms/android-36/android.jar"
build_tools=${ANDROID_BUILD_TOOLS:-"$sdk/build-tools/36.0.0"}
[[ -f "$platform" ]] || { echo "Android 36 SDK missing: $platform" >&2; exit 1; }
platform_hidden=${PEN_PLATFORM_JAR:-}
[[ -f "$platform_hidden" ]] || {
    echo 'Set PEN_PLATFORM_JAR to a compiled platform framework JAR exposing HwBinder/HwParcel.' >&2
    exit 1
}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/device" "$work/framework" "$work/classes" "$work/resources"
device_patch="$root/patches/duo/device_phh_treble/0017-Add-Surface-Pen-settings-and-menu.patch"
framework_patch="$root/patches/duo/platform_frameworks_base/0013-Handle-Surface-Pen-tail-button-shortcuts.patch"
charger_patch="$root/patches/duo/device_phh_treble/0018-Retain-pen-charging-preference-on-boot.patch"
for patch in "$device_patch" "$framework_patch" "$charger_patch"; do
    git apply --numstat "$patch" >/dev/null
done
(cd "$work/device" && git apply --include='surface-pen/*' "$device_patch")
(cd "$work/framework" && git apply --include='*DuoPen*.java' "$framework_patch")
app="$work/device/surface-pen"
policy="$work/framework/services/core/java/com/android/server/policy"
"${java_bin}javac" --release 17 -d "$work/classes" \
    "$app/src/com/duode/pen/PenActions.java" "$policy/DuoPenInput.java" \
    "$root/tools/pen/tests/PenActionsTest.java" "$root/tools/pen/tests/DuoPenInputTest.java"
"${java_bin}java" -cp "$work/classes" com.duode.pen.PenActionsTest
"${java_bin}java" -cp "$work/classes" com.android.server.policy.DuoPenInputTest
"${java_bin}javac" --release 17 -Xlint:all -cp "$platform:$platform_hidden" -d "$work/classes" \
    "$app"/src/com/duode/pen/*.java
"$build_tools/aapt2" compile --dir "$app/res" -o "$work/resources"
"$build_tools/aapt2" link -I "$platform" --manifest "$app/AndroidManifest.xml" \
    --min-sdk-version 36 --target-sdk-version 36 -o "$work/DuoPen.apk" "$work/resources"/*.flat
"${java_bin}jar" cf "$work/classes.jar" -C "$work/classes" com/duode/pen
"$build_tools/d8" --lib "$platform" --min-api 36 --output "$work" "$work/classes.jar"
python3 "$root/tools/pen/tests/charger_test.py" "$charger_patch" "$work"
echo 'All pen host checks passed (app Java/resources/dex, actions, input filtering, charger boot).'
# Optional: validate context against an already patched AOSP workspace (before applying this series).
if [[ $# -gt 0 ]]; then
    git -C "$1/device/phh/treble" apply --check "$device_patch" "$charger_patch"
    git -C "$1/frameworks/base" apply --check "$framework_patch"
    echo 'Patch context checks passed against the supplied AOSP workspace.'
fi
