---
name: af-project
description: Apply af-project conventions when creating or evolving Alfin's personal software projects. Trigger when asked to follow this project guideline, scaffold a new repository, implement Rust/Actix APIs, SvelteKit frontends, or Apple-native iOS and macOS applications (SwiftUI/SwiftData, iPhone/iPad/Mac), review architecture, conduct code reviews with HTML reports, or enforce full-stack project standards.
license: Viewing-Only
metadata:
  author: Alfin Syahruddin
  version: "1.1.0"
---

# af-project

Reusable architecture, workflow, and code guidelines for Alfin's personal projects across backend, web, cross-platform desktop, and Apple-native iOS and macOS platforms.

> [!NOTE]
> - **Backend & Web**: Rust/Actix API and SvelteKit (with rendering mode—CSR, SSR, SSG, or Hybrid—chosen with the user) represent the reference stack when building web services.
> - **Native Desktop (Cross-Platform)**: Rust with GPUI (via GPUI Kit) in an acyclic 4-crate workspace (`core`, `app`, `storage`, `desktop`) represents the reference standard for cross-platform desktop applications.
> - **Apple-Native iOS & macOS**: 100% Apple-native SwiftUI, SwiftData, Charts, and native frameworks for iOS 27+ and macOS 27+, Swift 6 with `MainActor` default isolation, MV architecture without view models or DI containers, opt-in multi-profile isolation, and Services-based networking (`HttpClientProtocol` + `URLSessionHttpClient`). One shared `app/` folder when a project has both.
> - **Other platforms** (e.g. Android, CLI tools, ML pipelines): Follow the shared rules (Setup, Documentation, Workflow) and the target platform's idiomatic design patterns.

---

## Inviolable Golden Rules

When creating or modifying code under this guideline, agents and contributors must strictly enforce these invariants:

1. **Strict Layer Segregation**:
   - *Backend*: Routes only extract HTTP inputs and invoke services. Repositories only execute parameterized SQL. Services orchestrate business rules and external I/O. All domain DTOs strictly reside in `entities/`.
   - *Cross-Platform Desktop*: Strict acyclic 4-crate workspace boundary (`desktop` -> `app` -> `core`, with `storage` implementing the `app` repository port). `core` never imports UI, storage, clocks, random generators, or filesystem APIs. `app` never imports GPUI or concrete OS storage. `storage` never calls back into views.
   - *Apple-Native (iOS & macOS)*: Strict directory layout: `Entities/` for SwiftData `@Model` classes and ALL data/DTO structs, `Enums/` for ALL states, options, routes, methods, and error enums, `Extensions/` for extensions of other types, `Helpers/` for pure calculations and formatters, `Classes/` for infrastructure (HTTP client, config, state, storage, toast, logger, menu commands), `Components/` for reusable views, `Pages/` for feature screens, and `Services/` for domain API calls.
2. **Unified API Envelope**: Every HTTP endpoint returns `AppResponse<T>` (`Result<Json<BaseResponse<T>>, AppError>`) via `.json()` or `.json_data()`. Never return ad-hoc, raw JSON structures.
3. **Zero Unwraps in Production**: Never use `.unwrap()` or `.expect()` in production Rust paths, and never use `!` force-unwrapping or `as!` force-casting in production Swift paths; propagate errors via typed throwing errors or `Result`.
4. **Single State Owner & UI Thread Responsiveness**:
   - *Desktop (GPUI)*: The application session controller is owned on the main UI executor. All mutations are ordered sequentially on the UI thread. Disk persistence runs on a dedicated background worker with debouncing.
   - *Apple-Native (SwiftUI)*: Default Actor Isolation is `MainActor`, so no `@MainActor` annotations. CPU-intensive work, including API response decoding, moves off the main actor with `@concurrent` functions. Types used there, including every type in a server response, are `nonisolated`.
5. **No Floating-Point Financial Drift**:
   - *Rust*: Checked integer arithmetic only for prices, lots, money, and IDs. Floating-point numbers are strictly forbidden in domain accounting.
   - *Apple-Native*: `Double` precision is used for stock prices and broker fees, while quantities/lots use integer arithmetic. Always apply `.monospacedDigit()` and dedicated `FormatHelpers` for visual stability and currency formatting.
