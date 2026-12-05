#!/usr/bin/env bash
# Installs Godot's Android build template into game/android/build and adds the manifest entry that
# lets the app see the system text-to-speech service (needed on Android 11 and newer).
# Usage: tools/prepare_android.sh /path/to/android_source.zip
set -e
cd "$(dirname "$0")/../game"
ZIP="${1:-$HOME/.local/share/godot/export_templates/4.7.2.stable/android_source.zip}"
rm -rf android/build && mkdir -p android/build
unzip -qo "$ZIP" -d android/build
echo "4.7.2.stable" > android/.build_version
python3 - <<'PY'
p = "android/build/src/main/AndroidManifest.xml"
s = open(p).read()
if "TTS_SERVICE" not in s:
    s = s.replace("    <uses-feature", "    <queries>\n        <intent>\n            <action android:name=\"android.intent.action.TTS_SERVICE\" />\n        </intent>\n    </queries>\n\n    <uses-feature", 1)
    open(p, "w").write(s)
PY
# Text-to-speech engine picker (called from GDScript through JavaClassWrapper).
mkdir -p android/build/src/main/java/com/angelonmx/superrazer
cp ../tools/android/TtsBridge.java android/build/src/main/java/com/angelonmx/superrazer/TtsBridge.java
