#!/usr/bin/env bash
# Packs an app built with `flutter build ios --no-codesign` into an .ipa.
#
#   tool/package_ipa.sh <output.ipa> [Runner.app]
#
# The result is not signed. Sideloadly, AltStore and similar tools sign it with
# the Apple ID of the person who installs it.
set -euo pipefail

output=$1
app=${2:-build/ios/iphoneos/Runner.app}

mkdir -p "$(dirname "$output")"
output="$(cd "$(dirname "$output")" && pwd)/$(basename "$output")"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir "$work/Payload"
cp -R "$app" "$work/Payload/Runner.app"
rm -f "$output"
# -y keeps the symbolic links inside frameworks.
(cd "$work" && zip -qry "$output" Payload)

# Fail here rather than on somebody's phone.
unzip -tq "$output"
unzip -l "$output" Payload/Runner.app/Info.plist > /dev/null
echo "Packed $output"
