import Foundation

/// Configuration for CodexBar, stored as JSON on Linux and using UserDefaults on macOS.
public struct CodexBarConfig: Codable, Sendable {
    /// Provider toggle states (provider CLI name -> enabled).
    public var providerToggles: [String: Bool]

    /// Refresh interval in seconds for waybar/status bar updates.
    public var refreshInterval: Int

    /// Waybar-specific configuration.
    public var waybar: WaybarConfig

    public struct WaybarConfig: Codable, Sendable {
        /// Output format: "compact" or "detailed".
        public var format: String

        /// Whether to show provider name in tooltip.
        public var showProvider: Bool

        /// Warning threshold percentage.
        public var warningThreshold: Double

        /// Critical threshold percentage.
        public var criticalThreshold: Double

        public init(
            format: String = "compact",
            showProvider: Bool = true,
            warningThreshold: Double = 60.0,
            criticalThreshold: Double = 80.0)
        {
            self.format = format
            self.showProvider = showProvider
            self.warningThreshold = warningThreshold
            self.criticalThreshold = criticalThreshold
        }
    }

    public init(
        providerToggles: [String: Bool] = [:],
        refreshInterval: Int = 300,
        waybar: WaybarConfig = WaybarConfig())
    {
        self.providerToggles = providerToggles
        self.refreshInterval = refreshInterval
        self.waybar = waybar
    }

    /// Returns default configuration with all providers using their default enabled states.
    public static var `default`: CodexBarConfig {
        var toggles: [String: Bool] = [:]
        for (_, meta) in ProviderDefaults.metadata {
            toggles[meta.cliName] = meta.defaultEnabled
        }
        return CodexBarConfig(providerToggles: toggles)
    }
}

/// Manages CodexBar configuration persistence.
/// On Linux: Reads/writes JSON to ~/.config/codexbar/config.json
/// On macOS: Falls back to UserDefaults for compatibility with the macOS app
public enum ConfigStore {
    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()

    private static let decoder = JSONDecoder()

    /// Loads the current configuration.
    public static func load() -> CodexBarConfig {
        #if os(Linux)
        return self.loadFromFile() ?? .default
        #else
        return self.loadFromUserDefaults() ?? .default
        #endif
    }

    /// Saves configuration.
    public static func save(_ config: CodexBarConfig) throws {
        #if os(Linux)
        try self.saveToFile(config)
        #else
        self.saveToUserDefaults(config)
        #endif
    }

    /// Loads provider toggles in the format expected by CLIEntry.
    /// Returns a dictionary of provider CLI name -> enabled state.
    public static func loadProviderToggles() -> [String: Bool] {
        self.load().providerToggles
    }

    // MARK: - Linux File-Based Storage

    #if os(Linux)
    private static func loadFromFile() -> CodexBarConfig? {
        let configFile = PlatformPaths.configFile
        guard FileManager.default.fileExists(atPath: configFile.path) else {
            return nil
        }

        do {
            let data = try Data(contentsOf: configFile)
            return try self.decoder.decode(CodexBarConfig.self, from: data)
        } catch {
            // Log error but return nil to use defaults
            CodexBarLog.logger("config").warning("Failed to load config: \(error.localizedDescription)")
            return nil
        }
    }

    private static func saveToFile(_ config: CodexBarConfig) throws {
        let configFile = PlatformPaths.configFile
        try PlatformPaths.ensureConfigDirExists()

        let data = try self.encoder.encode(config)
        try data.write(to: configFile, options: .atomic)
    }
    #endif

    // MARK: - macOS UserDefaults Storage (for compatibility)

    #if os(macOS)
    private static let macOSDomains = [
        "com.steipete.codexbar",
        "com.steipete.codexbar.debug",
    ]

    private static func loadFromUserDefaults() -> CodexBarConfig? {
        var toggles: [String: Bool] = [:]

        // Try app domains first
        for domain in self.macOSDomains {
            if let dict = UserDefaults(suiteName: domain)?.dictionary(forKey: "providerToggles")
                as? [String: Bool],
               !dict.isEmpty
            {
                toggles = dict
                break
            }
        }

        // Fall back to standard defaults
        if toggles.isEmpty {
            toggles = UserDefaults.standard.dictionary(forKey: "providerToggles") as? [String: Bool] ?? [:]
        }

        if toggles.isEmpty {
            return nil
        }

        return CodexBarConfig(providerToggles: toggles)
    }

    private static func saveToUserDefaults(_ config: CodexBarConfig) {
        UserDefaults.standard.set(config.providerToggles, forKey: "providerToggles")
    }
    #endif

    // MARK: - Initialization Helpers

    /// Creates a default config file if one doesn't exist (Linux only).
    public static func ensureConfigExists() throws {
        #if os(Linux)
        let configFile = PlatformPaths.configFile
        if !FileManager.default.fileExists(atPath: configFile.path) {
            try self.save(.default)
        }
        #endif
    }
}
