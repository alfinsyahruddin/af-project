# macOS Foundations (Apple-Native)

This guide defines the foundational setup, toolchain requirements, Swift 6 concurrency invariants, and architecture for building 100% Apple-native macOS desktop applications using SwiftUI, SwiftData, Apple Charts, and native frameworks.

---

## 1. Core Architectural Principles

macOS applications built under the `af-project` standard adhere strictly to Apple's Human Interface Guidelines (HIG) and native runtime contracts:

```mermaid
flowchart TD
    UI["SwiftUI Layer (NavigationSplitView / Liquid Glass)"] --> Helpers["Helpers (FormatHelpers & Domain Calculators)"]
    UI --> Services["Services (HttpClientProtocol & Domain Services)"]
    UI --> Storage["SwiftData Storage (ModelContext / @Model)"]
    UI --> Charts["Apple Charts (Data Visualization)"]
    Services --> URLSession["URLSessionHttpClient (Async/Await Network Engine)"]
    Storage --> LocalDB[("Local SwiftData Database")]
```

### Inviolable Invariants

1. **100% Apple-Native Desktop Stack**:
   - Exclusively utilize SwiftUI, SwiftData, Apple Charts, and native Apple frameworks (e.g. PDFKit, AppKit bridges only when required).
   - Zero third-party UI component libraries, zero embedded webviews, and zero foreign cross-platform bridge runtimes.
2. **Actor Isolation & 120Hz Fluidity**:
   - All UI-facing state, models, and view updates must be isolated to `@MainActor` to maintain smooth 120Hz ProMotion rendering.
   - Heavy batch math, file parsing, and CPU-intensive operations run in detached background tasks (`Task.detached(priority: ...)`) or dedicated background actors.
3. **Swift 6 & Strict Concurrency Correctness**:
   - Strict Swift 6 mode (`swiftLanguageModes: [.v6]`).
   - All models transferred across task or actor boundaries must conform to `Sendable`.
   - New Xcode projects default to `MainActor` isolation (`SWIFT_DEFAULT_ACTOR_ISOLATION`). Mark every non-UI type (DTOs, enums, helpers, protocols, services, HTTP client, mocks) `nonisolated`, or `Codable` conformances and service calls fail to compile. Views and SwiftData `@Model` classes keep the default.
   - Never use `@unchecked Sendable` merely to silence compiler warnings.
4. **Local-First & Data Privacy**:
   - All user data, configuration, and records remain strictly on the local machine unless explicit user-consented cloud sync is configured.
   - Zero unauthorized telemetry, tracking, or unexpected external network egress.
5. **Multi-Profile Data Isolation (Opt-In)**:
   - Do not add `profileId` by default. Ask the user whether the app needs multiple profiles.
   - Only if it does, partition profile-owned entities and their queries by an active `profileId: UUID`, and cascade-delete those records when a profile is deleted.
6. **Modern Apple Swift Testing Framework**:
   - Use Apple's modern Swift Testing framework exclusively (`import Testing`, `@Suite`, `@Test`).
   - Do not write new test suites using legacy `XCTest`.
7. **One Type Per File**:
   - Place each `struct`, `class`, or `enum` in its own dedicated Swift file within the appropriate feature or component directory.
