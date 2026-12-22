# Desktop Foundations

This guide defines the foundational setup, workspace configuration, dependency pinning, and core runtime architecture for building native desktop applications in Rust using GPUI and GPUI Kit, based on the proven 4-crate architectural standard.

---

## 1. Multi-Crate Workspace Architecture

Desktop applications are structured as a clean, acyclic 4-crate Cargo workspace. This separation guarantees deterministic domain logic, testability without window managers, safe persistence, and a decoupled UI runtime:

```mermaid
flowchart TD
    desktop["<app>-desktop: GPUI bootstrap, views, modals, platform chrome"] --> app["<app>-app: session controller, commands, projections"]
    desktop --> storage["<app>-storage: atomic persistence, snapshot coordinator, locks"]
    desktop --> kit["GPUI Kit and re-exported GPUI (=1.1.0)"]
    storage --> app
    app --> core["<app>-core: domain types, rules, deterministic engine"]
```

### Crate Invariants & Boundaries

1. **`<app>-core` (Domain & Engine)**:
   - Contains pure business logic, mathematical rules, and state machines.
   - **Zero external side-effects**: Strictly prohibited from importing UI frameworks, storage, OS clocks, system random generators, or filesystem APIs.
   - Deterministic and 100% testable via pure unit and invariant contract tests.

2. **`<app>-app` (Application & State Controller)**:
   - Owns the `SessionController`, command dispatch, account/session state, and projection derivation.
   - Defines the abstract repository ports (e.g., `SessionRepository` trait) and persistable snapshot DTOs.
   - **Zero UI and concrete storage**: Never imports GPUI or concrete OS filesystem adapters.
   - Testable via fast workflow tests without spawning OS windows.

3. **`<app>-storage` (Persistence & File Coordination)**:
   - Implements the application layer's repository ports.
   - Manages versioned JSON snapshots, profile file locking (`.lock`), and background save coordination.
   - **Zero UI callbacks**: Communicates with the application layer solely through data structures and traits. Never triggers UI re-renders or imports views.

4. **`<app>-desktop` (Presentation & Packaging)**:
   - Concrete application entrypoint (`main.rs`).
   - Owns GPUI models, views, custom controls, keyboard actions, modals, and platform window chrome.
   - Coordinates background workers and passes cached projections behind `Arc<T>` to views.
   - Owns native asset embedding and OS packaging pipelines.

---

## 2. Workspace Toolchain & Dependency Pinning

Only two things are pinned exactly: the compiler (`rust-toolchain.toml`) and GPUI Kit (`=x.y.z`), because GPUI snapshots break between releases. Every other dependency uses the **latest stable version looked up at scaffold time** (crates.io), with `Cargo.lock` + `--locked` keeping builds reproducible. The versions below were current when this guide was last verified; look up newer ones when scaffolding.

### `rust-toolchain.toml`
```toml
[toolchain]
channel = "1.100.1"
components = ["rustfmt", "clippy"]
targets = ["aarch64-apple-darwin", "x86_64-apple-darwin", "x86_64-pc-windows-msvc", "x86_64-unknown-linux-gnu"]
```

### Workspace Root `Cargo.toml`
```toml
[workspace]
members = [
    "crates/<app>-core",
    "crates/<app>-app",
    "crates/<app>-storage",
    "crates/<app>-desktop",
]
resolver = "3"
default-members = ["crates/<app>-desktop"]

[workspace.package]
version = "0.1.0"
edition = "2024"
rust-version = "1.100"
license = "MIT"

[workspace.dependencies]
<app>-core = { path = "crates/<app>-core" }
<app>-app = { path = "crates/<app>-app" }
<app>-storage = { path = "crates/<app>-storage" }

# GPUI via GPUI Kit: the ONLY exact pin (with rust-toolchain.toml). Upgrade Kit, toolchain and Cargo.lock together.
gpui-kit = "=1.1.0"

# Everything else: latest stable at scaffold time; Cargo.lock + --locked keep builds reproducible.
serde = { version = "1.0.230", features = ["derive"] }
serde_json = "1.0.157"
thiserror = "2.0.21"
crossbeam-channel = "0.5.17"
log = "0.4.35"
env_logger = "0.11.13"
dirs = "7.0.0"
tempfile = "3.27.0"

[workspace.lints.clippy]
all = "warn"

[profile.release]
lto = "thin"
codegen-units = 8
strip = "none"
```

> [!CAUTION]
> Always use `gpui_kit` re-exports and its matching GPUI snapshot. Do NOT independently track upstream Zed `main`, override snapshot crates, or mix GPUI forks. Upgrade Kit, GPUI, compiler toolchain, and `Cargo.lock` together as an atomic update. Always run cargo with `--locked`.

---

## 3. Concurrency Model & UI Responsiveness

Desktop applications enforce a strict threading architecture to prevent UI freezes and ensure deterministic state updates:

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│ UI Thread / GPUI Main Executor                                              │
│                                                                             │
│  [User Action] ──> [cx.dispatch_action] ──> [SessionController.apply()]     │
│                                                          │                  │
│  [Views Re-render] <── [cx.notify()] <── [Update Arc<T>] │                  │
└──────────────────────────────────────────────────────────┼──────────────────┘
                                                           │ (Debounced channel)
                                                           ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ Dedicated Background Storage Worker (Non-blocking)                          │
