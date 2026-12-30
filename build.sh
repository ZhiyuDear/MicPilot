set -e
mkdir -p MicPilot.app/Contents/MacOS
mkdir -p MicPilot.app/Contents/Resources
cp Assets/MicPilot.icns MicPilot.app/Contents/Resources/
cp -R Assets/*.lproj MicPilot.app/Contents/Resources/
cp Info.plist MicPilot.app/Contents/Info.plist
swiftc -swift-version 5 -O -module-cache-path "$PWD/modules" main.swift -o MicPilot.app/Contents/MacOS/MicPilot
codesign --force --sign - MicPilot.app
codesign --verify --strict MicPilot.app
