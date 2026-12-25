# Apple-Native Foundations (iOS & macOS)

Shared setup, toolchain, concurrency and structure rules for SwiftUI apps. Read this first, then the platform guide for what differs: [iOS](../ios/foundations.md) or [macOS](../macos/foundations.md).

---

## 1. Which Folder and Guides

| The project has... | App folder | Read |
| :--- | :--- | :--- |
| An iOS **and** a macOS app | `app/` (one Xcode target; never `ios/` plus `macos/`) | `apple/`, `ios/`, `macos/` |
| Only an iOS app (iPhone, iPad) | `ios/` | `apple/`, `ios/` |
| Only a macOS app | `macos/` | `apple/`, `macos/` |

The folder applies to a repository that also holds `backend/`, `frontend/` or other parts. A repository that is only the Apple app keeps the Xcode project at its root.

A shared app is **native multiplatform**: one target with real iOS and macOS destinations. Never use Mac Catalyst or "Designed for iPad" on Mac.

---

## 2. Inviolable Invariants

1. **100% Apple-native**: SwiftUI, SwiftData, Apple Charts and Apple frameworks. Use UIKit or AppKit only where SwiftUI cannot do the job. No third-party packages, webviews or cross-platform bridges.
2. **MV architecture**: views hold state and call services. No view models, use cases, repositories, DI containers or local Swift packages ([Code Patterns](code-patterns.md#2-mv-without-dependency-injection)).
3. **MainActor by default**, `@concurrent` for work that must leave it (section 3).
4. **Strict placement, one type per file**: see [Code Patterns](code-patterns.md).
5. **Local-first and private**: data stays on the device unless the user consents to sync. No telemetry or unexpected network egress.
6. **Profiles are opt-in**: ask whether the app needs multiple profiles. Only if it does, partition profile-owned entities and queries by `profileId: UUID` and cascade-delete them with the profile.
7. **Swift Testing only**: `import Testing`, `@Suite`, `@Test`. No new `XCTest` suites.

---

## 3. Concurrency

Both the app target and the test target use these build settings:

| Setting | Value |
| :--- | :--- |
| `SWIFT_VERSION` | `6.0` |
| `SWIFT_DEFAULT_ACTOR_ISOLATION` | `MainActor` |
| `SWIFT_APPROACHABLE_CONCURRENCY` | `YES` |

- Everything is on the main actor unless it says otherwise, so do not write `@MainActor`.
- `await` on `URLSession` and other system APIs already suspends without blocking the UI. An `async` function does **not** move your own code to another thread.
- Move CPU-heavy work (file parsing, batch math) into a `@concurrent` function. The types and conformances it touches must be `nonisolated`. Do this when the work is heavy, not by default.
- The HTTP client already decodes responses this way, so **every type in a server response is `nonisolated`** (nested types and enums too) and `Sendable`. Forgetting it is a compile error at the service call.

```swift
nonisolated struct Candle: Codable {
    let close: Double
}

nonisolated enum CandleHelpers {
    /// Runs off the main actor: the file holds years of candles.
    @concurrent
    static func decode(_ data: Data) async throws -> [Candle] {
        try JSONDecoder().decode([Candle].self, from: data)
    }
}
```

- Add `nonisolated` also where the system calls you from a background thread (for example a `URLProtocol` subclass).
- Swift treats `Error` types as `nonisolated`, so a type they decode must be `nonisolated` too (`ErrorBody`).
- Never use `@unchecked Sendable` or `nonisolated(unsafe)` merely to silence the compiler.

---

## 4. Toolchain & Project Settings

| Concern | Requirement |
| :--- | :--- |
| Minimum OS | **iOS 27** and **macOS 27**, so Liquid Glass and current APIs need no `#available` fallbacks |
| Language | Swift 6 |
| UI | SwiftUI |
| Persistence | SwiftData for records; `LocalStorage` (`UserDefaults`) for small saved state |
| Charts | Apple Charts |
| Networking | `URLSession` behind `HttpClientProtocol` |
| Testing | Swift Testing |

Build settings by project type (bundle identifiers, signing and capabilities are per project):

| Setting | Shared `app/` | iOS only | macOS only |
| :--- | :--- | :--- | :--- |
| `SUPPORTED_PLATFORMS` | `iphoneos iphonesimulator macosx` | `iphoneos iphonesimulator` | `macosx` |
| `SDKROOT` | `auto` | `iphoneos` | `macosx` |
| `TARGETED_DEVICE_FAMILY` | `1,2` | `1,2` (ask if iPhone only) | n/a |
| `IPHONEOS_DEPLOYMENT_TARGET` | `27.0` | `27.0` | n/a |
| `MACOSX_DEPLOYMENT_TARGET` | `27.0` | n/a | `27.0` |
| `SUPPORTS_MACCATALYST` | `NO` | `NO` | n/a |
| `SUPPORTS_MAC_DESIGNED_FOR_IPHONE_IPAD` | `NO` | `NO` | n/a |

A Mac app that calls a server also needs the App Sandbox "Outgoing Connections" capability (`ENABLE_OUTGOING_NETWORK_CONNECTIONS = YES`), with Hardened Runtime on.

---

## 5. Project Structure

```text
<app|ios|macos>/
├── <AppName>.xcodeproj             # Open this; there is no workspace
├── <AppName>/
│   ├── <AppName>App.swift          # App entry (and SwiftData ModelContainer)
│   ├── ContentPage.swift           # Root: signed out, or the home page
│   ├── Pages/<Feature>/            # Pages, sheets and trays, with their own Components/
│   ├── Components/                 # Reusable views, view modifiers and menu commands
│   ├── Services/                   # API calls, one protocol and one class each
│   ├── Entities/                   # SwiftData models and all data and DTO types
│   ├── Enums/                      # All enums, including navigation routes
│   ├── Extensions/                 # Extension+<Type>[+<Name>].swift
│   ├── Helpers/                    # Pure calculations, formatting and validation
│   ├── Classes/                    # HttpClient, Config, GlobalState, LocalStorage, Toast, Logger, AppCommandCenter
│   └── Resources/                  # Asset catalog, fonts, Plist/Info.plist
├── <AppName>Tests/                 # One <Subject>Tests.swift suite each
│   ├── Features/  Services/  Entities/  Helpers/  Classes/
│   └── Mocks/                      # Test doubles
├── run.sh  test.sh  release.sh     # release.sh: not for iOS-only apps
```

In a monorepo, the root `run.sh`, `test.sh` and `release.sh` may call these (for example `./run.sh app`).

---

## 6. Starter Files

Copy [`templates/apple/`](../../templates/apple/) and replace `<AppName>`:

| Copy | Into |
| :--- | :--- |
| `MainApp.swift` (rename to `<AppName>App.swift`, and the struct with it), `ContentPage.swift` | `<AppName>/` |
| `Classes/`, `Components/`, `Entities/`, `Enums/`, `Extensions/`, `Helpers/`, `Pages/`, `Services/`, `Resources/` | `<AppName>/` |
| `Tests/*` | `<AppName>Tests/` |
| `AGENTS.md` | Project root |
| `run.sh`, `test.sh`, `release.sh` (shared or macOS app), or `ios/run.sh`, `ios/test.sh` (iOS only) | App folder |

`Entities/BaseModel.swift`, `Entities/OrderBook*.swift`, `Enums/TradeStatus.swift`, `Services/ExampleService*.swift` and `Services/OrderBookService*.swift` are examples: replace them with the project's own types (and update the tests that use them).

---

## 7. API Address

`BASE_URL` in `Resources/Plist/Info.plist`, `http://localhost:8000` by default. That reaches your Mac from the Mac app and the iOS simulator; a physical iPhone needs the server's address. The template allows local plain HTTP only (`NSAllowsLocalNetworking`). Use HTTPS elsewhere and do not set `NSAllowsArbitraryLoads`.

---

## 8. Verification

| Project | Run |
| :--- | :--- |
| macOS only | `./test.sh` |
| iOS only | `./test.sh` (simulator; `SIMULATOR='<name>'` picks another) |
| Shared | `./test.sh`, then `DESTINATION='platform=iOS Simulator,name=iPhone 17' ./test.sh` |

A shared app is verified only when **both** platforms build: code inside `#if os(...)` is not compiled for the other one. The test host does not start the app, so tests never read saved data or call a server.
