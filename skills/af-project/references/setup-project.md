# Project Setup & Bootstrap

Use this guide when initiating a new personal project or setting up a new repository under the `af-project` guideline.

---

## 1. Project Contract Definition

> [!IMPORTANT]
> Never generate code files or directory scaffolding before clarifying the project contract.

Ask about anything unclear, then define and document these 5 requirements:
1. **Core Purpose**: One clear sentence stating the problem this software solves.
2. **Target Platform & Frontend Rendering Mode**: Target runtime (e.g., Web + REST API, desktop, iOS or macOS app, CLI tool). For a web frontend, run [Rendering Mode Selection](frontend/foundations.md#rendering-mode-selection) with the user before scaffolding.
3. **First Vertical Slice**: The minimal end-to-end user journey that delivers tangible value (e.g., "User loads settings, modifies notification preference, and persists to database").
4. **Data & Integration Boundaries**: Required database models, persistent storage, third-party APIs, and external authentication providers.
5. **Names & Identifiers**: Distinct crate names, package identifiers, and repository names.

---

## 2. Backend & Web Bootstrap Sequence

For Rust/Actix and SvelteKit applications, follow these 5 phases:

```text
Phase 1: Root Manifests ──► Phase 2: Backend Scaffolding ──► Phase 3: Frontend Scaffolding
                                                                      │
Phase 5: Baseline Verification ◄── Phase 4: Environment & Infra ◄─────┘
```

### Phase 1: Repository Root & Manifests
1. Initialize the git repository:
   ```sh
   git init
   ```
2. Create root `.gitignore` to prevent secret leaks:
   ```gitignore
   .env
   .env.*
   !.env.example
   !.env.docker.example
   target/
   node_modules/
   build/
   .svelte-kit/
   CODE-REVIEW/
   ```
3. Create initial `README.md` and `AGENTS.md` following [Documentation Guidelines](documentation.md) (starter templates available in [`templates/README.md`](../templates/README.md) and [`templates/AGENTS.md`](../templates/AGENTS.md)).

### Phase 2: Backend Scaffolding
1. Scaffold `backend/` as a Rust package:
   ```sh
   cargo new --bin backend
   ```
2. Establish directory structure from [Project Structure](project-structure.md):
   ```sh
   mkdir -p backend/src/{clients,constants,entities,enums,guards,helpers,repositories,routes,services,setup}
   mkdir -p backend/{migrations,tests}
   ```
3. Add standard dependencies into `backend/Cargo.toml` (starter manifest available in [`templates/backend/Cargo.toml`](../templates/backend/Cargo.toml)).
4. Implement foundation primitives from [Backend Foundations](backend/foundations.md) (ready-to-copy starter files available in [`templates/backend/src/`](../templates/backend/src/)):
   - `entities/base_response.rs` and `entities/app_response.rs`
   - `entities/app_error.rs`
   - `entities/app_config.rs`
   - `setup/setup_db.rs` and `setup/setup_http_client.rs`
   - `routes/mod.rs`, `di.rs`, `http.rs`, `lib.rs`, and `main.rs`
   - For auth and sessions, or to remove them, see [Backend Optional Components](backend/optional-components.md)
5. Create initial baseline migration in `backend/migrations/202601010001_initial_schema.sql`.

### Phase 3: Frontend Scaffolding
1. With the rendering mode confirmed, scaffold `frontend/` with Bun:
   ```sh
   bunx sv@latest create frontend --template minimal --types ts \
     --add prettier eslint vitest="usages:unit" playwright="demo:no" --install bun
   ```
   Keep the generated `.gitignore` and `.prettierignore` (ESLint and Prettier read them), then copy the starter configuration from [`templates/frontend/`](../templates/frontend/) over the generated files (adapting the adapter, `+layout.ts`, and `Dockerfile` if SSR, SSG, or Hybrid was chosen) and run `bun install`. Bump every dependency in `package.json` to its latest stable version first (`bun outdated`), keeping both TypeScript aliases (see [TypeScript 7 alongside the TypeScript 6 API](frontend/foundations.md#typescript-7-alongside-the-typescript-6-api)). Append `/playwright-report` to `frontend/.gitignore`, or `bun run lint` fails after an E2E run.
2. Apply the chosen rendering mode ([Configuration per mode](frontend/foundations.md#configuration-per-mode)). The starter is CSR and already includes `adapter-static`, Tailwind CSS v4, and Lucide icons; only SSR and Hybrid need another adapter.
3. Check the [build and test configuration](frontend/foundations.md#build-and-test-configuration) (`#lib/*` imports, `$app/tsconfig`).

### Phase 4: Environment & Infrastructure Configuration
1. Create environment templates for host and Docker:
   - `backend/.env.example` & `backend/.env.docker.example`
   - `frontend/.env.example` & `frontend/.env.docker.example`
2. Create actual local `.env` and `.env.docker` files:
   ```sh
   cp backend/.env.example backend/.env
   cp backend/.env.docker.example backend/.env.docker
   cp frontend/.env.example frontend/.env
   cp frontend/.env.docker.example frontend/.env.docker
   ```
   > [!IMPORTANT]
   > Do not forget to create actual `.env` and `.env.docker` files and fill them with actual working credentials and configuration (do not leave dummy or placeholder credentials). Ensure secrets and database connection strings match your local environment so services can authenticate and run properly.
3. Copy [`templates/docker-compose.yml`](../templates/docker-compose.yml) to the repository root, and each `Dockerfile`, `.dockerignore` (and `nginx.conf` for static modes) from the templates, as described in [Environment and Compose](environment-and-docker.md).

### Phase 5: Baseline Verification
> [!TIP]
> Always verify that the empty shell compiles, lints, and starts before writing business logic.

Run the gates only for the components you scaffolded, and start only the services they need.

1. Start the backing services: `docker compose up postgres -d` (add `redis` if used).
2. Run the backend and frontend [quality gates](workflow.md#1-automated-verification-commands).
3. Review the changed files and working tree. An initial commit needs the user's authorization.

---

## 3. Apple-Native Bootstrap Sequence (iOS & macOS)

When scaffolding an Apple-native app with SwiftUI:

```text
Phase 1: Xcode & Root ──► Phase 2: Starter Files ──► Phase 3: Models & Navigation ──► Phase 4: Verification
```

### Phase 1: Project Root & Manifests
1. Confirm the platforms with the user: iOS, macOS, or both. That picks the folder: `ios/`, `macos/`, or one `app/` ([Apple Foundations](apple/foundations.md#1-which-folder-and-guides)).
2. Initialize the git repository and the Xcode project (one target plus a test target) with the [build settings](apple/foundations.md#4-toolchain--project-settings): minimum iOS 27 / macOS 27, Swift 6, `MainActor` default isolation and approachable concurrency on both targets.
3. Configure `.gitignore` (`.DS_Store`, `DerivedData/`, `.build/`, `xcuserdata/`).
4. Generate the app logo and create `README.md` (with the rounded logo) and `AGENTS.md` (from [`templates/apple/AGENTS.md`](../templates/apple/AGENTS.md)); see [App Logo & README Branding](#5-app-logo--readme-branding-apple--desktop).

### Phase 2: Starter Files
Copy [`templates/apple/`](../templates/apple/) as listed in [Starter Files](apple/foundations.md#6-starter-files), replace `<AppName>`, and keep the scripts executable (`chmod +x *.sh`). iOS-only apps use `templates/apple/ios/` scripts and have no `release.sh`.

### Phase 3: Models & Navigation
1. Define SwiftData `@Model final class` models in `<AppName>/Entities/` and add `.modelContainer(for:)` to the app. Ask whether the app needs multiple profiles; add `profileId: UUID` only if it does.
2. Rename the `MainTab` cases and `HomeRoute` routes to the app's screens. `HomePage` already gives a `TabView` on iOS and a sidebar on macOS.

### Phase 4: Baseline Verification
Run the [Apple quality gates](workflow.md#apple-quality-gates-ios--macos). A shared app must build for both platforms.

---

## 4. Desktop Bootstrap Sequence (GPUI)

```text
Phase 1: Root & Workspace ──► Phase 2: Crates ──► Phase 3: Scripts & Packaging ──► Phase 4: Verification
```

### Phase 1: Project Root & Workspace
1. Confirm the target operating systems with the user.
2. `git init`, then create `.gitignore` (`.DS_Store`, `target/`, `dist/`, `CODE-REVIEW/`).
3. Add `rust-toolchain.toml` and the workspace `Cargo.toml` from [Toolchain & Dependency Pinning](desktop/foundations.md#2-workspace-toolchain--dependency-pinning).
4. Generate the app logo and create `README.md` (with the rounded logo, see [App Logo & README Branding](#5-app-logo--readme-branding-apple--desktop)) and `AGENTS.md` (from [`templates/desktop/AGENTS.md`](../templates/desktop/AGENTS.md)).

### Phase 2: Crates
1. Create the four crates:
   ```sh
   cargo new --lib crates/<app>-core
   cargo new --lib crates/<app>-app
   cargo new --lib crates/<app>-storage
   cargo new --bin crates/<app>-desktop
   ```
2. Wire dependencies as the [layer matrix](desktop/code-patterns.md#1-architectural-layers--responsibilities) permits, and lay out modules per [Project Structure](project-structure.md#12-desktop-application-workspace-tree).
3. Follow the [bootstrap flow](desktop/foundations.md#5-application-bootstrap-flow-mainrs) and build the first [vertical slice](desktop/feature.md).

### Phase 3: Scripts & Packaging
1. Copy `run.sh`, `test.sh`, and `release.sh` from [`templates/desktop/`](../templates/desktop/), replace `<app>` / `<AppName>`, and `chmod +x *.sh`.
2. Add the packaging files for the target systems ([Desktop Packaging](desktop/packaging.md)).

### Phase 4: Baseline Verification
Commit `Cargo.lock` with the workspace when authorized, then run `./test.sh`.

---

## 5. App Logo & README Branding (Apple & Desktop)

When setting up an **Apple-native (iOS or macOS)** or **Desktop (GPUI)** project, generate an app logo following these rules:

1. **Follow the Reference Style**: Use [`assets/logo-style-reference.jpg`](../assets/logo-style-reference.jpg) as the visual style reference:
   - Square `1:1` app-icon composition with generous outer padding.
   - Minimalist, bold rounded-stroke flat vector/line-art icon with solid accent fills in a cohesive darker contrast tone on a warm, vibrant solid/subtle-gradient background.
2. **Use a Different Icon & Confirm with the User**:
   - Do **not** reuse the rooster/chicken icon from the reference image.
   - Propose a distinct icon/subject that fits the project's domain (and optionally confirm the color palette), and **confirm with the user** before generating the final logo.
3. **Export Two Variants**:
   - **Full-bleed square icon** (no pre-baked transparent corners) for the native app bundle:
     - *iOS*: Populate `AppIcon` in the asset catalog with the full-bleed square icon (iOS applies the mask).
     - *macOS*: Populate `AppIcon` in `<AppName>/Assets.xcassets/AppIcon.appiconset/` (macOS applies the squircle mask automatically).
     - *Desktop (GPUI)*: Save/convert into `assets/icons/` (`app.icns`, `app.ico`, `app-256.png`) per [Desktop Packaging](desktop/packaging.md).
   - **Rounded-corner `README.md` logo**: Export a squircle/rounded-corner PNG with transparent outer corners (e.g., ~22% corner radius, saved to `resources/logo-rounded.png` or `assets/logo-rounded.png`) so it renders rounded on GitHub (GitHub strips inline CSS `border-radius` attributes).
4. **Add the Rounded Logo to `README.md`**:
   Place the rounded logo centered at the top of the root `README.md`:
   ```html
   <div align="center">

   <img src="./resources/logo-rounded.png" alt="<Project Name> Logo" width="88" height="88" />

   # <Project Name>
   ```
