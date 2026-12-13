# PlistEditor (iOS 14+)

A modern SwiftUI Property List (`.plist`) viewer and editor for iOS 14.0+, supporting both **XML** and **Binary (`bplist00`)** formats.

## Features
- **Open & Edit `.plist` Files**: Import via the Files app (`fileImporter`) or open in-place.
- **XML & Binary Format Support**: Auto-detects format on load and lets you switch or export as XML or Binary.
- **Full Type Coverage**: Edit `Dictionary`, `Array`, `String`, `Integer`, `Real`, `Boolean`, `Date`, and `Data` (Base64) nodes.
- **Live Search & XML Preview**: Filter keys/values in any container and inspect live XML output.
- **GitHub Actions CI**: Automated unit tests on iOS Simulator and unsigned `.ipa` release builds via `.github/workflows/build.yml`.
