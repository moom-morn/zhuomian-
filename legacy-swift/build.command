#!/bin/zsh
set -eu
cd "${0:A:h}"
app='小橘.app'
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Portrait.png "$app/Contents/Resources/Portrait.png"
cp Info.plist "$app/Contents/Info.plist"
swiftc -target arm64-apple-macosx13.0 -import-objc-header Notifications.h -O -module-cache-path "${TMPDIR:-/tmp}/MochiCache" Activity.swift Cat.swift main.swift -o "$app/Contents/MacOS/Mochi"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
