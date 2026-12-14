import XCTest
@testable import CleanUninstall

final class TraceScannerTests: XCTestCase {
    private var tempRoot: URL!
    private var userLib: URL!
    private var sysLib: URL!
    private var receiptsDir: URL!
    private var appURL: URL!

    override func setUpWithError() throws {
        tempRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("CleanUninstallTests-\(UUID().uuidString)", isDirectory: true)
        userLib = tempRoot.appendingPathComponent("UserLibrary", isDirectory: true)
        sysLib = tempRoot.appendingPathComponent("SysLibrary", isDirectory: true)
        receiptsDir = tempRoot.appendingPathComponent("Receipts", isDirectory: true)
        appURL = tempRoot.appendingPathComponent("DemoApp.app", isDirectory: true)

        try FileManager.default.createDirectory(at: appURL.appendingPathComponent("Contents"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: userLib.appendingPathComponent("Application Support/DemoApp"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: userLib.appendingPathComponent("Caches/com.example.demoapp"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: userLib.appendingPathComponent("Preferences"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: userLib.appendingPathComponent("Group Containers/TEAM123.com.example.demoapp"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: userLib.appendingPathComponent("LaunchAgents"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: sysLib.appendingPathComponent("Application Support"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: receiptsDir, withIntermediateDirectories: true)

        // Archivo de preferencias coincidente
        try Data("test".utf8).write(to: userLib.appendingPathComponent("Preferences/com.example.demoapp.plist"))
        // Archivo de Apple que NO debe tocarse
        try Data("apple".utf8).write(to: userLib.appendingPathComponent("Preferences/com.apple.demoapp.plist"))
        // LaunchAgent con nombre distinto pero que apunta al .app
        let agentPlist: [String: Any] = [
            "Label": "com.example.demoapp.helper",
            "ProgramArguments": [appURL.path + "/Contents/MacOS/DemoHelper"]
        ]
        let plistData = try PropertyListSerialization.data(fromPropertyList: agentPlist, format: .xml, options: 0)
        try plistData.write(to: userLib.appendingPathComponent("LaunchAgents/custom.helper.plist"))

        // Recibo .bom
        try Data("bom".utf8).write(to: receiptsDir.appendingPathComponent("com.example.demoapp.bom"))
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: tempRoot)
    }

    func testScanTracesFindsAllMatchingTracesAndSkipsAppleFiles() {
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
        let paths = Set(traces.map { $0.url.lastPathComponent })

        XCTAssertTrue(paths.contains("DemoApp.app"))
        XCTAssertTrue(paths.contains("DemoApp"))
        XCTAssertTrue(paths.contains("com.example.demoapp"))
        XCTAssertTrue(paths.contains("com.example.demoapp.plist"))
        XCTAssertTrue(paths.contains("TEAM123.com.example.demoapp"))
        XCTAssertTrue(paths.contains("custom.helper.plist"))
        XCTAssertTrue(paths.contains("com.example.demoapp.bom"))
        XCTAssertFalse(paths.contains("com.apple.demoapp.plist"))
    }

    func testPermanentUninstallRemovesSelectedItems() async {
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

        // Excluir el recibo que marca requiresAdmin=true para probar eliminación directa sin prompt
        let traces = scanner.scanTraces(for: app).map { item -> TraceItem in
            var copy = item
            if copy.requiresAdmin { copy.isSelected = false }
            return copy
        }

        let uninstaller = AppUninstaller()
        let report = await uninstaller.uninstall(app: app, items: traces, mode: .deletePermanently)

        XCTAssertTrue(report.isFullSuccess)
        XCTAssertFalse(FileManager.default.fileExists(atPath: appURL.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: userLib.appendingPathComponent("Caches/com.example.demoapp").path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: userLib.appendingPathComponent("Application Support/DemoApp").path))
    }
}
