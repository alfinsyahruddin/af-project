# Tech Stack Defaults & Criteria

These conventions define the standard defaults when building a new Rust backend or SvelteKit web frontend under the `af-project` guideline.

> [!IMPORTANT]
> **Latest stable versions, looked up at scaffold time.** When creating a project or adding a dependency, query the registry (crates.io, npm, Docker Hub, Apple release notes) for the newest **stable** release; never rely on remembered versions and never use pre-releases (`-rc`, `-beta`, `-alpha`, `next`). The starter templates were verified against the versions they declare; bump them to the current latest when scaffolding. Lockfiles (`Cargo.lock`, `bun.lock`) plus `--locked` / `--frozen-lockfile` keep builds reproducible afterwards.
>
> Exact pins (`=x.y.z`) are reserved for two cases only: the Rust toolchain (`rust-toolchain.toml`) and `gpui-kit`, which must be upgraded together with `Cargo.lock` as one change.

---

## 1. Backend Stack Matrix

| Concern | Standard Default | Criteria to Add | Rationale |
| :--- | :--- | :--- | :--- |
| **API Runtime** | Rust (2024 edition), Tokio, Actix-web 4 | Core HTTP runtime for all backend services | High throughput, memory safety, strong concurrency |
| **Relational Database** | PostgreSQL 19, SQLx 0.9 (`runtime-tokio`, `tls-rustls`) | When persistent, structured relational data is required | Pure SQL control, compile-time query verification |
| **Schema Migrations** | SQLx Migrations | Append-only SQL files embedded at compile time via `sqlx::migrate!()` | Zero-dependency deployment; binary runs migrations on startup |
| **Shared State & Caching** | None initially | Redis 8 (`redis` crate 1.x, `connection-manager`) for revocable user sessions, rate limiting, queues, or distributed cache | Sub-millisecond distributed in-memory key-value storage |
| **Outbound HTTP** | Reqwest 0.13 (`rustls`, `json`), `error_for_status()` on every call | When calling external APIs, encapsulated in dedicated client adapters | Async connection pooling and TLS support |
| **Security & Auth** | Argon2id (`argon2` 0.6), JWT (`jsonwebtoken` 12, `rust_crypto` backend) | For account registration, password hashing, and token authentication | Cryptographically secure against GPU/ASIC attacks |
| **Validation** | `validator` crate (added with the first validated DTO), typed errors | Input validation at service and DTO boundaries | Clean declarative struct field validation |
| **Environment Loading** | `dotenvy` crate | Loads `.env` during local host execution without error if file is missing in container | Predictable local developer workflow |
| **Logging** | `log` + `env_logger` (`RUST_LOG`, default `info`), `middleware::Logger` | Every service | Structured, level-filtered logs; never `eprintln!` |
| **Release Optimization** | `[profile.release]` (LTO fat, strip symbols, panic=abort) | Production binary compilation | Lean, high-speed release binary with minimal size |
| **Code Quality** | Rustfmt, Clippy (`-D warnings`) | Static analysis and formatting enforced on every commit | Eliminates compiler warnings, enforces idiomatic Rust |

---

## 2. Frontend Stack Matrix

