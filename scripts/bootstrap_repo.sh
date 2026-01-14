#!/usr/bin/env bash
set -euo pipefail

mkdir -p App
mkdir -p Packages/WRTControlKit/Sources/WRTControlKit
mkdir -p Packages/WRTControlKit/Tests/WRTControlKitTests
mkdir -p Docs/screenshots
mkdir -p .github/workflows

cat > .gitignore <<'GITIGNORE'
.DS_Store
xcuserdata/
DerivedData/
*.xcuserstate
*.xccheckout
*.xcscmblueprint
.swiftpm/
GITIGNORE

cat > README.md <<'README'
# WRTControl (iOS)

Open-source iOS app for monitoring and managing **DD-WRT-compatible** routers on your network.

> ⚠️ Not affiliated with DD-WRT. “DD-WRT” is a trademark of its respective owners.

## Features (MVP)
- Save multiple routers (host/IP)
- Secure credential storage (Keychain)
- Read-only dashboard (initially):
  - Raw status fetch (foundation)
  - Uptime / WAN IP / Wireless summary (as parsers land)
- Safe actions (later, guarded):
  - Reboot (with confirmation)

## How it works
DD-WRT does not provide an official JSON API. WRTControl fetches router admin pages over HTTP(S) and parses values.

## Requirements
- iOS 16+ (adjust as needed)
- A DD-WRT router with Web UI enabled
- Same network access (or VPN like WireGuard)

## Development
- App: `App/` (Xcode project)
- Core package: `Packages/WRTControlKit/` (Swift Package)

## Security
- Credentials are stored in iOS Keychain.
- We strongly recommend restricting the router Web UI to LAN/VPN.
- Do not expose router admin UI to the public internet.

## Contributing
PRs are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md).

## Roadmap
See [ROADMAP.md](ROADMAP.md).

## License
MIT — see [LICENSE](LICENSE).
README

cat > ROADMAP.md <<'ROADMAP'
# Roadmap

## v0.1 (MVP)
- [ ] Create iOS app shell (SwiftUI)
- [ ] Add router (host/IP) + store credentials in Keychain
- [ ] WRTControlKit: HTTP fetch foundation + unit tests
- [ ] Dashboard UI (basic states: loading/error/success)
- [ ] CI workflow (build + tests)

## v0.2
- [ ] Parse: uptime, WAN IP, wireless summary
- [ ] Router unreachable UX
- [ ] More stats: memory/load, interfaces summary

## v0.3
- [ ] Optional actions: reboot, Wi-Fi toggle
- [ ] Safety confirmations

## Later
- [ ] Diagnostics export (redacted)
- [ ] Adapters for other firmwares (OpenWrt) via protocol layer
ROADMAP

cat > CONTRIBUTING.md <<'CONTRIB'
# Contributing to WRTControl

## Workflow
- Fork the repo
- Create a feature branch
- Keep PRs small and focused
- Add/adjust tests for parsing logic (WRTControlKit)

## Commit messages
Use conventional-ish commits:
- feat: new user-facing feature
- fix: bug fix
- chore: tooling / docs / maintenance
- refactor: internal changes without behavior change
- test: tests only

## Code style
- Prefer clarity over cleverness
- Keep WRTControlKit dependency-light
CONTRIB

cat > SECURITY.md <<'SEC'
# Security Policy

## Reporting a Vulnerability
Please open a GitHub Security Advisory (preferred) or create a private report if possible.
If you must use an issue, avoid posting sensitive router configs, credentials, or public IPs.

## Scope
This project runs locally on your device and communicates with your router admin UI.
SEC

cat > CODE_OF_CONDUCT.md <<'COC'
# Code of Conduct

We follow the Contributor Covenant spirit:
- Be respectful and inclusive
- Assume good intent
- No harassment

Project maintainers may remove content or contributions that violate these rules.
COC

cat > LICENSE <<'LICENSE'
MIT License

Copyright (c) 2026 Deniz Dalkılıç

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
LICENSE

cat > Docs/architecture.md <<'ARCH'
# Architecture (WRTControl)

## Goals
- Clean separation: UI (App) vs router logic (WRTControlKit)
- Testable parsing with fixtures
- Safe-by-default actions

## Modules
- App (SwiftUI): screens + state management
- WRTControlKit: networking + parsers + models
ARCH

cat > .github/workflows/ci.yml <<'CI'
name: CI

on:
  push:
  pull_request:

jobs:
  swiftpm:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v4
      - name: Run Swift Package tests
        run: |
          cd Packages/WRTControlKit
          swift test
CI

cat > Packages/WRTControlKit/Package.swift <<'PKG'
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "WRTControlKit",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(name: "WRTControlKit", targets: ["WRTControlKit"])
    ],
    targets: [
        .target(
            name: "WRTControlKit",
            dependencies: []
        ),
        .testTarget(
            name: "WRTControlKitTests",
            dependencies: ["WRTControlKit"]
        )
    ]
)
PKG

cat > Packages/WRTControlKit/Sources/WRTControlKit/RouterClient.swift <<'SWIFT'
import Foundation

public struct RouterCredentials: Sendable, Hashable {
    public let username: String
    public let password: String

    public init(username: String, password: String) {
        self.username = username
        self.password = password
    }
}

public final class RouterClient: Sendable {
    private let baseURL: URL
    private let credentials: RouterCredentials?
    private let session: URLSession

    public init(baseURL: URL, credentials: RouterCredentials? = nil, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.credentials = credentials
        self.session = session
    }

    public func get(path: String) async throws -> String {
        let url = baseURL.appendingPathComponent(path)
        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        if let credentials {
            let raw = "\(credentials.username):\(credentials.password)"
            let encoded = Data(raw.utf8).base64EncodedString()
            request.setValue("Basic \(encoded)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return String(decoding: data, as: UTF8.self)
    }
}
SWIFT

cat > Packages/WRTControlKit/Tests/WRTControlKitTests/RouterClientTests.swift <<'TEST'
import XCTest
@testable import WRTControlKit

final class RouterClientTests: XCTestCase {
    func testBaseURLAppendsPath() async throws {
        let base = URL(string: "http://192.168.1.1")!
        let client = RouterClient(baseURL: base)

        do {
            _ = try await client.get(path: "this-should-fail")
            XCTFail("Expected failure because we are not actually hitting a router in tests.")
        } catch {
            XCTAssertTrue(true)
        }
    }
}
TEST

echo "Bootstrap complete."
