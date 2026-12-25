# Workflow & Verification Standards

Verification commands, Git rules, and handoff standards for every af-project platform.

---

## 1. Automated Verification Commands

Choose verification based on the files and behavior changed. Run the smallest set of checks that gives useful coverage; run the full suite when a change spans multiple areas, affects shared foundations, or carries enough risk that focused checks are insufficient. A task does not require checks for untouched areas just because they are listed below.

Inspect the project's scripts and existing verification setup before choosing checks. Report the exact commands run and their results. If a check fails, determine whether the failure is caused by the current change. Compare with the pre-change state when practical; otherwise describe the failure and evidence without labeling it pre-existing. Do not hide failures or attribute unrelated failures to the change.

### Backend Quality Gates
Execute from `backend/`:

```sh
# 1. Format check
cargo fmt --check

# 2. Unit and HTTP contract tests
cargo test

# 3. Strict Clippy linting (warnings treated as errors)
cargo clippy --all-targets --all-features --locked -- -D warnings
```

### Frontend Quality Gates
Execute from `frontend/`:

```sh
# 1. Svelte & TypeScript type check (TypeScript 7; needs Node.js 20.16+ on PATH, also in CI)
bun run check

# 2. ESLint and Prettier checks
bun run lint

# 3. Unit and component tests (always run via bun run test:unit, never plain bun test)
bun run test:unit

# 4. Code formatting check only (already part of lint)
bun run format:check

# 5. Playwright E2E browser tests (with dev server only)
bun run test:e2e
```

### Desktop Quality Gates (Cross-Platform GPUI)
Execute from the desktop workspace root (`./test.sh` runs all three):

```sh
# 1. Format check
cargo fmt --all --check

# 2. Strict Clippy linting (warnings treated as errors)
cargo clippy --workspace --all-targets --locked -- -D warnings

# 3. Full workspace test suite
cargo test --workspace --locked
```

For a change confined to one crate, run that crate first: `cargo test --locked -p <app>-core` (or `-app`, `-storage`, `-desktop`).

For a packaging change, also build the artifact ([Desktop Packaging](desktop/packaging.md)):

```sh
bash packaging/macos/archive.sh      # macOS .app bundle
bash packaging/linux/package.sh      # Linux .deb
iscc packaging/windows/installer.iss # Windows installer (on Windows)
```

### Apple Quality Gates (iOS & macOS)
Execute from the app folder (`app/`, `ios/`, `macos/`, or the repository root):

| Project | Run |
| :--- | :--- |
| macOS only | `./test.sh` |
| iOS only | `./test.sh` (simulator; `SIMULATOR='<name>'` picks another) |
| Shared iOS and macOS | `./test.sh`, then `DESTINATION='platform=iOS Simulator,name=iPhone 17' ./test.sh` |

A shared app is verified only when **both** platforms build, because code inside `#if os(...)` is not compiled for the other one. `./run.sh` launches the app. `swift test` applies only to Swift Package Manager projects with a `Package.swift`; these apps are `.xcodeproj` projects.

---

## 2. Infrastructure & Docker Operations

Run these commands from the repository root:

```sh
# Start backing services in the background for host development (omit redis if unused)
docker compose up postgres redis -d

# Start the full containerized stack
docker compose up -d --build

# View real-time container logs
docker compose logs -f

# Stop and remove project containers and networks
docker compose down
```

---

## 3. Database Migration Verification

When modifying database schemas:
1. **Append-only**: never edit or reorder a migration that has been applied. Add a new sequential file under `backend/migrations/` (`YYYYMMDDHHMM_description.sql`).
2. **Clean slate**: verify migrations apply to a completely fresh database without errors:
   ```sh
   sqlx migrate run
   ```
3. **Compile-time embedding**: `sqlx::migrate!()` runs at compile time, so new SQL files must be present during `cargo check`, `cargo build`, and image creation.
4. **Offline query cache**: after changing any `sqlx::query!` macro or migration, regenerate the cache with `cargo sqlx prepare` (needs `DATABASE_URL` and a `sqlx-cli` matching the `sqlx` crate version) and keep `.sqlx/` with the code; the Docker build compiles with `SQLX_OFFLINE=true`.

---

## 4. Git Rules

- **Branches**: always work on the current branch. Never create or switch branches unless the user explicitly asks.
- **Commits**: commit only when the user has asked for it or has already granted applicable authorization. Message examples describe style, not permission.
- **Pushing**: never run `git push --force`. `--force-with-lease` only when the user explicitly requests it. If a push fails because the remote diverged, explain and ask how to proceed.
- **User changes**: never discard unrelated files or modifications in the working tree.

---

## 5. Handoff & Commits

Before reporting a task complete or submitting a pull request, check `git status --short` and inspect the diff. An uncommitted working tree is a valid handoff; do not require a clean tree.

Report:
1. **Summary of changes**: what was implemented, updated, or refactored, and what remains uncommitted when relevant.
2. **Verification statement**: the commands run and their results, including relevant failures and checks not run.
3. **Operational limits**: known edge cases, pending credentials, or remaining out-of-scope work.

### Commit Message Style

- A clear natural language summary in title or sentence case.
- **No Conventional Commit prefixes** (`feat:`, `fix:`, `chore:`).
- For multi-part changes, add a blank line and dashed bullet details.

```text
Add user profile settings endpoint and validation
```

```text
Add user profile settings endpoint and validation

- Implement settings route, service, and DTO validation in backend
- Add settings repository query with parameterized SQL
- Add Svelte 5 settings component in frontend and wire with api.ts
- Add Playwright E2E journey test covering settings update
```
