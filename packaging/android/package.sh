#!/usr/bin/env bash
# Puts the Android release builds in build/android/, named by their version:
# the APK to install directly, and the app bundle for Google Play.
#
# Run `flutter build apk --release` and `flutter build appbundle --release`
# first.
set -euo pipefail
cd "$(dirname "$0")/../.."

# Only the characters of a version, since pubspec.yaml has CRLF line endings
version=$(sed -n 's/^version: *\([0-9A-Za-z.+-]*\).*/\1/p' pubspec.yaml)
out=build/android
rm -rf "$out"
mkdir -p "$out"
cp build/app/outputs/flutter-apk/app-release.apk "$out/noisr_${version}_android.apk"
cp build/app/outputs/bundle/release/app-release.aab "$out/noisr_${version}_android.aab"

# Shows which key they are signed with. keytool can't read the APK's signature,
# but both builds use the same key.
keytool -printcert -jarfile "$out"/*.aab | grep -E 'Owner:|SHA256:'
echo "Built $(echo "$out"/*)"
