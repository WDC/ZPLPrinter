#!/bin/bash

# Create iconset directory
mkdir -p AppIcon.iconset

# Create a simple printer icon using SF Symbols
# We'll use sips to create different sizes from a base image

# First, let's create a simple icon using Python's PIL if available,
# otherwise we'll use a system approach with SF Symbols

cat > /tmp/create_icon.swift << 'EOF'
import Cocoa
import Foundation

let size: CGFloat = 1024
let image = NSImage(size: NSSize(width: size, height: size))

image.lockFocus()

// Background - rounded square
let backgroundColor = NSColor(red: 0.2, green: 0.4, blue: 0.8, alpha: 1.0)
backgroundColor.setFill()
let backgroundPath = NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: size, height: size),
                                   xRadius: size * 0.2, yRadius: size * 0.2)
backgroundPath.fill()

// White printer icon (simplified)
NSColor.white.setFill()

// Printer body
let printerBody = NSBezierPath(rect: NSRect(x: size * 0.2, y: size * 0.3,
                                             width: size * 0.6, height: size * 0.4))
printerBody.fill()

// Paper tray
let paperTray = NSBezierPath(rect: NSRect(x: size * 0.25, y: size * 0.15,
                                          width: size * 0.5, height: size * 0.15))
paperTray.fill()

// Paper sheet
NSColor(white: 0.9, alpha: 1.0).setFill()
let paper = NSBezierPath(rect: NSRect(x: size * 0.3, y: size * 0.5,
                                      width: size * 0.4, height: size * 0.3))
paper.fill()

// Lines on paper
NSColor(white: 0.7, alpha: 1.0).setStroke()
for i in 0..<4 {
    let y = size * (0.55 + CGFloat(i) * 0.05)
    let line = NSBezierPath()
    line.move(to: NSPoint(x: size * 0.35, y: y))
    line.line(to: NSPoint(x: size * 0.65, y: y))
    line.lineWidth = 3
    line.stroke()
}

image.unlockFocus()

// Save as PNG
if let tiffData = image.tiffRepresentation,
   let bitmapImage = NSBitmapImageRep(data: tiffData),
   let pngData = bitmapImage.representation(using: .png, properties: [:]) {
    try? pngData.write(to: URL(fileURLWithPath: "/tmp/icon_base.png"))
}

print("Icon created")
EOF

# Compile and run the Swift script to create base icon
swiftc -o /tmp/create_icon /tmp/create_icon.swift -framework Cocoa
/tmp/create_icon

# Generate all required icon sizes using sips
sips -z 16 16     /tmp/icon_base.png --out AppIcon.iconset/icon_16x16.png
sips -z 32 32     /tmp/icon_base.png --out AppIcon.iconset/icon_16x16@2x.png
sips -z 32 32     /tmp/icon_base.png --out AppIcon.iconset/icon_32x32.png
sips -z 64 64     /tmp/icon_base.png --out AppIcon.iconset/icon_32x32@2x.png
sips -z 128 128   /tmp/icon_base.png --out AppIcon.iconset/icon_128x128.png
sips -z 256 256   /tmp/icon_base.png --out AppIcon.iconset/icon_128x128@2x.png
sips -z 256 256   /tmp/icon_base.png --out AppIcon.iconset/icon_256x256.png
sips -z 512 512   /tmp/icon_base.png --out AppIcon.iconset/icon_256x256@2x.png
sips -z 512 512   /tmp/icon_base.png --out AppIcon.iconset/icon_512x512.png
sips -z 1024 1024 /tmp/icon_base.png --out AppIcon.iconset/icon_512x512@2x.png

# Convert iconset to icns
iconutil -c icns AppIcon.iconset -o AppIcon.icns

# Clean up
rm -rf AppIcon.iconset
rm /tmp/icon_base.png
rm /tmp/create_icon.swift
rm /tmp/create_icon

echo "AppIcon.icns created successfully!"
