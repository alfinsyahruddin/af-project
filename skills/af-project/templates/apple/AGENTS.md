# Agent & Contributor Guide

Use `af-project` skill.

Welcome to **<Project Name>**, a SwiftUI app for **<iPhone, iPad and Mac | iPhone and iPad | Mac>**. This document establishes the core architectural principles, golden rules, and verification procedures for AI agents and human contributors working on this codebase.

---

## 1. Documentation Index

| Guide | Content |
| :--- | :--- |
| `docs/architecture.md` | App folder layout, MV conventions, platform differences, services networking |
| `docs/ui-ux.md` | Liquid Glass design system, corner radii, formatting, typography, semantic colors |
| `docs/workflow.md` | Verification gates, natural language commits, release build, pre-handoff checklist |

---

## 2. Inviolable Golden Rules

1. **100% Apple-Native Stack**: Exclusively use SwiftUI, SwiftData, Charts, and native Apple frameworks, with minimum deployment targets of iOS 27 and macOS 27 (Liquid Glass APIs are used directly, without `#available` fallbacks). Zero third-party packages, webviews, or bridge runtimes. Never use Mac Catalyst.
2. **MV Architecture**: Views hold state and call services. No view models, use cases, repositories, dependency-injection containers, or local Swift packages. Dependencies are protocol-typed properties or parameters with default values.
3. **MainActor by Default**: The app and test targets set Default Actor Isolation to `MainActor`. Do not add `@MainActor` annotations. Move heavy work off the main actor with `@concurrent` functions, as response decoding does. Mark `nonisolated` what runs elsewhere: every type in a server response, the logger, and callbacks the system may call on any thread. Never use `@unchecked Sendable` merely to silence compiler warnings.
4. **Platform Code**: Split with `#if os(macOS)` / `#if os(iOS)`. Modifiers that exist on one platform only are wrapped in `Extensions/`, so pages call one name everywhere.
5. **Strict Placement, One Type Per File**: Data and DTO types in `Entities/`, enums in `Enums/`, extensions of other types in `Extensions/Extension+<Type>[+<Name>].swift`, infrastructure in `Classes/`, domain API services (protocol and class) in `Services/`, pure logic in `Helpers/`. When a folder grows large, group its files into feature subfolders; shared types stay at the folder root.
6. **Views & Naming**: Screens end in `Page`, `.sheet` modals in `Sheet`, bottom-anchored panels in `Tray` (used instead of popovers); components take no `View` suffix.
7. **Services & Networking**: HTTP transport stays in `Classes/HttpClient/`. Views never call `URLSession`. The access token is only sent to the app's own API; never log headers, queries, or bodies.
8. **Checked Precision & Financial Formatting**: Prices and fees use `Double`; quantities use integer arithmetic. Always apply `.monospacedDigit()` and use `FormatHelpers.swift`.
9. **SwiftData**: Do not add `profileId` by default. If the app has multiple profiles, filter profile-owned queries and mutations by the active `profileId: UUID` and cascade-delete those records with the profile. Keep `#Predicate` simple; never use `isEmpty == false` inside it.
10. **Modern Swift Testing Only**: `import Testing`, `@Suite`, `@Test`. No new `XCTest` suites. Tests make no external requests.
11. **Natural Language Commits**: When a commit is authorized, use concise natural language. Do NOT use Conventional Commit prefixes (`feat:`, `fix:`). Multiline list format with dashed bullets is intended for multi-part changes.
12. **Preserve Comments & Privacy**: Never delete comments or documentation. Records and settings stay on the device unless authorized.
13. **Ask and Stay Put**: Ask about unclear decisions. Never create or switch Git branches unless asked.

---

## 3. Verification Checklist

Choose checks based on the files and behavior changed.

1. **Tests**: `./test.sh`. A shared iOS and macOS app also runs on a simulator when iOS code changed:
   ```sh
   DESTINATION='platform=iOS Simulator,name=iPhone 17' ./test.sh
   ```
2. **Both platforms build** (shared app, when views or `#if os(...)` code changed): run step 1 for both destinations.
3. **Local Scripts**: `./run.sh` launches the app, `./test.sh` runs the tests, and `./release.sh` moves the Release Mac app to `/Users/Shared/data/af-project/` (iOS-only apps have no `release.sh`).
4. **Git Review**: Check `git status --short` and inspect `git diff`. Ensure unrelated user modifications are preserved.

Report the commands run and their results, and distinguish failures caused by the change from unrelated or baseline failures. An uncommitted working tree is a valid handoff. Commit only when the user has authorized it.
