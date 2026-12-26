#!/usr/bin/env bash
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
(cd "$work" && zip -qry "$output" Payload)

unzip -tq "$output"
unzip -l "$output" Payload/Runner.app/Info.plist > /dev/null
echo "Packed $output"
