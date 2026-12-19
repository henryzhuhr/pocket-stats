#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../apps/ios"
out=$(mktemp -d)
swiftc Collectors/*.swift Core/{HomeLink,Readings}.swift Tests/main.swift -o "$out/tests"
"$out/tests"
for target in PocketStats PocketStatsLab; do
  for platform in iOS "iOS Simulator"; do
    xcodebuild -quiet -scheme "$target" -configuration Release -destination "generic/platform=$platform" -derivedDataPath "$out" CODE_SIGNING_ALLOWED=NO build
  done
done
python3 ../../scripts/check.py "$out"/Build/Products/Release-iphone*