| Concern | Standard Default | Criteria to Add | Rationale |
| :--- | :--- | :--- | :--- |
| **Web Framework** | SvelteKit 3, Svelte 5, TypeScript 7 (type-checking; ESLint uses the TypeScript 6 API) | Rendering mode chosen with user (**CSR**, **SSR**, **SSG**, or **Hybrid**) | High performance, fine-grained reactivity with Runes, and flexible per-project or per-route rendering |
| **SvelteKit Adapter** | `@sveltejs/adapter-static` (CSR/SSG) or `@sveltejs/adapter-node` (SSR/Hybrid) | Static builds served by Nginx/CDN (CSR/SSG) or Node/Bun runtime server (SSR/Hybrid) | Matches deployment complexity to the chosen rendering mode |
| **Package Manager** | Bun | Fast package management, script runner, and lockfile provider | Sub-second dependency installation and fast execution |
| **CSS & Design Tokens** | Tailwind CSS v4 (`@tailwindcss/vite`) | Utility classes styled with CSS variables and custom `@theme` design tokens | Zero-runtime CSS with modern cascade layers |
| **Iconography** | `unplugin-icons` + `@iconify-json/lucide` | Lucide icons compiled to Svelte components at build time (`import IconSun from '~icons/lucide/sun'`) | Only used icons are bundled; zero runtime fetches (no third-party egress) |
| **Charts & Visuals** | Native SVG or charting libraries | Add domain-specific charting libraries (e.g., `lightweight-charts`, Chart.js) when required | Lightweight and accessible data visualization |
| **Unit & Component Testing** | Vitest (run under Node: `vitest run`), JSDOM, Testing Library | Unit tests for pure utilities and component behavior | Fast ESM-native test runner |
| **Browser E2E Testing** | Playwright (Chromium) | Critical user journeys with 100% mocked backend API endpoints | Reliable browser automation without flakiness |

---

## 3. Desktop Stack Matrix

These conventions define the standard defaults when building a native desktop application under the `af-project` guideline:

| Concern | Standard Default | Criteria to Add | Rationale |
| :--- | :--- | :--- | :--- |
| **Language & Toolchain** | Rust (2024 edition), pinned 1.100.1 in `rust-toolchain.toml` | Core systems runtime across all target OSs | Memory safety, zero-cost abstractions, deterministic domain execution |
| **UI Framework** | GPUI via `gpui-kit = "=1.1.0"` | Native GPU-accelerated desktop user interface | Fast immediate-mode feel with retained efficiency, high FPS |
| **Workspace Architecture** | 4-Crate Acyclic (`core`, `app`, `storage`, `desktop`) | Segregating domain logic from UI, state, and persistence | Testable engine without window manager, strict boundary enforcement |
| **State Ownership** | Single `SessionController` on UI executor | Command dispatch, session state, and monotonic revisions | Prevents race conditions; atomic revisioning |
| **View State Transport** | Immutable `Arc<Projection>` slices | Passing read-only state projections to GPUI views | Zero lock contention, thread-safe, no deep clones on re-renders |
| **Persistence & Snapshot** | Versioned JSON, atomic rename coordinator | Single local user profile and preferences persistence | Simple zero-dependency file storage; crash resilience via `.recovery` |
| **Concurrency & I/O** | Dedicated background storage worker (unbounded channel, 250 ms debounce, 2 s max delay, flush on quit) | Serialized file persistence and background calculations | Keeps the main UI executor responsive (60+ FPS) |
| **Arithmetic Integrity** | Checked integer math (`u32`/`u64`/`u128`) | Domain math, financial accounting, and entity IDs | Strictly eliminates IEEE-754 floating point rounding drift |
| **Packaging & Distribution** | Native bundles: macOS (.app/DMG), Windows (Inno Setup EXE), Linux (.deb) | Platform-specific installable distribution outputs | Frictionless native installation matching platform user expectations |

---

## 4. Apple-Native macOS Stack Matrix

These conventions define the standard defaults when building a 100% Apple-native macOS desktop application:

| Concern | Standard Default | Criteria to Add | Rationale |
| :--- | :--- | :--- | :--- |
| **Language & Concurrency** | Swift 6 (`.v6` language mode) | Core systems language with strict data-race safety | Thread-safety guaranteed at compile time via `Sendable` and actors |
| **UI Framework** | SwiftUI (Native Desktop Controls) | Declarative UI for macOS 26+ (Tahoe) | Fluid 120Hz ProMotion animations, native window chrome, Liquid Glass |
| **Data Persistence** | SwiftData (`@Model`) | Persistent relational storage on local SQLite | Lightweight declarative schemas, safe `#Predicate`, opt-in profile isolation |
| **Data Visualizations** | Apple Charts (`import Charts`) | Realized P&L curves, bar charts, distribution grids | Hardware-accelerated native vector rendering with hover scrubbing |
| **Network Client** | `HttpClientProtocol` + `URLSessionHttpClient` | External HTTP APIs and remote data synchronization | Clean async/await abstraction located strictly in `Services/` |
| **Domain Precision** | Double prices/fees + integer lots | Financial calculations and trading metrics | Accurate weighted averages with `.monospacedDigit()` and `FormatHelpers` |
| **Unit & System Testing** | Apple Swift Testing (`import Testing`) | Unit, logic, and service mock testing (`@Suite`, `@Test`) | Modern macro-based test runner replacing legacy XCTest |
| **Packaging & Release** | `xcodebuild` + `release.sh` | Builds Release `.app` and packages for local deployment | Automated, predictable local packaging without Xcode GUI overhead |

---

## 5. Project Infrastructure Matrix

| Concern | Standard Default | Criteria to Add | Rationale |
| :--- | :--- | :--- | :--- |
| **Local Orchestration** | Docker Compose (`docker-compose.yml` in root) | Local backing services (PostgreSQL, optional Redis) and full-stack testing | Reproducible local environment matching production |
| **Containerization** | Multi-stage Dockerfiles | Rust release compilation (Alpine), and Bun build to Nginx Alpine (CSR/SSG) or server runtime (SSR/Hybrid) | Minimal runtime image sizes without build tools |
| **Configuration** | Service-specific dual `.env` templates | Distinct host (`.env.example`) and container (`.env.docker.example`) in `backend/` and `frontend/` | Clear separation of host localhost vs container network |

---

## 6. Architectural Guardrails: What NOT to Use

> [!CAUTION]
> Avoid introducing the following patterns or libraries:
> - **Do NOT use ORMs (Diesel, SeaORM)**: Always use SQLx with parameterized SQL. We prioritize explicit query control, schema predictability, and compile-time verification over ORM magic.
> - **Do NOT use Legacy Svelte Syntax**: Never generate Svelte 3/4 idioms (`export let`, `$:`, `on:click`). Always use Svelte 5 runes (`$props`, `$state`, `$derived`, `onclick`).
> - **Do NOT use npm/yarn/pnpm**: Always use `bun` as the project package manager and script runner to maintain lockfile consistency.
> - **Do NOT embed external calls directly in services**: Always wrap outbound third-party APIs in a `clients/` adapter behind a trait.
> - **Do NOT use Tailwind `@layer components` for feature or page styling**: Colocate styles directly in Svelte components with utility classes or scoped `<style>` blocks. Keep global `src/app.css` strictly for design tokens, CSS variables, and base resets.
> - **Do NOT mix GPUI forks or unpin GPUI Kit**: Always use `gpui_kit` re-exports (`gpui-kit = "=1.1.0"`). Do not track upstream Zed `main` independently or mix GPUI dependencies.
> - **Do NOT perform disk or network I/O on the UI thread**: Desktop UI event handlers and render functions must never perform blocking filesystem or network operations. Always offload persistence to a background worker.
> - **Do NOT use third-party UI packages or webviews in macOS**: Apple-native macOS apps must strictly use 100% native Apple frameworks (SwiftUI, SwiftData, Charts).
> - **Do NOT make direct network calls in macOS views**: All HTTP calls must reside in `Services/` conforming to `HttpClientProtocol` and implemented via `URLSessionHttpClient`.
> - **Do NOT write new tests with XCTest**: Use Apple's modern Swift Testing framework (`@Suite`, `@Test`).
> - **Do NOT violate 4-crate boundaries**: `core` must never import UI, storage, clocks, or filesystem. `app` must never import GPUI or concrete OS storage. `storage` must never call back into UI views.
