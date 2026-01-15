#!/bin/bash

echo "Installing ZPL Printer..."

# Remove old version if it exists
if [ -d "/Applications/ZPLPrinter.app" ]; then
    echo "Removing old version..."
    rm -rf "/Applications/ZPLPrinter.app"
fi

# Copy to Applications
echo "Copying to /Applications..."
cp -R ZPLPrinter.app /Applications/

# Register the app with Launch Services
echo "Registering with macOS..."
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f /Applications/ZPLPrinter.app

# Kill the Launch Services database to force refresh
killall Finder 2>/dev/null || true

echo ""
echo "Installation complete!"
echo ""
echo "To use:"
echo "1. Right-click any .zpl file"
echo "2. Select 'Get Info'"
echo "3. Under 'Open with:', select 'ZPL Printer'"
echo "4. Click 'Change All...'"
echo "5. Click the printer icon in the menu bar to configure printers"
echo ""
echo "Or simply: Right-click a .zpl file > Open With > ZPL Printer"
