//
//  AvdController.swift
//  MAA
//
//  Created for the local AVD named maa.
//

import AppKit
import Foundation

/// Starts and stops the Android emulator AVD `maa` at `emulator-5554`.
enum LocalAvd {
    static let name = "maa"
    static let bootTimeout: TimeInterval = 180
    static let closeAfterRunKey = "CloseLocalAvdAfterRun"

    static func manages(address: String, touchMode: MaaTouchMode) -> Bool {
        guard touchMode != .MacPlayTools else { return false }
        switch address.trimmingCharacters(in: .whitespacesAndNewlines) {
        case "emulator-5554", "127.0.0.1:5555", "localhost:5555":
            return true
        default:
            return false
        }
    }

    static func ensureRunning(adbPath: String, serial: String) async throws -> Bool {
        if await isBooted(adbPath: adbPath, serial: serial) {
            return false
        }
        try await launch()
        let deadline = Date().addingTimeInterval(bootTimeout)
        while Date() < deadline {
            if await isBooted(adbPath: adbPath, serial: serial) {
                return true
            }
            try await Task.sleep(nanoseconds: 2_000_000_000)
        }
        throw launchError("AVD maa did not finish booting")
    }

    static func shutdown() async throws {
        let result = commandDirectory().appending(path: "maa-avd-stop-result")
        try? FileManager.default.removeItem(at: result)
        try await request("stop")
        let deadline = Date().addingTimeInterval(15)
        while Date() < deadline {
            if let text = try? String(contentsOf: result, encoding: .utf8), !text.isEmpty {
                if text.contains("OK") {
                    return
                }
                throw launchError(text.trimmingCharacters(in: .whitespacesAndNewlines))
            }
            try await Task.sleep(nanoseconds: 300_000_000)
        }
        throw launchError("AVD maa did not exit")
    }

    private static func launch() async throws {
        try await request("start")
    }

    /// The sandbox strips arguments from `NSWorkspace.openApplication`, so the helper
    /// reads this file from MAA's container instead.
    private static func request(_ action: String) async throws {
        let directory = commandDirectory()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appending(path: "maa-avd-action")
        try action.write(to: url, atomically: false, encoding: .utf8)
        try await openHelper(arguments: [])
    }

    private static func commandDirectory() -> URL {
        let home: String
        if let dir = getpwuid(getuid())?.pointee.pw_dir {
            home = String(cString: dir)
        } else {
            home = "/Users/\(NSUserName())"
        }
        return URL(fileURLWithPath: home)
            .appending(path: "Library/Application Support/MAA")
    }

    /// A sandboxed child stays sandboxed, and `/usr/bin/python3` refuses to run there.
    /// The helper is a separate app installed in `~/Applications`, so Launch Services
    /// starts it outside the sandbox. The sandboxed app cannot create that bundle itself.
    private static var helperURL: URL {
        // homeDirectoryForCurrentUser is the sandbox container, not the real home.
        let home: String
        if let dir = getpwuid(getuid())?.pointee.pw_dir {
            home = String(cString: dir)
        } else {
            home = "/Users/\(NSUserName())"
        }
        return URL(fileURLWithPath: home).appending(path: "Applications/MAAAvdLauncher.app")
    }

    @MainActor
    private static func openHelper(arguments: [String]) async throws {
        let helper = helperURL
        let config = NSWorkspace.OpenConfiguration()
        config.activates = false
        config.createsNewApplicationInstance = true
        config.arguments = arguments
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            NSWorkspace.shared.openApplication(at: helper, configuration: config) { _, error in
                if let error {
                    continuation.resume(throwing: launchError("\(helper.path): \(error.localizedDescription)"))
                } else {
                    continuation.resume()
                }
            }
        }
    }

    private static func launchError(_ message: String) -> NSError {
        NSError(domain: "LocalAvd", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }

    private static func isBooted(adbPath: String, serial: String) async -> Bool {
        let output = await adb(adbPath, arguments: ["-s", serial, "shell", "getprop", "sys.boot_completed"])
        return output.trimmingCharacters(in: .whitespacesAndNewlines) == "1"
    }

    private static func adb(_ adbPath: String, arguments: [String]) async -> String {
        await Task.detached {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: adbPath)
            process.arguments = arguments
            let output = Pipe()
            process.standardOutput = output
            process.standardError = Pipe()
            do {
                try process.run()
            } catch {
                return ""
            }
            process.waitUntilExit()
            let data = output.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8) ?? ""
        }.value
    }

}
