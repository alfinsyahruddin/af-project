# Project Setup & Bootstrap

Use this guide when initiating a new personal project or setting up a new repository under the `af-project` guideline.

---

## 1. Project Contract Definition

> [!IMPORTANT]
> Never generate code files or directory scaffolding before clarifying the project contract.

Define and document these 5 fundamental requirements:
1. **Core Purpose**: One clear sentence stating the problem this software solves.
2. **Target Platform & Frontend Rendering Mode**: Target runtime (e.g., Web + REST API, Desktop, Mobile app, CLI tool). When building a web frontend, **ALWAYS ask the user** whether they want **CSR**, **SSR**, **SSG (Prerendered)**, or **Hybrid**, **suggest the most suitable option** for their use case, and **present the pros and cons** of each mode (see [Frontend Rendering Mode Selection](frontend/foundations.md#rendering-mode-selection)) before scaffolding.
3. **First Vertical Slice**: The minimal end-to-end user journey that delivers tangible value (e.g., "User loads settings, modifies notification preference, and persists to database").
4. **Data & Integration Boundaries**: Required database models, persistent storage, third-party APIs, and external authentication providers.
5. **Names & Identifiers**: Distinct crate names, package identifiers, and repository names.

---

## 2. Ordered Bootstrap Sequence

For standard Rust/Actix backend and SvelteKit web applications, follow this 5-phase bootstrap sequence:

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
   - `setup/setup_db.rs`
   - `di.rs`, `http.rs`, and `main.rs`
5. Create initial baseline migration in `backend/migrations/202601010001_initial_schema.sql`.

### Phase 3: Frontend Scaffolding
1. Confirm the user's chosen frontend rendering mode (**CSR**, **SSR**, **SSG**, or **Hybrid**) after presenting the recommendation and pros/cons. Then scaffold `frontend/` with Bun:
   ```sh
   bunx sv@latest create frontend --template minimal --types ts \
     --add prettier eslint vitest="usages:unit" playwright="demo:no" --install bun
   ```
   Keep the generated `.gitignore` and `.prettierignore` (ESLint and Prettier read them), then copy the starter configuration from [`templates/frontend/`](../templates/frontend/) over the generated files (adapting the adapter, `+layout.ts`, and `Dockerfile` if SSR, SSG, or Hybrid was chosen) and run `bun install`. Bump every dependency in `package.json` to its latest stable version first (`bun outdated`), keeping both TypeScript aliases (see [TypeScript 7 alongside the TypeScript 6 API](frontend/foundations.md#typescript-7-alongside-the-typescript-6-api)). Append `/playwright-report` to `frontend/.gitignore`, or `bun run lint` fails after an E2E run.
2. Configure the chosen rendering mode:
   - **CSR (Single-Page Application)**:
     - In `frontend/src/routes/+layout.ts`:
       ```ts
       export const ssr = false;
       export const prerender = false;
       ```
     - Install `@sveltejs/adapter-static@^4` (`bun add --cwd frontend -d @sveltejs/adapter-static@^4`) and configure `adapter({ fallback: 'index.html' })` and Tailwind in `frontend/vite.config.ts` (starter configuration in [`templates/frontend/vite.config.ts`](../templates/frontend/vite.config.ts)).
   - **SSG (Prerendered Static Site)**:
     - In `frontend/src/routes/+layout.ts`:
       ```ts
       export const prerender = true;
       ```
     - Install `@sveltejs/adapter-static@^4` (`bun add --cwd frontend -d @sveltejs/adapter-static@^4`) and configure `adapter()` in `frontend/vite.config.ts`.
   - **SSR (Server-Side Rendering) or Hybrid**:
     - Keep SSR enabled (SvelteKit default `ssr = true`). For **Hybrid**, override `export const prerender = true;` or `export const ssr = false;` only on the specific routes/layouts that need static prerendering or client-only rendering.
     - Install a server adapter such as `@sveltejs/adapter-node` (`bun add --cwd frontend -d @sveltejs/adapter-node`) instead of `adapter-static`, configure it in `frontend/vite.config.ts`, and update `frontend/Dockerfile` to run the Node/Bun server instead of Nginx static serving.
3. Install Tailwind CSS v4 and iconography:
   ```sh
   bun add --cwd frontend -d @tailwindcss/vite tailwindcss
   bun add --cwd frontend -d unplugin-icons @iconify-json/lucide
   ```
   Add `@import 'tailwindcss';` and `@custom-variant dark (&:where(.dark, .dark *));` to `src/app.css`.
4. Declare `#lib/*` subpath imports in `package.json` and extend `$app/tsconfig` in `tsconfig.json` as shown in [Frontend Foundations](frontend/foundations.md#build-and-test-configuration).
5. Set up foundation primitives from [Frontend Foundations](frontend/foundations.md) (ready-to-copy starter files available in [`templates/frontend/`](../templates/frontend/)).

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
3. Configure `docker-compose.yml` in the repository root for local backing services (PostgreSQL, optional Redis) as detailed in [Environment and Compose](environment-and-docker.md) (starter template available in [`templates/docker-compose.yml`](../templates/docker-compose.yml)).

### Phase 5: Baseline Verification
> [!TIP]
> Always verify that the empty shell compiles, lints, and starts before writing business logic.

Choose checks for the platform and components scaffolded. For this standard backend-and-frontend stack, run the applicable backend and frontend baseline checks below. Do not start optional services or run checks for components that are not part of the setup. For later tasks, use the proportional verification guidance in [Workflow & Verification](workflow.md).

1. Start only the backing services required by the scaffold (Redis is optional unless the app uses it):
   ```sh
   docker compose up postgres -d
   ```
   If Redis is configured and needed, start it with `docker compose up redis -d`.
2. Run backend checks:
   ```sh
   cd backend && cargo fmt --check && cargo test && cargo clippy --all-targets --all-features --locked -- -D warnings
   ```
3. Run frontend checks:
   ```sh
   cd frontend && bun run check && bun run lint && bun run test:unit && bun run format:check
   ```
4. Review the changed files and working tree. An initial commit is optional and requires the user's authorization; the commit message examples in [Workflow & Verification](workflow.md) specify style, not permission to commit.

---

## 3. Apple-Native macOS Bootstrap Sequence

When scaffolding a 100% Apple-native macOS desktop application using SwiftUI, SwiftData, and Charts:

```text
Phase 1: Xcode & Root ──► Phase 2: Directory Architecture ──► Phase 3: Services & Primitives
                                                                     │
Phase 5: Baseline Verification ◄── Phase 4: SwiftData Models & App ◄─┘
```

### Phase 1: Project Root & Manifests
1. Initialize the git repository and Xcode project with a minimum deployment target of macOS 26 (Tahoe) (`MACOSX_DEPLOYMENT_TARGET = 26.0`).
2. Configure `.gitignore` for macOS/Xcode (`.DS_Store`, `DerivedData/`, `.build/`, `xcuserdata/`).
3. Generate the app logo and create `README.md` (with the rounded logo) and `AGENTS.md` detailing Apple-native invariants and natural language commit style — see [App Logo & README Branding (macOS & Desktop)](#4-app-logo--readme-branding-macos--desktop).

### Phase 2: Directory Architecture
Establish the standard layer segregation under `<AppName>/`:
```sh
mkdir -p <AppName>/{Entities,Enums,Helpers,Classes/{HttpClient,Config},Services,Components,Pages}
mkdir -p <AppName>Tests
```

### Phase 3: Primitives & Formatting Setup
1. Copy core HTTP client primitives from [`templates/macos/Classes/HttpClient/`](../templates/macos/Classes/HttpClient/) into `<AppName>/Classes/HttpClient/`:
   - `HttpClientProtocol.swift`
   - `URLSessionHttpClient.swift`
2. Copy configuration protocol from [`templates/macos/Classes/Config/`](../templates/macos/Classes/Config/) into `<AppName>/Classes/Config/`:
   - `ConfigProtocol.swift`
3. Copy network model entities from [`templates/macos/Entities/`](../templates/macos/Entities/) into `<AppName>/Entities/`:
   - `FormData.swift`
   - `BaseResponse.swift`
4. Copy network and domain enums from [`templates/macos/Enums/`](../templates/macos/Enums/) into `<AppName>/Enums/`:
   - `HttpMethod.swift`
   - `AppNetworkError.swift`
5. Copy formatting utilities from [`templates/macos/Helpers/FormatHelpers.swift`](../templates/macos/Helpers/FormatHelpers.swift) into `<AppName>/Helpers/FormatHelpers.swift`.
6. Copy `run.sh`, `test.sh`, and `release.sh` from [`templates/macos/`](../templates/macos/) into the project root, replace `<AppName>`, and keep them executable (`chmod +x *.sh`).

### Phase 4: SwiftData Schema & App Entrypoint
1. Define SwiftData `@Model final class` models in `<AppName>/Entities/`. Ask the user whether the app needs multiple profiles; add `profileId: UUID` only if it does.
2. Configure `<AppName>App.swift` with `.modelContainer(for: [...])`.
3. Build root desktop navigation in `ContentPage.swift` using `NavigationSplitView`.

### Phase 5: Baseline Verification
Verify that the clean project builds and tests pass:
```sh
xcodebuild \
  -project <AppName>.xcodeproj \
  -scheme <AppName> \
  -configuration Debug \
  -destination 'platform=macOS' \
  build
```

---

## 4. App Logo & README Branding (macOS & Desktop)

When setting up a **macOS (Apple-native)** or **Desktop (GPUI)** project, generate an app logo following these rules:

1. **Follow the Reference Style**: Use [`assets/logo-style-reference.jpg`](../assets/logo-style-reference.jpg) as the visual style reference:
   - Square `1:1` app-icon composition with generous outer padding.
   - Minimalist, bold rounded-stroke flat vector/line-art icon with solid accent fills in a cohesive darker contrast tone on a warm, vibrant solid/subtle-gradient background.
2. **Use a Different Icon & Confirm with the User**:
   - Do **not** reuse the rooster/chicken icon from the reference image.
   - Propose a distinct icon/subject that fits the project's domain (and optionally confirm the color palette), and **confirm with the user** before generating the final logo.
3. **Export Two Variants**:
   - **Full-bleed square icon** (no pre-baked transparent corners) for the native app bundle:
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
