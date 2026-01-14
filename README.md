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