│                                                                             │
│  [Save Coordinator] ──> [Serialize JSON] ──> [Atomic Swap via .tmp / .bak] │
└─────────────────────────────────────────────────────────────────────────────┘
```

1. **Single State Owner on UI Thread**:
   - The `SessionController` (in `<app>-app`) is owned by a GPUI `Entity` (wrapped by `AppModel`) on the main UI executor.
   - All domain state mutations are strictly sequential and executed on the UI thread.
2. **Zero Disk or Network I/O on UI Thread**:
   - Never perform synchronous file reading/writing, database access, or network calls inside GPUI view render loops or action handlers.
   - Disk persistence is offloaded to a dedicated background worker thread over an **unbounded** `crossbeam-channel` (sending never blocks the UI and never drops a revision; the worker coalesces).
3. **Debounced Persistence & Coalescing**:
   - Consecutive rapid user actions (e.g. typing, slider dragging) coalesce saves using a debounce window (typically 250 ms) with a maximum delay (e.g. 2 s) so continuous input cannot postpone saving forever.
   - On quit, the sender is dropped and the worker thread is joined: the newest pending snapshot is always flushed.
4. **Projections Behind `Arc` Slices**:
   - Views never take mutable locks on domain models.
   - The controller produces immutable snapshot projections wrapped in `Arc<Projection>`, enabling views to read data with zero lock contention and minimal cloning.

---

## 4. Error Handling Hierarchy

Error handling is organized into strictly typed domain errors per layer, with zero uncaught panics:

| Layer | Error Type | Responsibility |
| :--- | :--- | :--- |
| `<app>-core` | `DomainError` | Invariant violations, business rule rejections, arithmetic boundary errors |
| `<app>-app` | `AppError` | Command validation failures, unauthorized operations, session state errors |
| `<app>-storage` | `StorageError` | I/O failures, schema mismatches, serialization errors, profile lock conflicts |
| `<app>-desktop` | Toast / Dialog Notification | Presents user-friendly feedback; maps error severity without panicking |

```rust
// Inviolable Rule: Zero unwrap() or expect() in production code paths
// Always propagate errors or provide explicit user-facing fallback
let restored = repository.load_latest().map_err(|err| {
    log::error!("Failed to load snapshot: {err:?}");
    AppError::Persistence(err.to_string())
})?;
```

---

## 5. Application Bootstrap Flow (`main.rs`)

The desktop application initializes in standard sequence:

1. **Environment & Logging Initialization**: Initialize logging subscriber (e.g. `env_logger` or `tracing`) with sensible defaults for release vs debug.
2. **Directory & Lock Setup**: Locate standard OS application data directories (via `dirs` crate: `~/Library/Application Support/<app>` on macOS, `%APPDATA%\<app>` on Windows, `~/.local/share/<app>` on Linux). Acquire the exclusive profile `.lock`.
3. **Storage & Controller Wiring**: Initialize storage repository, restore the latest validated snapshot or initialize fallback default state.
4. **GPUI Application Launch** (gpui-kit 1.x API: `gpui_kit::application()`, `gpui_kit::open_window`, `Entity`/`Context<T>`/`Window`; no `ViewContext`, `WindowContext` or `new_view`). `open_window` is asynchronous and returns a `Task`, which must be awaited or detached (dropping it cancels the window). Register `gpui_kit::assets::Assets`, or component icons render blank:

```rust
mod app_model;
mod keybindings;
mod settings_modal;
mod workspace_view;

use std::error::Error;
use std::sync::Arc;

use gpui_kit::*;

use <app>_app::controller::SessionController;
use <app>_storage::FileSessionRepository;
use <app>_storage::save_coordinator::spawn_save_coordinator;

use crate::app_model::AppModel;
use crate::workspace_view::WorkspaceView;

fn main() {
    env_logger::Builder::from_env(env_logger::Env::default().default_filter_or("info")).init();
    if let Err(error) = run() {
        log::error!("startup failed: {error}");
        std::process::exit(1);
    }
}

fn run() -> Result<(), Box<dyn Error>> {
    // 1. OS data directory (profile lock acquisition omitted for brevity)
    let data_dir = dirs::data_dir()
        .ok_or("no OS application data directory")?
        .join("<app>");
    std::fs::create_dir_all(&data_dir)?;

    // 2. Storage, restored state, background save coordinator
    let repository = Arc::new(FileSessionRepository::new(&data_dir));
    let restored = repository.load_latest()?;
    let (save_tx, save_rx) = crossbeam_channel::unbounded();
    let coordinator = spawn_save_coordinator(save_rx, repository)?;
    let controller = SessionController::new(restored, save_tx);

    // 3. GPUI application
    let application = gpui_kit::application().with_assets(gpui_kit::assets::Assets);
    application.run(move |cx: &mut App| {
        gpui_kit::init(cx);
        keybindings::register_keybindings(cx);

        let app_model = AppModel::new(controller, cx);

        // Flush the last snapshot before the process exits
        let quit_model = app_model.clone();
        let mut coordinator = Some(coordinator);
        cx.on_app_quit(move |cx| {
            quit_model.close_persistence(cx);
            if let Some(handle) = coordinator.take()
                && handle.join().is_err()
            {
                log::error!("save coordinator panicked during shutdown");
            }
            async {}
        })
        .detach();

        let bounds = Bounds::centered(None, size(px(1440.0), px(900.0)), cx);
        let options = WindowOptions {
            window_bounds: Some(WindowBounds::Windowed(bounds)),
            ..Default::default()
        };
        let window = gpui_kit::open_window(options, cx, |_, cx| {
            cx.new(|cx| WorkspaceView::new(app_model, cx))
        });
        cx.spawn(async move |cx| {
            if let Err(error) = window.await {
                log::error!("failed to open main window: {error}");
                cx.update(|cx| cx.quit());
            }
        })
        .detach();
    });
    Ok(())
}
```
