#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

APP_DIR="$ROOT_DIR/dist/CleanUninstall.app"
ARCH_BUILD_DIR="$ROOT_DIR/dist/arch"
rm -rf "$APP_DIR" "$ARCH_BUILD_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources" "$ARCH_BUILD_DIR"

SDK_PATH="/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk"
if command -v xcrun >/dev/null 2>&1; then
    DETECTED_SDK="$(xcrun --sdk macosx --show-sdk-path 2>/dev/null || true)"
    if [ -n "$DETECTED_SDK" ]; then
        SDK_PATH="$DETECTED_SDK"
    fi
fi

SWIFT_SOURCES=(
    Sources/CleanUninstall/Models/AppModels.swift
    Sources/CleanUninstall/Services/FileSizeHelper.swift
    Sources/CleanUninstall/Services/AppScanner.swift
    Sources/CleanUninstall/Services/TraceScanner.swift
    Sources/CleanUninstall/Services/AppUninstaller.swift
    Sources/CleanUninstall/Services/Localization.swift
    Sources/CleanUninstall/ViewModels/UninstallerViewModel.swift
    Sources/CleanUninstall/Views/AppDetailView.swift
    Sources/CleanUninstall/Views/ContentView.swift
    Sources/CleanUninstall/CleanUninstallApp.swift
)

for ARCH in x86_64 arm64; do
    TARGET="${ARCH}-apple-macos13.0"
    echo "==> Compilando CleanUninstall para $TARGET usando SDK $SDK_PATH..."
    swiftc -O -parse-as-library \
        -sdk "$SDK_PATH" \
        -target "$TARGET" \
        -framework AppKit \
        -framework SwiftUI \
        -framework UniformTypeIdentifiers \
        "${SWIFT_SOURCES[@]}" \
        -o "$ARCH_BUILD_DIR/CleanUninstall_${ARCH}"
done

echo "==> Combinando binario Universal (x86_64 + arm64) con lipo..."
lipo -create \
    "$ARCH_BUILD_DIR/CleanUninstall_x86_64" \
    "$ARCH_BUILD_DIR/CleanUninstall_arm64" \
    -output "$APP_DIR/Contents/MacOS/CleanUninstall"
rm -rf "$ARCH_BUILD_DIR"

chmod +x "$APP_DIR/Contents/MacOS/CleanUninstall"

if [ -f "$ROOT_DIR/assets/AppIcon.icns" ]; then
    cp "$ROOT_DIR/assets/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"
fi

cat > "$APP_DIR/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>es</string>
    <key>CFBundleExecutable</key>
    <string>CleanUninstall</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.cleanuninstall.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>CleanUninstall</string>
    <key>CFBundleDisplayName</key>
    <string>CleanUninstall</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>2</string>
    <key>LSArchitecturePriority</key>
    <array>
        <string>arm64</string>
        <string>x86_64</string>
    </array>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
EOF

echo "==> Firmando paquete (ad-hoc)..."
codesign --force --deep --sign - "$APP_DIR"
lipo -info "$APP_DIR/Contents/MacOS/CleanUninstall"

echo "Paquete Universal .app creado en: $APP_DIR"
