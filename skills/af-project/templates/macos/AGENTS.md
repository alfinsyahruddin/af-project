# Agent & Contributor Guide

Use `af-project` skill.

Welcome to **<Project Name>**. This document establishes the core architectural principles, golden rules, and verification procedures for AI agents and human contributors working on this codebase.

---

## 1. Documentation Index

| Guide | Content |
| :--- | :--- |
| `docs/architecture.md` | macOS desktop architecture, project layout, SwiftData boundaries, and Services networking |
| `docs/ui-ux.md` | Liquid Glass design system, corner radii, formatting, typography, semantic colors |
| `docs/workflow.md` | Verification gates, natural language commits, release build, pre-handoff checklist |

---

## 2. Inviolable Golden Rules

1. **100% Apple-Native Desktop Stack**: Exclusively use SwiftUI, SwiftData, Charts, and native Apple frameworks, with a minimum deployment target of macOS 26 (Liquid Glass APIs are used directly, without `#available` fallbacks). Zero third-party packages, webviews, or bridge runtimes.
2. **Actor Isolation & 120Hz Fluidity**: All UI-facing state, models, and view updates must be isolated to `@MainActor`. Heavy operations run in detached background tasks or dedicated actors.
3. **Sendable & Concurrency Correctness**: Strict Swift 6 mode (`swiftLanguageModes: [.v6]`). Models transferred across tasks must conform to `Sendable`. Never use `@unchecked Sendable` merely to silence compiler warnings. Xcode projects default to `MainActor` isolation, so mark non-UI types (DTOs, enums, helpers, protocols, services, mocks) `nonisolated`.
4. **Checked Precision & Financial Formatting**: Prices and fees use `Double` precision for fractional prices and weighted averages. Quantities use integer arithmetic. Always apply `.monospacedDigit()` and use `FormatHelpers.swift`.
5. **Profiles Are Opt-In & View Naming**: Do not add `profileId` to SwiftData models by default. If the app has multiple profiles, filter profile-owned queries and mutations by the active `profileId: UUID` and cascade-delete those records with the profile. Suffix screens `Page`, `.sheet` modals `Sheet`, and bottom-anchored panels `Tray` (used instead of popovers); components take no `View` suffix.
6. **Safe SwiftData Predicates**: Keep `#Predicate` simple and field-oriented. Never use `isEmpty == false` (use `!$0.items.isEmpty`) or unsupported methods inside predicate closures.
7. **Strict Struct, Enum, & Classes Placement**: Place ALL data models, DTOs, and request/response structs in `Entities/` (one type per file). Place ALL domain states, status enums, options, HTTP methods, and error enums (e.g. `AppNetworkError`, `HttpMethod`) in `Enums/` (one type per file). Place core HTTP client infrastructure in `Classes/HttpClient/`. `Services/` contains only domain business service classes. When a folder grows large, group its files into feature subfolders (e.g. `Entities/Products/`, `Entities/Profile/`, `Services/Trading/`); shared types stay at the folder root.
8. **Modern Swift Testing Only**: Use Apple's Swift Testing framework (`import Testing`, `@Suite`, `@Test`). Do not write new tests with `XCTest`.
9. **Services & Networking Invariant**: Reusable HTTP transport (`HttpClientProtocol`, `URLSessionHttpClient`) strictly resides in `Classes/HttpClient/`. Domain API workflows reside in `Services/` (e.g. `OrderBookService`) and inject `HttpClientProtocol`. Never make direct network calls inside SwiftUI views.
10. **Natural Language Commits**: When a commit is authorized, use concise natural language. Do NOT use Conventional Commit prefixes (`feat:`, `fix:`). Multiline list format with dashed bullets is intended for multi-part changes.
11. **Preserve Comments & Local-First Privacy**: Never delete comments or documentation. All records, documents, and settings must remain strictly on the local machine unless authorized.

---

## 3. Verification Checklist

Choose checks based on the files and behavior changed. Run focused checks for the affected area; run the full suite when the change spans areas or focused checks do not give enough coverage.

1. **Desktop App Build Verification** (when modifying SwiftUI views, SwiftData models, or Xcode settings):
   ```sh
   xcodebuild -project <AppName>.xcodeproj -scheme <AppName> -configuration Debug -destination 'platform=macOS' build
   ```
2. **Swift Testing Verification** (when modifying domain logic, helpers, or services):
   ```sh
   ./test.sh
   ```
3. **Local Scripts**: `./run.sh` launches the app, `./test.sh` runs the tests, and `./release.sh` moves the Release `.app` to `/Users/Shared/data/af-project/`.
4. **Git Review**:
   Check `git status --short` and inspect `git diff`. Ensure intended changes are reviewable and unrelated user modifications are preserved.

Report the commands run and their results, and distinguish failures caused by the change from unrelated or baseline failures. An uncommitted working tree is a valid handoff when the changes are reviewable and unrelated user changes are preserved. Commit message style does not authorize creating a commit; commit only when the user has authorized it.