6. **Latest Stable Dependencies, Locked Builds**: When scaffolding a project or adding a dependency, look up and use the newest **stable** release from the registry (crates.io, npm, Docker Hub); never rely on remembered versions and never use pre-releases. Exact pins exist only for the Rust toolchain (`rust-toolchain.toml`) and `gpui-kit` (currently `=1.1.0`), which are upgraded together with `Cargo.lock` as one change. In an existing project, never change dependencies or lockfiles (`Cargo.lock`, `bun.lock`) without authorization, and build with `--locked` / `--frozen-lockfile`. Apple-native projects target iOS 27 and macOS 27 at minimum and use 100% native Apple frameworks with zero third-party UI packages or webviews.
7. **Svelte 5 Runes Only (Web)**: All frontend components must use modern Svelte 5 Runes (`$props`, `$state`, `$derived`, `$effect`). Never generate legacy Svelte 3/4 syntax (`export let`, `$:`, `on:click`).
8. **Explicit Frontend Rendering Mode (Web)**: Before scaffolding or architecting a web frontend, **ALWAYS ask the user** whether they want **CSR**, **SSR**, **SSG (Prerendered)**, or **Hybrid**, **suggest the most suitable option** for the project, and **explain the pros and cons** of each. Once chosen, enforce that mode consistently (e.g., for CSR: `export const ssr = false;` in root `+layout.ts`, `@sveltejs/adapter-static`, and no `+page.server.ts` / `+server.ts`; for SSG: `export const prerender = true;` with `@sveltejs/adapter-static`; for SSR or Hybrid: use a server adapter such as `@sveltejs/adapter-node`, allow server routes where needed, and guard browser-only APIs like `window`/`localStorage`).
9. **Zero-Egress E2E Tests (Web)**: Playwright browser tests run with only the frontend dev server. Every request is routed: API calls are served by mock fixtures, third-party requests (fonts, CDNs, icon APIs) are blocked, and tests fail on any unmocked or third-party request.
10. **Apple Networking Invariant**: Foundational HTTP transport (`HttpClientProtocol` and `URLSessionHttpClient`) strictly resides in `Classes/HttpClient/`. Domain API workflows and background sync services reside in `Services/` (e.g. `OrderBookService`) and inject `HttpClientProtocol`. Never make direct network calls in views.
11. **SwiftData Models & Opt-In Profiles**: All SwiftData entities must be `final class`, and predicates must remain simple and field-oriented. Do **not** add `profileId` by default. When scaffolding, **ask the user** whether the app needs multiple profiles; only if yes, partition profile-owned entities by `profileId: UUID` and cascade-delete their records with the profile. In an existing project, follow what it already does.
    - **SwiftUI View Naming**: Screens are suffixed `Page` (`HomePage`), `.sheet` modals `Sheet` (`LeaderboardSheet`), and compact bottom-anchored panels `Tray` (`ValidatePinTray`). Use a Tray or Sheet instead of a popover. Reusable components take no `View` suffix (`TradesTable`, `StatusBadge`).
