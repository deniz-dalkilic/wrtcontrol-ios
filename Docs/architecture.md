# Architecture (WRTControl)

## Goals
- Clean separation: UI (App) vs router logic (WRTControlKit)
- Testable parsing with fixtures
- Safe-by-default actions

## Modules
- App (SwiftUI): screens + state management
- WRTControlKit: networking + parsers + models
