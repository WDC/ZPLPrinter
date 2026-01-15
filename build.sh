#!/bin/bash

echo "Building ZPL Printer..."

# Create app bundle structure
mkdir -p ZPLPrinter.app/Contents/MacOS
mkdir -p ZPLPrinter.app/Contents/Resources

# Copy icon if it exists
if [ -f "AppIcon.icns" ]; then
    cp AppIcon.icns ZPLPrinter.app/Contents/Resources/
    echo "Icon copied to app bundle"
fi

# Create Info.plist
cat > ZPLPrinter.app/Contents/Info.plist << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>ZPLPrinter</string>
    <key>CFBundleIdentifier</key>
    <string>com.zplprinter.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>ZPL Printer</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>LSMinimumSystemVersion</key>
    <string>10.15</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeExtensions</key>
            <array>
                <string>zpl</string>
            </array>
            <key>CFBundleTypeName</key>
            <string>ZPL File</string>
            <key>CFBundleTypeRole</key>
            <string>Editor</string>
            <key>LSHandlerRank</key>
            <string>Owner</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>public.data</string>
            </array>
        </dict>
    </array>
</dict>
</plist>
EOF

# Compile Swift application
swiftc -o ZPLPrinter.app/Contents/MacOS/ZPLPrinter main.swift -framework Cocoa -framework SwiftUI

if [ $? -eq 0 ]; then
    echo "Build successful!"
    echo "To install: Copy ZPLPrinter.app to /Applications/"
    echo "To use: Double-click any .zpl file"
else
    echo "Build failed!"
    exit 1
fi
