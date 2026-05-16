import Foundation

struct RiskRule {
    let match: String
    let displayName: String
    let level: RiskLevel
    let reason: String
    let quitScriptName: String?
}

enum RiskLevel: String {
    case critical = "Critical"
    case high = "High"
    case medium = "Medium"
    case low = "Low"

    var icon: String {
        switch self {
        case .critical: return "[!]"
        case .high: return "[H]"
        case .medium: return "[M]"
        case .low: return "[L]"
        }
    }
}

struct RunningProcess: Hashable {
    let pid: Int32
    let command: String
}

struct RiskFinding {
    let process: RunningProcess
    let rule: RiskRule
}

enum Shell {
    @discardableResult
    static func run(_ executable: String, _ arguments: [String]) throws -> String {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = pipe

        try process.run()
        process.waitUntilExit()

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8) ?? ""
    }
}

final class ExamClean {
    private let rules: [RiskRule] = [
        RiskRule(match: "wechat", displayName: "WeChat", level: .critical, reason: "Messaging apps can show notifications during the exam.", quitScriptName: "WeChat"),
        RiskRule(match: "qq", displayName: "QQ", level: .critical, reason: "Messaging apps can show notifications during the exam.", quitScriptName: "QQ"),
        RiskRule(match: "discord", displayName: "Discord", level: .critical, reason: "Chat and voice apps can show calls, messages, or overlays.", quitScriptName: "Discord"),
        RiskRule(match: "telegram", displayName: "Telegram", level: .critical, reason: "Messaging apps can show notifications during the exam.", quitScriptName: "Telegram"),
        RiskRule(match: "messages", displayName: "Messages", level: .high, reason: "System messaging can show incoming texts.", quitScriptName: "Messages"),
        RiskRule(match: "facetime", displayName: "FaceTime", level: .high, reason: "Calls can interrupt the exam.", quitScriptName: "FaceTime"),
        RiskRule(match: "mail", displayName: "Mail", level: .medium, reason: "Mail clients can show notification banners.", quitScriptName: "Mail"),
        RiskRule(match: "calendar", displayName: "Calendar", level: .medium, reason: "Calendar alerts can appear over other apps.", quitScriptName: "Calendar"),
        RiskRule(match: "zoom", displayName: "Zoom", level: .critical, reason: "Meeting apps can show calls, overlays, and screen-sharing controls.", quitScriptName: "zoom.us"),
        RiskRule(match: "microsoft teams", displayName: "Microsoft Teams", level: .critical, reason: "Meeting apps can show calls, chats, and overlays.", quitScriptName: "Microsoft Teams"),
        RiskRule(match: "slack", displayName: "Slack", level: .critical, reason: "Chat apps can show notifications during the exam.", quitScriptName: "Slack"),
        RiskRule(match: "chrome", displayName: "Google Chrome", level: .high, reason: "Browsers and extensions can produce pop-ups and notifications.", quitScriptName: "Google Chrome"),
        RiskRule(match: "safari", displayName: "Safari", level: .high, reason: "Browsers and website notifications can interrupt the exam.", quitScriptName: "Safari"),
        RiskRule(match: "firefox", displayName: "Firefox", level: .high, reason: "Browsers and extensions can produce pop-ups and notifications.", quitScriptName: "Firefox"),
        RiskRule(match: "arc", displayName: "Arc", level: .high, reason: "Browsers and extensions can produce pop-ups and notifications.", quitScriptName: "Arc"),
        RiskRule(match: "dropbox", displayName: "Dropbox", level: .medium, reason: "Cloud sync clients can show sync or conflict notifications.", quitScriptName: "Dropbox"),
        RiskRule(match: "onedrive", displayName: "OneDrive", level: .medium, reason: "Cloud sync clients can show sync or account notifications.", quitScriptName: "OneDrive"),
        RiskRule(match: "google drive", displayName: "Google Drive", level: .medium, reason: "Cloud sync clients can show sync or account notifications.", quitScriptName: "Google Drive"),
        RiskRule(match: "steam", displayName: "Steam", level: .high, reason: "Game clients can show overlays, updates, and friend notifications.", quitScriptName: "Steam"),
        RiskRule(match: "obs", displayName: "OBS", level: .critical, reason: "Recording and streaming tools are high risk in secure testing.", quitScriptName: "OBS"),
        RiskRule(match: "loom", displayName: "Loom", level: .critical, reason: "Recording tools are high risk in secure testing.", quitScriptName: "Loom"),
        RiskRule(match: "screenflow", displayName: "ScreenFlow", level: .critical, reason: "Recording tools are high risk in secure testing.", quitScriptName: "ScreenFlow"),
        RiskRule(match: "teamviewer", displayName: "TeamViewer", level: .critical, reason: "Remote access tools are high risk in secure testing.", quitScriptName: "TeamViewer"),
        RiskRule(match: "anydesk", displayName: "AnyDesk", level: .critical, reason: "Remote access tools are high risk in secure testing.", quitScriptName: "AnyDesk"),
        RiskRule(match: "parallels", displayName: "Parallels", level: .high, reason: "Virtualization tools can create confusing background activity.", quitScriptName: "Parallels Desktop"),
        RiskRule(match: "grammarly", displayName: "Grammarly", level: .high, reason: "Writing assistant overlays can appear in text fields.", quitScriptName: "Grammarly Desktop"),
        RiskRule(match: "raycast", displayName: "Raycast", level: .medium, reason: "Launcher utilities can show overlays and background reminders.", quitScriptName: "Raycast"),
        RiskRule(match: "alfred", displayName: "Alfred", level: .medium, reason: "Launcher utilities can show overlays.", quitScriptName: "Alfred 5"),
        RiskRule(match: "notion", displayName: "Notion", level: .medium, reason: "Productivity apps can show reminders and sync notifications.", quitScriptName: "Notion"),
        RiskRule(match: "chatgpt", displayName: "ChatGPT", level: .critical, reason: "AI assistant apps should not be running during secure testing.", quitScriptName: "ChatGPT")
    ]

