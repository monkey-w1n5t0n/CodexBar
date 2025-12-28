# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

CodexBar is a macOS 15+ menu bar app that displays real-time AI API usage limits and credits for multiple providers (Codex, Claude Code, Cursor, Gemini, Antigravity, Factory/Droid, z.ai). Written in Swift 6.2 with strict concurrency enabled.

## Build & Development Commands

```bash
# Full dev loop (build, test, package, relaunch)
./Scripts/compile_and_run.sh

# Quick build
swift build                    # Debug
swift build -c release         # Release

# Testing
swift test                     # All tests
swift test --filter <TestName> # Specific suite
LIVE_TEST=1 swift test --filter LiveAccountTests  # Live provider tests

# Package app bundle
./Scripts/package_app.sh

# Code quality (run before handoff)
pnpm check                     # Format lint + SwiftLint
swiftformat Sources Tests      # Auto-format
swiftlint --strict             # Lint

# Restart app after changes
pkill -x CodexBar || pkill -f CodexBar.app || true; open -n CodexBar.app
```

## Architecture

### Modules
- **CodexBarCore** (`Sources/CodexBarCore/`): Shared library - provider probes, parsers, PTY runner, browser cookie import, HTTP utilities. Platform-agnostic where possible.
- **CodexBar** (`Sources/CodexBar/`): macOS app - UI (SwiftUI), status item controller, icon rendering, settings, Sparkle updates.
- **CodexBarCLI** (`Sources/CodexBarCLI/`): Linux CLI binary using Commander.
- **CodexBarWidget** (`Sources/CodexBarWidget/`): WidgetKit extension.

### Data Flow
`Background refresh → Provider probes → UsageStore → Menu/Icon/Widgets`

Settings feed `SettingsStore → UsageStore` for refresh cadence + feature flags.

### Provider Architecture
Each provider lives in `Sources/CodexBarCore/Providers/<ProviderID>/`:
- Probe/Fetcher returning a snapshot
- Models (usage, credits, sessions)
- Parser for CLI/web output
- Integration with host APIs (PTY, cookies, Keychain)

Provider UI bits in `Sources/CodexBar/Providers/<ProviderID>/`.

**Critical rule**: Keep provider data siloed. Never display identity/plan fields from one provider in another provider's UI.

### Host APIs (shared capabilities for providers)
- `TTYCommandRunner`: PTY-based CLI execution
- `SubprocessRunner`: Simple subprocess management
- `BrowserCookieImporter`: Safari/Chrome/Firefox cookie import
- `OpenAIDashboardFetcher`: WKWebView scraping

## Code Style

- Swift 6.2 with strict concurrency (`StrictConcurrency` feature enabled)
- 4-space indent, 120-char line limit
- **Explicit `self` is required** - do not remove (Swift 6 concurrency requirement)
- Use `@Observable` + `@State` + `@Bindable`; avoid legacy `ObservableObject`/`@StateObject`
- Prefer modern macOS 15+ APIs over deprecated counterparts
- Organize code with MARK groups

## Testing

- XCTest framework with `test_caseDescription` naming convention
- Tests in `Tests/CodexBarTests/`
- Add fixtures for parsing/formatting scenarios
- Mirror new logic with focused tests

## Adding a New Provider

1. Add case to `UsageProvider` enum in `Sources/CodexBarCore/Providers/Providers.swift`
2. Add metadata entry in `ProviderDefaults.metadata`
3. Implement probe in `Sources/CodexBarCore/Providers/<ProviderID>/` returning `UsageSnapshot`
4. Add app implementation in `Sources/CodexBar/Providers/<ProviderID>/` conforming to `ProviderImplementation`
5. Register in `Sources/CodexBar/Providers/Shared/ProviderCatalog.swift`
6. Add tests and update `docs/provider.md`

See `docs/provider.md` for detailed guidance.

## Key Documentation

- `docs/architecture.md` - System design overview
- `docs/provider.md` - Provider authoring guide
- `docs/RELEASING.md` - Release checklist and signing
- `AGENTS.md` - Development agent guidelines
