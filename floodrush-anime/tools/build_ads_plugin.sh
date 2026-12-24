#!/bin/bash
# Compiles android_plugin/ into addons/frost_ads/bin/frost_ads.aar. Needs JDK 17, Gradle, an Android SDK (platform 36) and the Godot 4.7.2 export templates.
set -e
cd "$(dirname "$0")/.."
T="${GODOT_TEMPLATES:-$HOME/.local/share/godot/export_templates/4.7.2.stable}"
L=$(mktemp -d); trap 'rm -rf "$L"' EXIT
unzip -qoj "$T/android_source.zip" libs/release/godot-lib.template_release.aar -d "$L"
unzip -qoj "$L/godot-lib.template_release.aar" classes.jar -d "$L"
cd android_plugin
gradle --console=plain -q assembleRelease -PgodotLib="$L/classes.jar"
cp build/outputs/aar/*-release.aar ../addons/frost_ads/bin/frost_ads.aar
echo "built addons/frost_ads/bin/frost_ads.aar"
