#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
name=OnishiTyping
version=0.1.0
id=com.yukurust.onishityping
app="dist/$name.app"
res="$app/Contents/Resources"
swift build -c release
mkdir -p "$res" "$app/Contents/MacOS" dist/Icon.iconset
cp "$(swift build -c release --show-bin-path)/$name" "$app/Contents/MacOS/"
for size in 16 32 128 256 512; do
 for scale in 1 2; do
 suffix=""
 if [[ $scale == 2 ]]; then suffix=@2x; fi
 rsvg-convert -w $((size*scale)) Assets/Icon.svg -o "dist/Icon.iconset/icon_${size}x${size}${suffix}.png"
 done
done
iconutil -c icns dist/Icon.iconset -o "$res/Icon.icns"
cp dist/Icon.iconset/icon_512x512@2x.png "$res/Icon1024.png"
rsvg-convert -w 40 Assets/MenuTemplate.svg -o "$res/MenuTemplate.png"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>$name</string>
<key>CFBundleName</key><string>$name</string>
<key>CFBundleIdentifier</key><string>$id</string>
<key>CFBundleIconFile</key><string>Icon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>CFBundleURLTypes</key><array><dict><key>CFBundleURLSchemes</key><array><string>onishityping</string></array></dict></array>
</dict></plist>
PLIST
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
ditto -c -k --keepParent "$app" "dist/$name-$version.zip"
