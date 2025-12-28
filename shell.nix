{ pkgs ? import <nixpkgs> {} }:

pkgs.mkShell {
  name = "codexbar-dev";

  buildInputs = with pkgs; [
    # Swift toolchain
    swift
    swiftpm

    # Required for SQLite (cookie importers)
    sqlite

    # Required for FoundationNetworking on Linux
    openssl
    curl

    # Build tools
    pkg-config

    # Useful for development
    jq  # JSON processing for testing waybar output
  ];

  shellHook = ''
    echo "CodexBar Linux Development Environment"
    echo "======================================="
    echo ""
    echo "Build commands:"
    echo "  swift build                    # Debug build"
    echo "  swift build -c release         # Release build"
    echo "  swift test                     # Run tests"
    echo ""
    echo "Test waybar output:"
    echo "  .build/release/CodexBarCLI usage --waybar --provider claude"
    echo ""
  '';

  # Environment variables
  LANG = "en_US.UTF-8";
}
