#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

SDK_PATH="/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk"
ARCH="$(uname -m)"
TARGET="${ARCH}-apple-macos13.0"
TEST_BIN="/tmp/cleanuninstall_verify_tests"

cat > /tmp/cleanuninstall_test_main.swift << 'EOF'
import Foundation

func check(_ condition: Bool, _ message: String) {
    if !condition {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

@main
struct VerifyRunner {
    static func main() async {
        let fm = FileManager.default
        let tempRoot = fm.temporaryDirectory
            .appendingPathComponent("CleanUninstallVerify-\(UUID().uuidString)", isDirectory: true)
        defer { try? fm.removeItem(at: tempRoot) }

        let userLib = tempRoot.appendingPathComponent("UserLibrary", isDirectory: true)
        let sysLib = tempRoot.appendingPathComponent("SysLibrary", isDirectory: true)
        let receiptsDir = tempRoot.appendingPathComponent("Receipts", isDirectory: true)
        let appURL = tempRoot.appendingPathComponent("DemoApp.app", isDirectory: true)

        do {
            try fm.createDirectory(at: appURL.appendingPathComponent("Contents"), withIntermediateDirectories: true)
            try fm.createDirectory(at: userLib.appendingPathComponent("Application Support/DemoApp"), withIntermediateDirectories: true)
            try fm.createDirectory(at: userLib.appendingPathComponent("Caches/com.example.demoapp"), withIntermediateDirectories: true)
            try fm.createDirectory(at: userLib.appendingPathComponent("Preferences"), withIntermediateDirectories: true)
            try fm.createDirectory(at: userLib.appendingPathComponent("Group Containers/TEAM123.com.example.demoapp"), withIntermediateDirectories: true)
            try fm.createDirectory(at: userLib.appendingPathComponent("LaunchAgents"), withIntermediateDirectories: true)
            try fm.createDirectory(at: sysLib.appendingPathComponent("Application Support"), withIntermediateDirectories: true)
            try fm.createDirectory(at: receiptsDir, withIntermediateDirectories: true)

            try Data("test".utf8).write(to: userLib.appendingPathComponent("Preferences/com.example.demoapp.plist"))
            try Data("apple".utf8).write(to: userLib.appendingPathComponent("Preferences/com.apple.demoapp.plist"))

            let agentPlist: [String: Any] = [
                "Label": "com.example.demoapp.helper",
                "ProgramArguments": [appURL.path + "/Contents/MacOS/DemoHelper"]
            ]
            let plistData = try PropertyListSerialization.data(fromPropertyList: agentPlist, format: .xml, options: 0)
            try plistData.write(to: userLib.appendingPathComponent("LaunchAgents/custom.helper.plist"))
            try Data("bom".utf8).write(to: receiptsDir.appendingPathComponent("com.example.demoapp.bom"))

            let app = InstalledApp(
                name: "DemoApp",
                bundleIdentifier: "com.example.demoapp",
                version: "1.0.0",
                url: appURL,
                appSize: 100,
                isRunning: false,
                isSystemProtected: false
            )

            let scanner = TraceScanner(
                userLibraryURL: userLib,
                systemLibraryURL: sysLib,
                receiptsURL: receiptsDir
            )

            let traces = scanner.scanTraces(for: app)
            let names = Set(traces.map { $0.url.lastPathComponent })

            check(names.contains("DemoApp.app"), "Debe detectar DemoApp.app")
            check(names.contains("DemoApp"), "Debe detectar Application Support/DemoApp")
            check(names.contains("com.example.demoapp"), "Debe detectar Caches/com.example.demoapp")
            check(names.contains("com.example.demoapp.plist"), "Debe detectar Preferences plist")
            check(names.contains("TEAM123.com.example.demoapp"), "Debe detectar Group Containers")
            check(names.contains("custom.helper.plist"), "Debe detectar LaunchAgent por ProgramArguments")
            check(names.contains("com.example.demoapp.bom"), "Debe detectar recibo .bom")
            check(!names.contains("com.apple.demoapp.plist"), "No debe tocar com.apple.*")

            let nonAdminTraces = traces.map { item -> TraceItem in
                var copy = item
                if copy.requiresAdmin { copy.isSelected = false }
                return copy
            }

            let uninstaller = AppUninstaller()
            let report = await uninstaller.uninstall(app: app, items: nonAdminTraces, mode: .deletePermanently)

            check(report.isFullSuccess, "La desinstalación de prueba debe completarse sin errores")
            check(!fm.fileExists(atPath: appURL.path), "DemoApp.app debe haberse eliminado")
            check(!fm.fileExists(atPath: userLib.appendingPathComponent("Caches/com.example.demoapp").path), "Caché debe haberse eliminado")
            check(!fm.fileExists(atPath: userLib.appendingPathComponent("Application Support/DemoApp").path), "Application Support debe haberse eliminado")

            print("PASS: Todas las verificaciones de TraceScanner y AppUninstaller pasaron correctamente.")
        } catch {
            fputs("FAIL: Error inesperado: \(error)\n", stderr)
            exit(1)
        }
    }
}
EOF

swiftc -parse-as-library \
    -sdk "$SDK_PATH" \
    -target "$TARGET" \
    -framework AppKit \
    Sources/CleanUninstall/Models/AppModels.swift \
    Sources/CleanUninstall/Services/FileSizeHelper.swift \
    Sources/CleanUninstall/Services/AppScanner.swift \
    Sources/CleanUninstall/Services/TraceScanner.swift \
    Sources/CleanUninstall/Services/AppUninstaller.swift \
    /tmp/cleanuninstall_test_main.swift \
    -o "$TEST_BIN"

"$TEST_BIN"
rm -f "$TEST_BIN" /tmp/cleanuninstall_test_main.swift