8. **Strict Struct, Enum, & Classes Placement**:
   - ALL data structs, DTOs, and request/response models strictly reside in `Entities/` (one type per file). Large projects may group them into feature subfolders (`Entities/Products/`, `Entities/Profile/`); the same applies to `Enums/`, `Services/` and `Pages/` (see [Feature Subfolders](../project-structure.md#feature-subfolders-for-large-projects)).
   - ALL enums (domain states, options, filter types, HTTP methods, and error enums) strictly reside in `Enums/` (one type per file).
   - Core HTTP transport library (`HttpClientProtocol`, `URLSessionHttpClient`) strictly resides in `Classes/HttpClient/`.
   - Domain-specific API services (e.g. `OrderBookService`) and background workers reside in `Services/`. Never embed inline structs or enums in service files.

---

## 2. Toolchain & Platform Requirements

| Concern | Standard Requirement | Rationale |
| :--- | :--- | :--- |
| **Operating System** | macOS 26+ (Tahoe) minimum deployment target | Liquid Glass APIs without availability fallbacks, modern SwiftData and interactive Charts |
| **Language Mode** | Swift 6 (`.v6`) | Compile-time data-race safety and memory concurrency guarantees |
| **UI Framework** | SwiftUI (Native Desktop Controls) | Declarative 120Hz ProMotion rendering and native macOS window management |
| **Data Persistence** | SwiftData (`@Model`) | Native schema management, lightweight SQLite engine, and `#Predicate` |
| **Visualizations** | Apple Charts (`import Charts`) | Hardware-accelerated, theme-aware native vector charts |
| **Networking** | `URLSession` + `HttpClientProtocol` | Async/await network stack with structured concurrency and protocol abstraction |
| **Testing** | Swift Testing (`import Testing`) | Modern expressive macro-based tests (`@Suite`, `@Test`, `#expect`) |

---

## 3. Standard macOS Repository Structure

```text
<macos-project>/
├── <AppName>.xcodeproj             # Primary Xcode project configured for macOS
├── run.sh                          # Build Debug and launch
├── test.sh                         # Run the test suite
├── release.sh                      # Build Release .app into /Users/Shared/data/af-project
├── AGENTS.md                       # Contributor guide and inviolable rules
├── README.md                       # Product overview, prerequisites, and build steps
│
├── <AppName>/                      # Main application target
│   ├── <AppName>App.swift          # App entrypoint & SwiftData ModelContainer setup
│   ├── ContentPage.swift           # Root navigation (NavigationSplitView & sidebar)
│   ├── Assets.xcassets/            # AppIcon, AccentColor, and semantic asset catalogs
│   │
│   ├── Entities/                   # SwiftData @Model schema definitions & ALL data/DTO structs
│   │   ├── Profile.swift           # User profile (only if the app has multiple profiles)
│   │   ├── BaseResponse.swift      # API envelope (mirrors the backend BaseResponse)
│   │   ├── FormData.swift          # Multipart request body
│   │   └── <Entity>.swift          # Domain models & DTO structs (one type per file)
│   │
│   ├── Enums/                      # ALL domain, error, & UI enumerations (one type per file)
│   │   ├── SidebarItem.swift       # Navigation destinations
│   │   ├── HttpMethod.swift        # HTTP method enum
│   │   ├── AppNetworkError.swift   # Network error enum
│   │   └── <DomainEnum>.swift      # Domain state, actions, and filter types
│   │
│   ├── Helpers/                    # Pure domain calculation & formatting utilities
│   │   ├── FormatHelpers.swift     # Currency & number formatting with .monospacedDigit()
│   │   └── <Calculator>.swift      # Testable business logic & metric algorithms
│   │
│   ├── Classes/                    # Reusable foundational infrastructure & client engines
│   │   ├── HttpClient/             # Core HTTP client transport library
│   │   │   ├── HttpClientProtocol.swift # Core async/await HTTP abstraction with default request extension
│   │   │   └── URLSessionHttpClient.swift # Production URLSession implementation
│   │   └── Config/                 # Infrastructure configuration protocols
│   │       └── ConfigProtocol.swift # Base URL configuration protocol
│   │
│   ├── Services/                   # Domain business services & API clients
│   │   ├── OrderBookServiceProtocol.swift # Service contract protocol
│   │   ├── OrderBookService.swift  # Domain service implementation consuming HttpClientProtocol
│   │   └── <DomainService>.swift   # Domain services (e.g. ExampleService)
│   │
│   ├── Components/                 # Reusable desktop UI controls & widgets
│   │   ├── StatusBadge.swift       # Inline status indicators & pills
│   │   └── <CustomTable>.swift     # Multi-column sortable desktop data tables
│   │
│   └── Pages/                      # Feature pages & modular screens
│       └── <Feature>/
│           ├── <Feature>Page.swift # Main feature screen
│           ├── <Name>Sheet.swift   # Modal sheets (.sheet)
│           ├── <Name>Tray.swift    # Compact bottom-anchored panels
│           ├── Components/         # Feature-specific subcomponents
│           └── Helpers/            # Feature-specific aggregations & data models
│
└── <AppName>Tests/                 # Swift Testing suite
    ├── <Domain>Tests.swift         # Unit tests using @Suite and @Test
    └── HttpClientTests.swift       # Mock network client tests
```

---

## 4. Verification Gates & Local Automation

Choose verification commands matching modified files:

### 1. Xcode Build Gate (macOS)
Execute whenever modifying SwiftUI views, SwiftData schemas, or Xcode build settings:

```sh
xcodebuild \
  -project <AppName>.xcodeproj \
  -scheme <AppName> \
  -configuration Debug \
  -destination 'platform=macOS' \
  build
```

### 2. Swift Testing Gate
Execute whenever modifying domain calculation helpers, network services, or data models:

```sh
# Xcode project test scheme (same as ./test.sh); `swift test` is only for SPM packages
xcodebuild \
  -project <AppName>.xcodeproj \
  -scheme <AppName> \
  -destination 'platform=macOS' \
  test
```

### 3. Local Scripts (`run.sh`, `test.sh`, `release.sh`)
Copy from [`templates/macos/`](../../templates/macos/) into the project root and replace `<AppName>`. The project name, scheme, and app name must match.

| Script | Does |
| :--- | :--- |
| `./run.sh` | Builds Debug and launches the app with logs in the terminal |
| `./test.sh` | Runs the Swift Testing suite through `xcodebuild test` |
| `./release.sh` | Builds the Release `.app` and moves it to `/Users/Shared/data/af-project/`, replacing the previous build of the same app |
