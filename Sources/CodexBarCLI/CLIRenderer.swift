import CodexBarCore
import Foundation

enum CLIRenderer {
    static func renderText(
        provider: UsageProvider,
        snapshot: UsageSnapshot,
        credits: CreditsSnapshot?,
        context: RenderContext) -> String
    {
        let meta = ProviderDefaults.metadata[provider]!
        var lines: [String] = []
        lines.append(context.header)

        lines.append(self.rateLine(title: meta.sessionLabel, window: snapshot.primary))
        if let reset = snapshot.primary.resetDescription {
            lines.append(self.resetLine(reset))
        }

        if let weekly = snapshot.secondary {
            lines.append(self.rateLine(title: meta.weeklyLabel, window: weekly))
            if let reset = weekly.resetDescription {
                lines.append(self.resetLine(reset))
            }
        }

        if meta.supportsOpus, let opus = snapshot.tertiary {
            lines.append(self.rateLine(title: meta.opusLabel ?? "Sonnet", window: opus))
            if let reset = opus.resetDescription {
                lines.append(self.resetLine(reset))
            }
        }

        if provider == .codex, let credits {
            lines.append("Credits: \(UsageFormatter.creditsString(from: credits.remaining))")
        }

        if let email = snapshot.accountEmail, !email.isEmpty {
            lines.append("Account: \(email)")
        }
        if let plan = snapshot.loginMethod, !plan.isEmpty {
            lines.append("Plan: \(plan.capitalized)")
        }

        if let status = context.status {
            let statusLine = "Status: \(status.indicator.label)\(status.descriptionSuffix)"
            lines.append(self.colorize(statusLine, indicator: status.indicator, useColor: context.useColor))
        }

        return lines.joined(separator: "\n")
    }

    static func rateLine(title: String, window: RateWindow) -> String {
        let text = UsageFormatter.usageLine(remaining: window.remainingPercent, used: window.usedPercent)
        return "\(title): \(text)"
    }

    private static func resetLine(_ reset: String) -> String {
        let trimmed = reset.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasPrefix("resets") { return trimmed }
        return "Resets \(trimmed)"
    }

    private static func colorize(
        _ text: String,
        indicator: ProviderStatusPayload.ProviderStatusIndicator,
        useColor: Bool)
        -> String
    {
        guard useColor else { return text }
        let code = switch indicator {
        case .none: "32" // green
        case .minor: "33" // yellow
        case .major, .critical: "31" // red
        case .maintenance: "34" // blue
        case .unknown: "90" // gray
        }
        return "\u{001B}[\(code)m\(text)\u{001B}[0m"
    }
}

struct RenderContext {
    let header: String
    let status: ProviderStatusPayload?
    let useColor: Bool
}

// MARK: - Waybar Output

/// Waybar-compatible JSON output structure.
struct WaybarOutput: Encodable {
    /// Main text displayed in the bar.
    let text: String
    /// Tooltip shown on hover.
    let tooltip: String
    /// CSS class for styling (normal, warning, critical).
    let `class`: String
    /// Alternative text for accessibility.
    let alt: String

    init(text: String, tooltip: String, cssClass: String, alt: String = "codexbar") {
        self.text = text
        self.tooltip = tooltip
        self.class = cssClass
        self.alt = alt
    }
}

extension CLIRenderer {
    /// Renders provider payloads as Waybar-compatible JSON.
    /// Shows the lowest remaining percentage across all providers.
    static func renderWaybar(
        _ payloads: [ProviderPayload],
        config: CodexBarConfig = ConfigStore.load())
        -> String
    {
        guard !payloads.isEmpty else {
            return self.encodeWaybar(WaybarOutput(
                text: "?",
                tooltip: "No provider data available",
                cssClass: "error"))
        }

        // Calculate usage percentages for each provider
        var providerUsages: [(name: String, usedPercent: Double)] = []
        for payload in payloads {
            let used = payload.usage.primary.usedPercent ?? 0
            providerUsages.append((name: payload.provider.capitalized, usedPercent: used))
        }

        // Find the highest used percentage (lowest remaining)
        let maxUsed = providerUsages.map(\.usedPercent).max() ?? 0
        let remaining = 100 - maxUsed

        // Build tooltip with all provider percentages
        let tooltipParts = providerUsages.map { provider in
            let remaining = 100 - provider.usedPercent
            return "\(provider.name): \(Int(remaining))%"
        }
        let tooltip = tooltipParts.joined(separator: " | ")

        // Determine CSS class based on thresholds
        let cssClass: String
        if maxUsed >= config.waybar.criticalThreshold {
            cssClass = "critical"
        } else if maxUsed >= config.waybar.warningThreshold {
            cssClass = "warning"
        } else {
            cssClass = "normal"
        }

        // Format text based on config
        let text: String
        switch config.waybar.format {
        case "detailed":
            text = "\(Int(remaining))% remaining"
        default:  // "compact"
            text = "\(Int(remaining))%"
        }

        let output = WaybarOutput(
            text: text,
            tooltip: tooltip,
            cssClass: cssClass)

        return self.encodeWaybar(output)
    }

    private static func encodeWaybar(_ output: WaybarOutput) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(output),
              let json = String(data: data, encoding: .utf8)
        else {
            return #"{"text":"!","tooltip":"Encoding error","class":"error"}"#
        }
        return json
    }
}
