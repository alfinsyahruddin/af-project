---
name: af-project
description: Apply af-project conventions when creating or evolving Alfin's personal software projects. Trigger when asked to follow this project guideline, scaffold a new repository, implement Rust/Actix APIs, SvelteKit frontends, Rust/GPUI desktop applications, or Apple-native iOS and macOS applications (SwiftUI/SwiftData, iPhone/iPad/Mac), review architecture, conduct code reviews with HTML reports, or enforce full-stack project standards.
license: Viewing-Only
metadata:
  author: Alfin Syahruddin
  version: "1.1.1"
---

# af-project

Reusable architecture, workflow, and code guidelines for Alfin's personal projects across backend, web, cross-platform desktop, and Apple-native iOS and macOS platforms.

| Platform | Reference stack |
| :--- | :--- |
| **Backend** | Rust, Actix-web, SQLx, PostgreSQL; Redis when needed |
| **Web** | SvelteKit 3 with Svelte 5 runes, rendering mode chosen with the user |
| **Cross-platform desktop** | Rust with GPUI (via GPUI Kit) in an acyclic 4-crate workspace (`core`, `app`, `storage`, `desktop`) |
| **Apple-native iOS & macOS** | SwiftUI, SwiftData, Charts and Swift 6, one shared `app/` folder when a project has both |
| **Other** (Android, CLI tools, ML pipelines) | The universal rules, setup contract, documentation and workflow below, plus the platform's own idioms |

---

## Golden Rules

These are the invariants agents and contributors must enforce. Each is summarized here; the linked guide holds the details.

### All projects