    func run(arguments: [String]) {
        let shouldQuit = arguments.contains("--quit-risky")
        let shouldReport = !arguments.contains("--no-report")

        printHeader()

        let processes = scanProcesses()
        let findings = match(processes: processes)
        printFindings(findings)
        printHealthChecks()
        printFocusReminder()

        if shouldQuit {
            quit(findings: findings)
        } else if !findings.isEmpty {
            print("")
            print("To ask these apps to quit, run:")
            print("  swift run examclean --quit-risky")
        }

        if shouldReport {
            do {
                let url = try writeReport(findings: findings, processes: processes)
                print("")
                print("Report saved:")
                print("  \(url.path)")
            } catch {
                print("")
                print("Could not write report: \(error.localizedDescription)")
            }
        }

        print("")
        print("Before the exam: open Bluebook only after this tool exits.")
        print("ExamClean does not run during the exam.")
    }

    private func printHeader() {
        print("ExamClean")
        print("Pre-exam cleanup for Bluebook/AP testing")
        print("")
    }

    private func scanProcesses() -> [RunningProcess] {
        do {
            let output = try Shell.run("/bin/ps", ["-axo", "pid=,comm="])
            return output.split(separator: "\n").compactMap { line in
                let trimmed = line.trimmingCharacters(in: .whitespaces)
                guard let space = trimmed.firstIndex(of: " ") else { return nil }
                let pidText = trimmed[..<space]
                let command = trimmed[space...].trimmingCharacters(in: .whitespaces)
                guard let pid = Int32(pidText) else { return nil }
                return RunningProcess(pid: pid, command: command)
            }
        } catch {
            print("Process scan failed: \(error.localizedDescription)")
            return []
        }
    }

