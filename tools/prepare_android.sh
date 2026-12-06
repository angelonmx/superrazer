#!/usr/bin/env bash
# Installs Godot's Android build template and adds the TTS query and the private APK update provider.
# Usage: tools/prepare_android.sh /path/to/android_source.zip
set -e
cd "$(dirname "$0")/../game"
ZIP="${1:-$HOME/.local/share/godot/export_templates/4.7.2.stable/android_source.zip}"
rm -rf android/build && mkdir -p android/build
unzip -qo "$ZIP" -d android/build
echo "4.7.2.stable" > android/.build_version
python3 - <<'PY'
path = "android/build/src/main/AndroidManifest.xml"
with open(path, encoding="utf-8") as f:
    manifest = f.read()
application_tag = manifest.find("<application")
application_end = manifest.find("</application>")
if application_tag < 0 or application_end < 0:
    raise SystemExit("Android template manifest has no application element")
newline = chr(10)
application_line = manifest.rfind(newline, 0, application_tag) + 1
entries = ""
if "android.permission.POST_NOTIFICATIONS" not in manifest:
    entries += '    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />' + newline
if "android.permission.REQUEST_INSTALL_PACKAGES" not in manifest:
    entries += '    <uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />' + newline
if "TTS_SERVICE" not in manifest:
    entries += newline.join([
        '    <queries>',
        '        <intent>',
        '            <action android:name="android.intent.action.TTS_SERVICE" />',
        '        </intent>',
        '    </queries>',
    ]) + newline
if entries:
    manifest = manifest[:application_line] + entries + manifest[application_line:]
if "com.angelonmx.superrazer.ApkUpdateProvider" not in manifest:
    application_end = manifest.find("</application>")
    close_line = manifest.rfind(newline, 0, application_end) + 1
    provider = newline.join([
        '        <provider',
        '            android:name="com.angelonmx.superrazer.ApkUpdateProvider"',
        '            android:authorities="${applicationId}.updater"',
        '            android:exported="false"',
        '            android:grantUriPermissions="true" />',
    ]) + newline
    manifest = manifest[:close_line] + provider + manifest[close_line:]
with open(path, "w", encoding="utf-8") as f:
    f.write(manifest)
PY
mkdir -p android/build/src/main/java/com/angelonmx/superrazer
cp ../tools/android/TtsBridge.java android/build/src/main/java/com/angelonmx/superrazer/TtsBridge.java
cp ../tools/android/UpdaterBridge.java android/build/src/main/java/com/angelonmx/superrazer/UpdaterBridge.java
cp ../tools/android/ApkUpdateProvider.java android/build/src/main/java/com/angelonmx/superrazer/ApkUpdateProvider.java
