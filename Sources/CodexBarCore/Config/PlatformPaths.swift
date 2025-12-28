import Foundation

/// Platform-specific paths following XDG Base Directory Specification on Linux
/// and standard macOS conventions on Apple platforms.
public enum PlatformPaths {
    /// The user's home directory.
    public static var home: URL {
        FileManager.default.homeDirectoryForCurrentUser
    }

    /// Configuration directory for CodexBar settings.
    /// - Linux: `~/.config/codexbar/`
    /// - macOS: `~/Library/Application Support/CodexBar/`
    public static var configDir: URL {
        #if os(Linux)
        // XDG_CONFIG_HOME or default ~/.config
        if let xdgConfig = ProcessInfo.processInfo.environment["XDG_CONFIG_HOME"],
           !xdgConfig.isEmpty
        {
            return URL(fileURLWithPath: xdgConfig)
                .appendingPathComponent("codexbar", isDirectory: true)
        }
        return self.home
            .appendingPathComponent(".config", isDirectory: true)
            .appendingPathComponent("codexbar", isDirectory: true)
        #else
        return self.home
            .appendingPathComponent("Library", isDirectory: true)
            .appendingPathComponent("Application Support", isDirectory: true)
            .appendingPathComponent("CodexBar", isDirectory: true)
        #endif
    }

    /// Data directory for CodexBar persistent data (sessions, tokens, etc.).
    /// - Linux: `~/.local/share/codexbar/`
    /// - macOS: `~/Library/Application Support/CodexBar/`
    public static var dataDir: URL {
        #if os(Linux)
        // XDG_DATA_HOME or default ~/.local/share
        if let xdgData = ProcessInfo.processInfo.environment["XDG_DATA_HOME"],
           !xdgData.isEmpty
        {
            return URL(fileURLWithPath: xdgData)
                .appendingPathComponent("codexbar", isDirectory: true)
        }
        return self.home
            .appendingPathComponent(".local", isDirectory: true)
            .appendingPathComponent("share", isDirectory: true)
            .appendingPathComponent("codexbar", isDirectory: true)
        #else
        // macOS uses same directory for config and data
        return self.configDir
        #endif
    }

    /// Cache directory for temporary/regenerable data.
    /// - Linux: `~/.cache/codexbar/`
    /// - macOS: `~/Library/Caches/CodexBar/`
    public static var cacheDir: URL {
        #if os(Linux)
        // XDG_CACHE_HOME or default ~/.cache
        if let xdgCache = ProcessInfo.processInfo.environment["XDG_CACHE_HOME"],
           !xdgCache.isEmpty
        {
            return URL(fileURLWithPath: xdgCache)
                .appendingPathComponent("codexbar", isDirectory: true)
        }
        return self.home
            .appendingPathComponent(".cache", isDirectory: true)
            .appendingPathComponent("codexbar", isDirectory: true)
        #else
        return self.home
            .appendingPathComponent("Library", isDirectory: true)
            .appendingPathComponent("Caches", isDirectory: true)
            .appendingPathComponent("CodexBar", isDirectory: true)
        #endif
    }

    /// Configuration file path for main settings.
    public static var configFile: URL {
        self.configDir.appendingPathComponent("config.json")
    }

    // MARK: - Browser Profile Paths

    /// Firefox profiles directory.
    /// - Linux: `~/.mozilla/firefox/`
    /// - macOS: `~/Library/Application Support/Firefox/Profiles/`
    public static var firefoxProfiles: URL {
        #if os(Linux)
        return self.home
            .appendingPathComponent(".mozilla", isDirectory: true)
            .appendingPathComponent("firefox", isDirectory: true)
        #else
        return self.home
            .appendingPathComponent("Library", isDirectory: true)
            .appendingPathComponent("Application Support", isDirectory: true)
            .appendingPathComponent("Firefox", isDirectory: true)
            .appendingPathComponent("Profiles", isDirectory: true)
        #endif
    }

    /// Chrome user data directory.
    /// - Linux: `~/.config/google-chrome/` or `~/.config/chromium/`
    /// - macOS: `~/Library/Application Support/Google/Chrome/`
    public static var chromeUserData: [URL] {
        #if os(Linux)
        return [
            self.home.appendingPathComponent(".config/google-chrome", isDirectory: true),
            self.home.appendingPathComponent(".config/chromium", isDirectory: true),
            self.home.appendingPathComponent(".config/BraveSoftware/Brave-Browser", isDirectory: true),
        ]
        #else
        return [
            self.home
                .appendingPathComponent("Library", isDirectory: true)
                .appendingPathComponent("Application Support", isDirectory: true)
                .appendingPathComponent("Google", isDirectory: true)
                .appendingPathComponent("Chrome", isDirectory: true),
        ]
        #endif
    }

    // MARK: - Directory Creation

    /// Ensures a directory exists, creating it if necessary.
    @discardableResult
    public static func ensureDirectoryExists(_ url: URL) throws -> URL {
        if !FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.createDirectory(
                at: url,
                withIntermediateDirectories: true,
                attributes: nil)
        }
        return url
    }

    /// Ensures the config directory exists.
    @discardableResult
    public static func ensureConfigDirExists() throws -> URL {
        try self.ensureDirectoryExists(self.configDir)
    }

    /// Ensures the data directory exists.
    @discardableResult
    public static func ensureDataDirExists() throws -> URL {
        try self.ensureDirectoryExists(self.dataDir)
    }

    /// Ensures the cache directory exists.
    @discardableResult
    public static func ensureCacheDirExists() throws -> URL {
        try self.ensureDirectoryExists(self.cacheDir)
    }
}
