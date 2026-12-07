//
//  AvdController.swift
//  MAA
//
//  Created for the local AVD named maa.
//

import Foundation

/// Starts and stops the Android emulator AVD `maa` at `emulator-5554`.
enum LocalAvd {
    static let name = "maa"
    static let bootTimeout: TimeInterval = 180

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
        throw MAAError.gameStartFailed
    }

    static func shutdown(adbPath: String, serial: String) async {
        _ = await adb(adbPath, arguments: ["-s", serial, "emu", "kill"])
    }

    private static var executableURL: URL? {
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/Android/sdk/emulator/emulator")
        return FileManager.default.isExecutableFile(atPath: url.path) ? url : nil
    }

    private static func launch() async throws {
        try await MainActor.run {
            try launchOnMainActor()
        }
    }

    @MainActor
    private static func launchOnMainActor() throws {
        guard let executableURL else {
            throw MAAError.gameStartFailed
        }
        let script = """
        import os
        emulator = \(pythonLiteral(executableURL.path))
        args = [emulator, "-avd", "\(name)", "-netdelay", "none", "-netspeed", "full", "-no-boot-anim", "-gpu", "auto", "-feature", "-Vulkan"]
        if os.fork() > 0:
            raise SystemExit(0)
        os.setsid()
        if os.fork() > 0:
            os._exit(0)
        fd = os.open("/tmp/maa-avd.log", os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o644)
        os.dup2(fd, 1)
        os.dup2(fd, 2)
        devnull = os.open("/dev/null", os.O_RDONLY)
        os.dup2(devnull, 0)
        os.execv(emulator, args)
        """
        let scriptURL = FileManager.default.temporaryDirectory.appending(path: "maa-avd-launch.py")
        try script.write(to: scriptURL, atomically: true, encoding: .utf8)
        let source = "do shell script \"/usr/bin/python3 \(shellQuote(scriptURL.path))\""
        var error: NSDictionary?
        let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
        if result == nil || error != nil {
            throw MAAError.gameStartFailed
        }
    }

    private static func pythonLiteral(_ value: String) -> String {
        let escaped = value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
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

    private static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}
