# Contributing to NotebookFlowKit

Thank you for your interest in contributing to **NotebookFlowKit**!

## Guiding Principles

1. **Zero external dependencies**: Keep both the Swift package and Python helper dependency-free.
2. **Xcode-first ergonomics**: Changes should build cleanly with zero warnings in modern Xcode (including Swift 6 strict concurrency and DocC documentation builds).
3. **Readable, testable code**: Navigation and validation logic should remain unit-testable outside SwiftUI views.
4. **Documentation parity**: New public APIs should include `///` DocC docstrings and corresponding updates under `Docs/` and `Sources/NotebookFlowKit/NotebookFlowKit.docc/`.

## Local Development Workflow

1. Clone your fork and create a feature branch:
   ```bash
   git checkout -b feat/your-feature
   ```
2. Open **`Demo/NotebookFlowDemo.xcodeproj`** in Xcode to test interactive UI changes on iOS Simulator and macOS, or open **`Package.swift`** for library/test work.
3. Run the Swift and Python test suites:
   ```bash
   swift test
   python3 -m unittest discover -s Python -v
   ```
4. Build DocC documentation in Xcode (**Product > Build Documentation** / `⌃⇧⌘D`) to verify symbol links and formatting.
5. Open a Pull Request against `main` with a clear summary of your changes.