    private func match(processes: [RunningProcess]) -> [RiskFinding] {
        var seen = Set<String>()
        var findings: [RiskFinding] = []

        for process in processes {
            let lower = process.command.lowercased()
            for rule in rules where lower.contains(rule.match) {
                let key = "\(process.pid)-\(rule.displayName)"
                if seen.insert(key).inserted {
                    findings.append(RiskFinding(process: process, rule: rule))
                }
            }
        }

        return findings.sorted {
            let lhs = severityRank($0.rule.level)
            let rhs = severityRank($1.rule.level)
            if lhs == rhs {
                return $0.rule.displayName < $1.rule.displayName
            }
            return lhs > rhs
        }
    }

    private func severityRank(_ level: RiskLevel) -> Int {
        switch level {
        case .critical: return 4
        case .high: return 3
        case .medium: return 2
        case .low: return 1
        }
    }

    private func printFindings(_ findings: [RiskFinding]) {
        if findings.isEmpty {
            print("No known risky apps found in the current process list.")
            return
        }

        print("Risky apps found:")
        for finding in findings {
            print("- \(finding.rule.level.icon) \(finding.rule.displayName) pid=\(finding.process.pid)")
            print("  \(finding.rule.reason)")
            print("  \(finding.process.command)")
        }
    }

    private func printHealthChecks() {
        print("")
        print("Manual checks before opening Bluebook:")
        print("- Turn on Do Not Disturb / Focus.")
        print("- Pause automatic software updates if one is pending.")
        print("- Plug in power and keep Wi-Fi stable.")
        print("- Restart the computer if memory pressure feels high or apps were frozen.")
        print("- Run Bluebook device check before exam day.")
    }

    private func printFocusReminder() {
        print("")
        print("macOS Focus shortcut:")
        print("  System Settings > Focus > Do Not Disturb")
    }

    private func quit(findings: [RiskFinding]) {
        let appNames = Set(findings.compactMap { $0.rule.quitScriptName })
        guard !appNames.isEmpty else { return }

        print("")
        print("Asking risky apps to quit...")
        for appName in appNames.sorted() {
            let script = """
            tell application "\(appName)"
                if it is running then quit
            end tell
            """
            do {
                _ = try Shell.run("/usr/bin/osascript", ["-e", script])
                print("- Quit request sent to \(appName)")
            } catch {
                print("- Could not quit \(appName): \(error.localizedDescription)")
            }
        }
    }

    private func writeReport(findings: [RiskFinding], processes: [RunningProcess]) throws -> URL {
        let fileManager = FileManager.default
        let reportsDirectory = fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Documents")
            .appendingPathComponent("ExamClean Reports")

        try fileManager.createDirectory(at: reportsDirectory, withIntermediateDirectories: true)

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withDashSeparatorInDate, .withColonSeparatorInTime]
        let timestamp = formatter.string(from: Date())
        let filename = "examclean-\(timestamp.replacingOccurrences(of: ":", with: "-")).txt"
        let url = reportsDirectory.appendingPathComponent(filename)

        var lines: [String] = []
        lines.append("ExamClean pre-exam report")
        lines.append("Generated: \(timestamp)")
        lines.append("")
        lines.append("Important boundary:")
        lines.append("ExamClean is designed to run before opening Bluebook, then exit. It is not an exam-time background monitor.")
        lines.append("")
        lines.append("Risk findings: \(findings.count)")
        for finding in findings {
            lines.append("- \(finding.rule.level.rawValue): \(finding.rule.displayName) pid=\(finding.process.pid)")
            lines.append("  \(finding.rule.reason)")
            lines.append("  \(finding.process.command)")
        }
        lines.append("")
        lines.append("Process count: \(processes.count)")
        lines.append("")
        lines.append("Recommended final steps:")
        lines.append("- Turn on Do Not Disturb / Focus.")
        lines.append("- Quit all apps except Bluebook.")
        lines.append("- Confirm power, Wi-Fi, and Bluebook device check.")
        lines.append("- Open Bluebook only after ExamClean exits.")

        try lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
        return url
    }
}

ExamClean().run(arguments: Array(CommandLine.arguments.dropFirst()))
