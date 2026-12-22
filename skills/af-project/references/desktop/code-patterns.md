# Desktop Architecture & Code Patterns

This guide defines the architectural standards, layer responsibilities, GPUI view patterns, and inviolable code rules for building native desktop applications in Rust.

---

## 1. Architectural Layers & Responsibilities

The 4-crate workspace enforces unidirectional flow and strict separation of concerns:

```text
┌────────────────────────────────────────────────────────────────────────┐
│ <app>-desktop (GPUI & OS Presentation)                                 │
│ ├─ Main window, workspace layout, split panes, title bar               │
│ ├─ GPUI Kit controls, custom vector graphics, theme bindings           │
│ └─ Keyboard shortcuts, action dispatch, toast & modal dialogs          │
└──────────────────────────────────┬─────────────────────────────────────┘
                                   │ Dispatches Commands / Reads Arc Projections
                                   ▼
┌────────────────────────────────────────────────────────────────────────┐
│ <app>-app (Application Orchestration & Session State)                  │
│ ├─ SessionController owns domain state & command routing               │
│ ├─ Derives read-only Projections behind Arc slices                     │
│ └─ Defines SessionRepository port & serializable Snapshot DTOs         │
└──────────────────┬─────────────────────────────────┬───────────────────┘
                   │ Implements Port                 │ Executes Rules
                   ▼                                 ▼
┌────────────────────────────────────┐ ┌─────────────────────────────────┐
│ <app>-storage (Persistence)        │ │ <app>-core (Domain Engine)      │
│ ├─ Versioned JSON snapshot I/O     │ │ ├─ Deterministic business logic │
│ ├─ Background save coordinator     │ │ ├─ Checked arithmetic & rules   │
│ └─ Profile locking & recovery .bak │ │ └─ Pure state machines & models │
└────────────────────────────────────┘ └─────────────────────────────────┘
```

### Layer Responsibilities Matrix

| Crate | Permitted Dependencies | Forbidden Imports | Primary Role |
| :--- | :--- | :--- | :--- |
| `<app>-core` | None (pure standard library, optional mathematical crates) | GPUI, UI crates, OS clocks, filesystem, network, storage | Pure domain models, deterministic rules, state machines |
| `<app>-app` | `<app>-core`, serde, chrono, thiserror | GPUI, raw filesystem I/O, concrete database drivers | State orchestration, command execution, projection caching |
| `<app>-storage` | `<app>-app`, `<app>-core`, serde_json, fs | GPUI, views, UI models, network clients | Snapshot persistence, backup recovery, profile file locks |
| `<app>-desktop` | `<app>-app`, `<app>-storage`, `<app>-core`, `gpui-kit` | Business calculation shortcuts that bypass controller | View rendering, input handling, platform chrome, modals |

---

## 2. Inviolable Desktop Rules: Do's & Don'ts