12. **Strict Struct, Enum, & Classes Placement (Apple)**: Place ALL data models, DTOs, and request/response structs in `Entities/` (one type per file). Place ALL states, status types, routes, HTTP methods, and error enums (e.g. `AppNetworkError`, `HttpMethod`) in `Enums/` (one type per file). Extensions of other types go in `Extensions/Extension+<Type>[+<Name>].swift`. In large projects, folders may be split into feature subfolders (e.g. `Entities/Products/`); see [Feature Subfolders](references/project-structure.md#feature-subfolders-for-large-projects). Place infrastructure in `Classes/`. `Services/` contains only domain service protocols and classes. Write unit tests exclusively with Swift Testing (`import Testing`, `@Suite`, `@Test`).
13. **Natural Language Commits**: When a commit is authorized, write a descriptive message. Do NOT use Conventional Commit prefixes (`feat:`, `fix:`). Multiline commit messages with dashed bullet points are explicitly intended for multi-part changes. Message style does not authorize creating a commit.
14. **Append-Only Migrations**: Never modify or reorder migrations that have already been applied. Always create a new sequential file under `backend/migrations/` (e.g. `YYYYMMDDHHMM_description.sql`).
15. **No `@layer components` for Feature Styling**: Never use Tailwind `@layer components` or global `@apply` abstractions for feature- or page-specific styling. Colocate styles directly in Svelte components using utility classes or scoped `<style>` blocks.
16. **MV & Platform Code (Apple)**: Views hold state and call services; no view models, use cases, repositories, DI containers or local Swift packages. Dependencies are protocol-typed properties or parameters with default values. A project with both iOS and macOS apps uses one native multiplatform target in `app/` (never Mac Catalyst), split with `#if os(macOS)` / `#if os(iOS)`; a single-platform app uses `ios/` or `macos/`.

---

## Agent Decision Matrix: What to Read

Find your current task and read only the relevant reference files:

| If your task is...                                            | Read this reference first                                                                                         |
| :------------------------------------------------------------ | :---------------------------------------------------------------------------------------------------------------- |
| **Starting a new project from scratch**                       | [Setup](references/setup-project.md)                                                                             |
| **Deciding where to place new files or folders**              | [Project Structure](references/project-structure.md)                                                              |
| **Selecting libraries or adding dependencies**                | [Tech Stack](references/tech-stack.md)                                                                            |
| **Writing or updating README.md, AGENTS.md, or docs/**        | [Documentation](references/documentation.md)                                                                      |
| **Running tests, linting, Docker, or handoff**                | [Workflow & Verification](references/workflow.md)                                                                 |
| **Managing environment variables, secrets, or Compose**       | [Environment and Compose](references/environment-and-docker.md)                                                   |
| **Building a new backend endpoint, migration, or service**    | [Backend Code Patterns](references/backend/code-patterns.md) → [Vertical Slice](references/backend/feature.md)     |
| **Modifying core backend startup, config, or error handling** | [Backend Foundations](references/backend/foundations.md)                                                          |
| **Implementing auth, passwords, or Redis session tracking**   | [Backend Optional Components](references/backend/optional-components.md)                                          |
| **Choosing a web frontend rendering mode**                    | [Frontend Foundations](references/frontend/foundations.md#rendering-mode-selection)                              |
| **Building a new frontend page, component, or state module**  | [Frontend Code Patterns](references/frontend/code-patterns.md) → [Vertical Slice](references/frontend/feature.md)  |
| **Modifying frontend setup, CSS tokens, or API client**       | [Frontend Foundations](references/frontend/foundations.md)                                                         |
| **Implementing auth state, toasts, or theme toggling**        | [Frontend Optional Components](references/frontend/optional-components.md)                                         |
| **Building or modifying a GPUI desktop view/model**          | [Desktop Code Patterns](references/desktop/code-patterns.md) → [Vertical Slice](references/desktop/feature.md)     |
| **Designing GPUI desktop UI, layouts, themes, or shortcuts**  | [Desktop UI Guide](references/desktop/ui.md)                                                                      |
| **Setting up GPUI desktop workspace or persistence**          | [Desktop Foundations](references/desktop/foundations.md)                                                          |
| **Packaging GPUI desktop app (macOS DMG, Windows EXE, Linux)**| [Desktop Packaging](references/desktop/packaging.md)                                                              |
| **Setting up an iOS, macOS or shared app, or SwiftData**     | [Apple Foundations](references/apple/foundations.md) → [iOS](references/ios/foundations.md) / [macOS](references/macos/foundations.md) |
| **Building a SwiftUI view, model, or helper**                 | [Apple Code Patterns](references/apple/code-patterns.md) → [Apple Vertical Slice](references/apple/feature.md)     |
| **Designing iOS or macOS UI, Liquid Glass, or Tables**        | [Apple UI/UX](references/apple/ui-ux.md) → [iOS](references/ios/ui-ux.md) / [macOS](references/macos/ui-ux.md)    |
| **Implementing API clients, network services, or sync (Apple)** | [Apple Networking & Services](references/apple/services.md)                                                      |
| **Conducting a code review or generating an HTML review report** | [Code Review](references/code-review.md)                                                                         |

---

## AI Workflow & Code Review Rules

These rules govern how you operate when assisting in an AF-Project:

- **Never auto-create a new branch**: NEVER automatically create or switch to a new Git branch while working on a task; ALWAYS work on the current branch unless explicitly instructed by the user.
- **Ask the user about any unclear decision** before proceeding. Do not assume ambiguous requirements, architecture choices, or scope. A clarifying question is always cheaper than a wrong implementation.
- **Confirm app logo icon before generating (iOS, macOS & Desktop)**: When setting up an iOS, macOS or Desktop project, generate an app logo in the style of [`assets/logo-style-reference.jpg`](assets/logo-style-reference.jpg) with a **different icon** tailored to the project. Always confirm the proposed icon/subject (and palette if changed) with the user first, then add a rounded-corner version to `README.md` ([references/setup-project.md](references/setup-project.md#4-app-logo--readme-branding-apple--desktop)).
- **Always ask frontend rendering mode**: When starting, scaffolding, or changing the architecture of a web frontend, **ALWAYS ask the user** whether they want **CSR**, **SSR**, **SSG (Prerendered)**, or **Hybrid**, **suggest the most suitable option** based on the project's purpose and constraints, and **explain the pros and cons** of each before generating frontend code ([references/frontend/foundations.md](references/frontend/foundations.md#rendering-mode-selection)).
- **Always ask report language for code reviews**: When conducting a code review, ALWAYS ask whether the user wants English or Indonesia for the HTML report before generating it ([references/code-review.md](references/code-review.md)).
- **Always clarify review scope if ambiguous**: When asked to review code without an explicit diff target, immediately prompt whether to review the latest local commit (`HEAD^!`), a specific commit SHA, a branch comparison (e.g. `main...feature`), or uncommitted working changes.
- **Strict diff-only boundary**: Only review modified and added lines in the diff. Never nitpick untouched legacy code.
- **Generate self-contained HTML artifact**: Save reports to `CODE-REVIEW/code-review-<slug>.html` and ensure `CODE-REVIEW/` is in `.gitignore`.

---

## Standard Agent Execution Procedure

1. **Inspect Context**: Check repository manifests (`Cargo.toml`, `package.json`), existing tests, and contributor documentation.
2. **Follow Boundaries**: Keep domain DTOs in `entities/`, queries in `repositories/`, logic in `services/`, and routes thin.
3. **Execute Verification**: Select and report checks appropriate to the changed area, following [Workflow & Verification](references/workflow.md). Distinguish failures caused by the change from unrelated or baseline failures.
4. **Handoff Clearly**: Summarize implemented changes, tests run, and operational limits.