1. **Ask, don't assume**: ask the user about any unclear requirement, architecture choice, or scope before proceeding.
2. **Stay on the current branch**: never create or switch Git branches unless the user explicitly asks.
3. **Commit only when authorized**, in natural language without Conventional Commit prefixes (`feat:`, `fix:`) ([Workflow](references/workflow.md#5-handoff--commits)).
4. **Latest stable dependencies, locked builds**: look versions up in the registry when scaffolding or adding a dependency; in an existing project, do not change dependencies or lockfiles without authorization ([Tech Stack](references/tech-stack.md)).
5. **No crash shortcuts in production**: no `.unwrap()` or `.expect()` in Rust, no `!` or `as!` in Swift; propagate typed errors.
6. **Exact arithmetic**: Rust uses checked integers for money, prices, quantities and IDs, never floating point. Apple apps use `Double` for prices and fees, integers for quantities, and always format with `FormatHelpers` and `.monospacedDigit()`.
7. **Reviews are diff-only**, and the review scope and report language are confirmed with the user first ([Code Review](references/code-review.md)).

### Backend

8. **Strict layers**: routes extract input and call services; services hold business rules; repositories run parameterized SQL; all DTOs live in `entities/` ([Code Patterns](references/backend/code-patterns.md)).
9. **One API envelope**: every endpoint returns `AppResponse<T>` (`Result<Json<BaseResponse<T>>, AppError>`); never ad-hoc JSON.
10. **Append-only migrations**: never edit or reorder an applied migration; add a new file under `backend/migrations/`.

### Web

11. **Explicit rendering mode**: before scaffolding or re-architecting a frontend, **ALWAYS ask** for CSR, SSR, SSG or Hybrid, with a recommendation and pros and cons; then enforce it ([Rendering Mode Selection](references/frontend/foundations.md#rendering-mode-selection)).
12. **Svelte 5 runes only**: never `export let`, `$:` or `on:click`.
13. **Zero-egress E2E**: Playwright runs against the dev server only; API calls are mocked and third-party requests fail the test.
14. **No `@layer components` or global `@apply`** for feature or page styling.

### Cross-platform desktop

15. **4-crate boundaries**: `desktop` -> `app` -> `core`, with `storage` implementing the `app` repository port. `core` is pure; `app` never imports GPUI or concrete storage ([Code Patterns](references/desktop/code-patterns.md)).
16. **One state owner, responsive UI**: mutations run in order on the UI executor; disk and network I/O never do ([Foundations](references/desktop/foundations.md#3-concurrency-model--ui-responsiveness)).

### Apple-native iOS & macOS

17. **100% native**: iOS 27 and macOS 27 minimum, Apple frameworks only, no third-party packages, webviews, or Mac Catalyst ([Foundations](references/apple/foundations.md)).
18. **MV architecture**: views hold state and call services; no view models, use cases, repositories, DI containers or local Swift packages ([Code Patterns](references/apple/code-patterns.md#2-mv-without-dependency-injection)).
19. **`MainActor` by default**: no `@MainActor` annotations; heavy work moves off with `@concurrent`, and every type used there is `nonisolated` ([Concurrency](references/apple/foundations.md#3-concurrency)).
20. **Strict placement, one type per file**: data types in `Entities/`, enums in `Enums/`, infrastructure in `Classes/`, domain API services in `Services/` ([Layers](references/apple/code-patterns.md#1-architectural-layers--separation-of-concerns)).
21. **Networking**: transport lives in `Classes/HttpClient/`, API workflows in `Services/`; views never call the network ([Services](references/apple/services.md)).
22. **Opt-in profiles**: ask whether the app needs multiple profiles before adding `profileId`; in an existing project, follow what it does ([SwiftData](references/apple/code-patterns.md#6-swiftdata-persistence--model-invariants)).
23. **View naming**: screens end in `Page`, `.sheet` modals in `Sheet`, bottom-anchored panels in `Tray` (used instead of popovers); components take no `View` suffix.
24. **Swift Testing only**: `import Testing`, `@Suite`, `@Test`.

---

## What to Read

Find your current task and read only the relevant reference files:

| If your task is... | Read this reference first |
| :--- | :--- |
| **Starting a new project** (any platform, including the app logo) | [Setup](references/setup-project.md) |
| **Deciding where to place files or folders** | [Project Structure](references/project-structure.md) |
| **Selecting libraries or adding dependencies** | [Tech Stack](references/tech-stack.md) |
| **Writing or updating README.md, AGENTS.md, or docs/** | [Documentation](references/documentation.md) |
| **Verifying, committing, or handing off** | [Workflow & Verification](references/workflow.md) |
| **Managing environment variables, secrets, Compose, or Docker** | [Environment and Compose](references/environment-and-docker.md) |
| **Building a backend endpoint, migration, or service** | [Backend Code Patterns](references/backend/code-patterns.md) → [Vertical Slice](references/backend/feature.md) |
| **Changing backend startup, config, or error handling** | [Backend Foundations](references/backend/foundations.md) |
| **Implementing auth, passwords, or Redis sessions** | [Backend Optional Components](references/backend/optional-components.md) |
| **Choosing a rendering mode, or changing frontend setup, CSS tokens, or the API client** | [Frontend Foundations](references/frontend/foundations.md) |
| **Building a frontend page, component, or state module** | [Frontend Code Patterns](references/frontend/code-patterns.md) → [Vertical Slice](references/frontend/feature.md) |
| **Implementing auth state, toasts, or theme toggling** | [Frontend Optional Components](references/frontend/optional-components.md) |
| **Setting up a GPUI workspace, concurrency, or startup** | [Desktop Foundations](references/desktop/foundations.md) |
| **Building a GPUI view or model, or desktop persistence** | [Desktop Code Patterns](references/desktop/code-patterns.md) → [Vertical Slice](references/desktop/feature.md) |
| **Designing desktop layouts, themes, shortcuts, or feedback** | [Desktop UI Guide](references/desktop/ui.md) |
| **Packaging a desktop app (macOS DMG, Windows EXE, Linux DEB)** | [Desktop Packaging](references/desktop/packaging.md) |
| **Setting up an iOS, macOS or shared app** | [Apple Foundations](references/apple/foundations.md) → [iOS](references/ios/foundations.md) / [macOS](references/macos/foundations.md) |
| **Building a SwiftUI view, model, or helper** | [Apple Code Patterns](references/apple/code-patterns.md) → [Vertical Slice](references/apple/feature.md) |
| **Designing iOS or macOS UI, Liquid Glass, or tables** | [Apple UI/UX](references/apple/ui-ux.md) → [iOS](references/ios/ui-ux.md) / [macOS](references/macos/ui-ux.md) |
| **Building Apple API clients or services** | [Apple Networking & Services](references/apple/services.md) |
| **Reviewing code or generating an HTML review report** | [Code Review](references/code-review.md) |

---

## Execution Procedure

1. **Inspect context**: repository manifests (`Cargo.toml`, `package.json`, `.xcodeproj`), existing tests, and contributor documentation.
2. **Follow boundaries**: apply the golden rules and the guide for the area you are changing.
3. **Verify**: run checks proportional to the change and attribute failures honestly ([Workflow & Verification](references/workflow.md)).
4. **Hand off**: summarize changes, checks run, and operational limits.