| Area | Strictly Required (DO) | Invariant Violation (DON'T) |
| :--- | :--- | :--- |
| **Layer Isolation** | Maintain strict acyclic boundaries (`desktop -> app -> core`, `storage -> app`). | **Never** import GPUI or storage in `core`. Never import GPUI in `app`. |
| **Error Handling** | Return typed `Result<T, DomainError/AppError/StorageError>` and propagate with `?`. | **Never** call `.unwrap()` or `.expect()` in production paths. |
| **Thread Discipline** | Run all mutations on UI executor; run all disk I/O on background workers. | **Never** perform synchronous file or network I/O on the UI thread. |
| **Domain Arithmetic** | Checked integer arithmetic only for business/financial units (prices, IDs, counts). | **Never** use floating-point numbers (`f32`/`f64`) for financial or critical accounting. |
| **State Sharing** | Share projections with views as immutable `Arc<Projection>`. | **Never** wrap the entire state machine in a shared blocking mutex read by views. |
| **Toolchain & Locks** | Build using `--locked`; exact pins only for `rust-toolchain.toml` and `gpui-kit`; other crates are latest stable at scaffold time, locked by `Cargo.lock`. | **Never** bump the toolchain or GPUI Kit separately; upgrade them together with `Cargo.lock`. |
| **Commit Style** | Use descriptive natural language summaries without conventional prefixes. | **Never** use `feat:`, `fix:`, `chore:` prefixes. |
| **Persistence Safety** | Write `.tmp` + `sync_all`, copy current to `.recovery`, atomic rename, fsync the directory; load falls back to `.recovery`. | **Never** directly overwrite an existing snapshot or delete the last known-good copy. |

---

## 3. GPUI View & Component Patterns

### Modern GPUI View Implementation
Views implement `Render` (`render(&mut self, window: &mut Window, cx: &mut Context<Self>)`), observe the model entity, and consume immutable projections. Import GPUI only through `use gpui_kit::*;` (plus `gpui_kit::prelude::*` for `when`/`when_some`):

```rust
use gpui_kit::component::ActiveTheme;
use gpui_kit::component::button::{Button, ButtonVariants};
use gpui_kit::prelude::*;
use gpui_kit::*;

use crate::app_model::AppModel;
use crate::settings_modal::SettingsModalView;

pub struct WorkspaceView {
    app_model: AppModel,
    settings: Option<Entity<SettingsModalView>>,
    _model_observer: Subscription,
}

impl WorkspaceView {
    pub fn new(app_model: AppModel, cx: &mut Context<Self>) -> Self {
        // Re-render whenever the controller publishes a new projection
        let model_observer = cx.observe(app_model.entity(), |_, _, cx| cx.notify());
        Self {
            app_model,
            settings: None,
            _model_observer: model_observer,
        }
    }

    fn toggle_settings(&mut self, cx: &mut Context<Self>) {
        self.settings = match self.settings.take() {
            Some(_) => None,
            None => Some(cx.new(|cx| SettingsModalView::new(self.app_model.clone(), cx))),
        };
        cx.notify();
    }
}

impl Render for WorkspaceView {
    fn render(&mut self, _window: &mut Window, cx: &mut Context<Self>) -> impl IntoElement {
        // Arc clone only: views never lock or deep-copy domain state
        let projection = self.app_model.projection(cx);
        let theme = cx.theme();

        div()
            .flex()
            .flex_col()
            .size_full()
            .bg(theme.background)
            .text_color(theme.foreground)
            .child(
                div()
                    .h(px(36.0))
                    .px_3()
                    .flex()
                    .items_center()
                    .justify_between()
                    .border_b_1()
                    .border_color(theme.border)
                    .text_sm()
                    .font_weight(FontWeight::SEMIBOLD)
                    .child("Trading Preferences")
                    .child(
                        Button::new("toggle-settings")
                            .ghost()
                            .label("Settings")
                            .on_click(cx.listener(|this, _, _, cx| this.toggle_settings(cx))),
                    ),
            )
            .child(
                div()
                    .p_3()
                    .flex()
                    .flex_col()
                    .gap_1()
                    .text_xs()
                    .child(format!(
                        "Buy fee: {} bps",
                        projection.preferences.buy_fee_bps
                    ))
                    .child(format!(
                        "Sell fee: {} bps",
                        projection.preferences.sell_fee_bps
                    ))
                    .child(format!("Revision: {}", projection.revision)),
            )
            .when_some(projection.status_message.clone(), |this, message| {
                this.child(
                    div()
                        .px_3()
                        .text_xs()
                        .text_color(theme.muted_foreground)
                        .child(message),
                )
            })
            .when_some(self.settings.clone(), |this, settings| this.child(settings))
    }
}
```

### Keyboard Actions & Scoped Shortcuts
Bind actions declaratively using GPUI actions:

```rust
use gpui_kit::{App, KeyBinding, actions};

actions!(
    workspace,
    [SubmitOrder, CancelOrder, ToggleTheme, OpenSettings]
);

pub fn register_keybindings(cx: &mut App) {
    cx.bind_keys([
        KeyBinding::new("enter", SubmitOrder, Some("OrderForm")),
        KeyBinding::new("escape", CancelOrder, Some("OrderForm")),
        KeyBinding::new("cmd-t", ToggleTheme, None),
        KeyBinding::new("cmd-,", OpenSettings, None),
    ]);
}
```

---

## 4. Single State Owner & Background Persistence Pattern

The `SessionController` coordinates state mutations and emits serializable snapshots to the storage coordinator:

```rust
// Wiring (desktop main.rs): unbounded, so `send` never blocks the UI thread and never drops a revision
let (save_tx, save_rx) = crossbeam_channel::unbounded::<Snapshot>();
let coordinator = spawn_save_coordinator(save_rx, repository)?;
let controller = SessionController::new(restored, save_tx);

// In SessionController::update_preferences (full version: feature.md §2)
new_pref.validate()?;                                   // 1. pure core rules
let revision = self.revision.checked_add(1).ok_or(AppError::RevisionExhausted)?; // 2. checked revision
self.current_projection = Arc::new(/* new projection */);  // 3. immutable projection
save_tx.send(snapshot)                                  // 4. queue save; failure is reported, never ignored
```

### Storage Save Coordinator (Background Thread)
```rust
use std::io;
use std::sync::Arc;
use std::thread::JoinHandle;
use std::time::{Duration, Instant};

use crossbeam_channel::{Receiver, RecvTimeoutError};

use <app>_app::types::{SessionRepository, Snapshot};

const DEBOUNCE: Duration = Duration::from_millis(250);
/// Upper bound on how long a continuous burst can postpone a save.
const MAX_DELAY: Duration = Duration::from_secs(2);

/// Spawns the background writer. Join the returned handle after the sender is
/// dropped (on quit): the newest pending snapshot is flushed before the thread exits.
pub fn spawn_save_coordinator(
    rx: Receiver<Snapshot>,
    repository: Arc<dyn SessionRepository>,
) -> io::Result<JoinHandle<()>> {
    std::thread::Builder::new()
        .name("storage-save-coordinator".into())
        .spawn(move || {
            let mut pending: Option<Snapshot> = None;
            let mut pending_since: Option<Instant> = None;

            loop {
                match rx.recv_timeout(DEBOUNCE) {
                    Ok(snapshot) => {
                        // Coalesce everything already queued: keep only the newest revision
                        pending = Some(rx.try_iter().last().unwrap_or(snapshot));
                        let since = *pending_since.get_or_insert_with(Instant::now);
                        if since.elapsed() >= MAX_DELAY {
                            flush(repository.as_ref(), &mut pending, &mut pending_since);
                        }
                    }
                    Err(RecvTimeoutError::Timeout) => {
                        flush(repository.as_ref(), &mut pending, &mut pending_since);
                    }
                    Err(RecvTimeoutError::Disconnected) => {
                        // Shutdown: never lose the last edit
                        flush(repository.as_ref(), &mut pending, &mut pending_since);
                        break;
                    }
                }
            }
        })
}

fn flush(
    repository: &dyn SessionRepository,
    pending: &mut Option<Snapshot>,
    pending_since: &mut Option<Instant>,
) {
    *pending_since = None;
    if let Some(snapshot) = pending.take()
        && let Err(error) = repository.save(&snapshot)
    {
        log::error!(
            "background snapshot save failed (revision {}): {error}",
            snapshot.revision
        );
    }
}
```

---

## 5. Safe Persistence & Atomic Swap

Never overwrite a valid user snapshot directly. Use atomic multi-phase writing with recovery fallback:

1. **Serialize to Temporary File**: Write serialized JSON to `<profile>.json.tmp`.
2. **Sync File to Storage Medium**: `file.sync_all()` before any rename, so the new bytes are durable.
3. **Keep Last Known-Good Copy**: *Copy* (not rename) current `<profile>.json` to `<profile>.json.recovery` and sync it, so a valid live file exists at every instant.
4. **Atomic Rename**: Rename `<profile>.json.tmp` over `<profile>.json`.
5. **Sync the Directory** (Unix): `File::open(dir)?.sync_all()` so the rename itself survives power loss.
6. **Keep `.recovery`**: never delete it after the swap; loading falls back to it when the live file is missing or corrupt.

Reference implementation: [`feature.md` §3](feature.md#3-storage-persistence-port--adapter-app-storagesrclibrs).
