# Desktop Vertical Slice Feature

This reference implementation demonstrates how to build a complete vertical slice through every crate of a native desktop application: from the deterministic domain rule in `<app>-core`, to application command orchestration in `<app>-app`, atomic persistence in `<app>-storage`, and the reactive GPUI view in `<app>-desktop`.

The feature (trading fee preferences) is only an example. Each module is shown as a single file; see [Project Structure](../project-structure.md#12-desktop-application-workspace-tree) for folders.

---

## 1. Domain Model & Invariant Rule (`<app>-core/src/rules.rs`)

Pure business domain logic lives in `core`. No I/O, no UI, and zero `.unwrap()`:

```rust
use serde::{Deserialize, Serialize};
use thiserror::Error;

#[derive(Debug, Error, PartialEq, Eq)]
pub enum DomainError {
    #[error("broker fee percentage must be between 0 and 500 basis points (0.00% to 5.00%)")]
    FeeOutOfRange,
    #[error("maximum order lots must be greater than zero")]
    InvalidMaxLots,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct TradingPreferences {
    /// Basis points (e.g. 15 = 0.15%)
    pub buy_fee_bps: u32,
    pub sell_fee_bps: u32,
    pub max_lots_per_order: u32,
}

impl Default for TradingPreferences {
    fn default() -> Self {
        Self {
            buy_fee_bps: 15,
            sell_fee_bps: 25,
            max_lots_per_order: 50_000,
        }
    }
}

impl TradingPreferences {
    pub fn validate(&self) -> Result<(), DomainError> {
        if self.buy_fee_bps > 500 || self.sell_fee_bps > 500 {
            return Err(DomainError::FeeOutOfRange);
        }
        if self.max_lots_per_order == 0 {
            return Err(DomainError::InvalidMaxLots);
        }
        Ok(())
    }
}
```

---

## 2. Command Dispatch & Projection (`<app>-app/src/controller.rs`)

Shared application types and the repository port live in `<app>-app/src/types.rs`:

```rust
use serde::{Deserialize, Serialize};
use thiserror::Error;

use <app>_core::rules::{DomainError, TradingPreferences};

pub const SNAPSHOT_SCHEMA_VERSION: u32 = 4;

#[derive(Debug, Error)]
pub enum AppError {
    #[error(transparent)]
    Validation(#[from] DomainError),
    #[error("session revision counter exhausted")]
    RevisionExhausted,
    #[error("persistence failed: {0}")]
    Persistence(String),
}

/// Versioned, serializable session state handed to the storage layer.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Snapshot {
    pub schema_version: u32,
    pub revision: u64,
    pub preferences: TradingPreferences,
}

/// Port implemented by `<app>-storage`; the app layer never touches the filesystem.
pub trait SessionRepository: Send + Sync {
    fn save(&self, snapshot: &Snapshot) -> Result<(), AppError>;
    fn load(&self) -> Result<Option<Snapshot>, AppError>;
}
```

The `SessionController` handles incoming user commands, enforces state revisioning, updates projections behind `Arc`, and queues background saves:

```rust
use std::sync::Arc;

use crossbeam_channel::Sender;

use <app>_core::rules::TradingPreferences;

use crate::types::{AppError, SNAPSHOT_SCHEMA_VERSION, Snapshot};

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct WorkspaceProjection {
    pub revision: u64,
    pub preferences: TradingPreferences,
    pub status_message: Option<String>,
}

pub struct SessionController {
    revision: u64,
    preferences: TradingPreferences,
    current_projection: Arc<WorkspaceProjection>,
    /// Unbounded on purpose: `send` never blocks the UI thread and never drops a
    /// revision; the save coordinator coalesces bursts to the newest snapshot.
    /// `None` once persistence is closed during shutdown.
    save_tx: Option<Sender<Snapshot>>,
}

impl SessionController {
    pub fn new(restored: Option<Snapshot>, save_tx: Sender<Snapshot>) -> Self {
        let (revision, preferences) = restored
            .map(|snapshot| (snapshot.revision, snapshot.preferences))
            .unwrap_or_default();
        Self {
            revision,
            current_projection: Arc::new(WorkspaceProjection {
                revision,
                preferences: preferences.clone(),
                status_message: None,
            }),
            preferences,
            save_tx: Some(save_tx),
        }
    }

    pub fn update_preferences(&mut self, new_pref: TradingPreferences) -> Result<(), AppError> {
        // 1. Validate against pure core domain rules (no state change on failure)
        new_pref.validate()?;
        let revision = self
            .revision
            .checked_add(1)
            .ok_or(AppError::RevisionExhausted)?;

        // 2. Mutate state and advance the monotonic revision
        self.preferences = new_pref;
        self.revision = revision;

        // 3. Publish a new immutable projection
        self.current_projection = Arc::new(WorkspaceProjection {
            revision,
            preferences: self.preferences.clone(),
            status_message: Some("Preferences updated successfully".into()),
        });

        // 4. Queue the snapshot for the background coordinator (non-blocking)
        let snapshot = Snapshot {
            schema_version: SNAPSHOT_SCHEMA_VERSION,
            revision,
            preferences: self.preferences.clone(),
        };
        let queued = self
            .save_tx
            .as_ref()
            .is_some_and(|save_tx| save_tx.send(snapshot).is_ok());
        if !queued {
            log::error!("save coordinator unavailable; revision {revision} is not persisted");
            return Err(AppError::Persistence(
                "changes applied but could not be saved".into(),
            ));
        }

        Ok(())
    }

    pub fn projection(&self) -> Arc<WorkspaceProjection> {
        Arc::clone(&self.current_projection)
    }

    /// Drops the save channel so the coordinator flushes the newest snapshot and exits.
    pub fn close_persistence(&mut self) {
        self.save_tx = None;
    }
}
```

---

## 3. Storage Persistence Port & Adapter (`<app>-storage/src/lib.rs`)

The storage crate implements the port defined by the application layer. It handles crash-safe writes with `.tmp` and `.recovery` files and falls back to the last known-good snapshot on load:

```rust
pub mod save_coordinator;

use std::fs::{self, File};
use std::io::{self, Write};
use std::path::PathBuf;

use thiserror::Error;

use <app>_app::types::{AppError, SNAPSHOT_SCHEMA_VERSION, SessionRepository, Snapshot};

#[derive(Debug, Error)]
pub enum StorageError {
    #[error("filesystem error: {0}")]
    Io(#[from] io::Error),
    #[error("serialization error: {0}")]
    Serialization(#[from] serde_json::Error),
    #[error("unsupported snapshot schema version: {0}")]
    UnsupportedSchema(u32),
}

pub struct FileSessionRepository {
    base_dir: PathBuf,
}

impl FileSessionRepository {
    pub fn new(base_dir: impl Into<PathBuf>) -> Self {
        Self {
            base_dir: base_dir.into(),
        }
    }

    /// Crash-safe write: at every instant either `session.json` or
    /// `session.json.recovery` holds a complete, previously valid snapshot.
    pub fn save_atomic(&self, snapshot: &Snapshot) -> Result<(), StorageError> {
        let final_path = self.base_dir.join("session.json");
        let tmp_path = self.base_dir.join("session.json.tmp");
        let recovery_path = self.base_dir.join("session.json.recovery");

        // 1. Serialize to a temporary file and flush it to the storage medium
        let bytes = serde_json::to_vec_pretty(snapshot)?;
        let mut tmp_file = File::create(&tmp_path)?;
        tmp_file.write_all(&bytes)?;
        tmp_file.sync_all()?;
        drop(tmp_file);

        // 2. Keep the last known-good snapshot (copy, so `session.json` never disappears)
        if final_path.exists() {
            fs::copy(&final_path, &recovery_path)?;
            File::open(&recovery_path)?.sync_all()?;
        }

        // 3. Atomically replace the live snapshot
        fs::rename(&tmp_path, &final_path)?;

        // 4. Persist the directory entry so the rename survives power loss
        #[cfg(unix)]
        File::open(&self.base_dir)?.sync_all()?;

        // `.recovery` is intentionally kept: it is the fallback for `load_latest`.
        Ok(())
    }

    /// Loads `session.json`, falling back to `session.json.recovery` when the
    /// live file is missing or corrupt.
    pub fn load_latest(&self) -> Result<Option<Snapshot>, StorageError> {
        for name in ["session.json", "session.json.recovery"] {
            let bytes = match fs::read(self.base_dir.join(name)) {
                Ok(bytes) => bytes,
                Err(error) if error.kind() == io::ErrorKind::NotFound => continue,
                Err(error) => return Err(error.into()),
            };
            match serde_json::from_slice::<Snapshot>(&bytes) {
                Ok(snapshot) if snapshot.schema_version == SNAPSHOT_SCHEMA_VERSION => {
                    return Ok(Some(snapshot));
                }
                Ok(snapshot) => {
                    return Err(StorageError::UnsupportedSchema(snapshot.schema_version));
                }
                Err(error) => log::warn!("ignoring unreadable {name}: {error}"),
            }
        }
        Ok(None)
    }
}

impl SessionRepository for FileSessionRepository {
    fn save(&self, snapshot: &Snapshot) -> Result<(), AppError> {
        self.save_atomic(snapshot)
            .map_err(|error| AppError::Persistence(error.to_string()))
    }

    fn load(&self) -> Result<Option<Snapshot>, AppError> {
        self.load_latest()
            .map_err(|error| AppError::Persistence(error.to_string()))
    }
}
```

The background writer lives in `<app>-storage/src/save_coordinator.rs` (see [code-patterns.md §4](code-patterns.md#storage-save-coordinator-background-thread)).

---

## 4. GPUI Model & Settings View (`<app>-desktop/src/app_model.rs`, `settings_modal.rs`)

`AppModel` wraps the controller in a GPUI `Entity` so views can read projections and observe changes:

```rust
use std::sync::Arc;

use gpui_kit::*;

use <app>_app::controller::{SessionController, WorkspaceProjection};
use <app>_app::types::AppError;
use <app>_core::rules::TradingPreferences;

/// Cheap-to-clone handle to the single state owner, which lives on the UI thread.
/// Views read immutable projections through it and observe it for changes.
#[derive(Clone)]
pub struct AppModel {
    controller: Entity<SessionController>,
}

impl AppModel {
    pub fn new(controller: SessionController, cx: &mut App) -> Self {
        Self {
            controller: cx.new(|_| controller),
        }
    }

    pub fn entity(&self) -> &Entity<SessionController> {
        &self.controller
    }

    pub fn projection(&self, cx: &App) -> Arc<WorkspaceProjection> {
        self.controller.read(cx).projection()
    }

    pub fn update_preferences(
        &self,
        preferences: TradingPreferences,
        cx: &mut App,
    ) -> Result<(), AppError> {
        self.controller.update(cx, |controller, cx| {
            let result = controller.update_preferences(preferences);
            // Observers re-render with the new projection
            cx.notify();
            result
        })
    }

    pub fn close_persistence(&self, cx: &mut App) {
        self.controller
            .update(cx, |controller, _| controller.close_persistence());
    }
}
```

The settings view renders with GPUI Kit components, parses input, and dispatches the command through the model:

```rust
use gpui_kit::component::ActiveTheme;
use gpui_kit::component::button::{Button, ButtonVariants};
use gpui_kit::prelude::*;
use gpui_kit::*;

use <app>_core::rules::TradingPreferences;

use crate::app_model::AppModel;

pub struct SettingsModalView {
    app_model: AppModel,
    buy_fee_input: String,
    sell_fee_input: String,
    error_message: Option<String>,
}

impl SettingsModalView {
    pub fn new(app_model: AppModel, cx: &mut Context<Self>) -> Self {
        let pref = app_model.projection(cx).preferences.clone();
        Self {
            app_model,
            buy_fee_input: pref.buy_fee_bps.to_string(),
            sell_fee_input: pref.sell_fee_bps.to_string(),
            error_message: None,
        }
    }

    fn save_preferences(&mut self, cx: &mut Context<Self>) {
        let (Ok(buy_fee_bps), Ok(sell_fee_bps)) = (
            self.buy_fee_input.trim().parse::<u32>(),
            self.sell_fee_input.trim().parse::<u32>(),
        ) else {
            self.error_message = Some("Fees must be whole basis points".into());
            cx.notify();
            return;
        };

        // Keep fields this form does not edit
        let current = self.app_model.projection(cx).preferences.clone();
        let new_pref = TradingPreferences {
            buy_fee_bps,
            sell_fee_bps,
            ..current
        };

        self.error_message = self
            .app_model
            .update_preferences(new_pref, cx)
            .err()
            .map(|error| error.to_string());
        cx.notify();
    }
}

impl Render for SettingsModalView {
    fn render(&mut self, _window: &mut Window, cx: &mut Context<Self>) -> impl IntoElement {
        let theme = cx.theme();

        div()
            .w(px(400.0))
            .p_4()
            .bg(theme.popover)
            .rounded_md()
            .flex()
            .flex_col()
            .gap_3()
            .child(
                div()
                    .text_base()
                    .font_weight(FontWeight::BOLD)
                    .child("Settings"),
            )
            .when_some(self.error_message.clone(), |this, error| {
                this.child(div().text_xs().text_color(theme.danger).child(error))
            })
            .child(
                Button::new("save-button")
                    .primary()
                    .label("Save Changes")
                    .on_click(cx.listener(|this, _, _, cx| this.save_preferences(cx))),
            )
    }
}
```

---

## 5. Verification: Tests Across the Slice

Every crate has dedicated test boundaries verifying its behavior in isolation:

### Unit Test in `<app>-core` (`tests/rules_test.rs`)
```rust
use <app>_core::rules::{DomainError, TradingPreferences};

#[test]
fn test_validates_excessive_fee() {
    let pref = TradingPreferences {
        buy_fee_bps: 600, // exceeds 500 bps limit
        sell_fee_bps: 25,
        max_lots_per_order: 100,
    };
    assert_eq!(pref.validate(), Err(DomainError::FeeOutOfRange));
}
```

### Workflow Test in `<app>-app` (`tests/workflows.rs`)
```rust
use crossbeam_channel::Receiver;

use <app>_app::controller::SessionController;
use <app>_app::types::Snapshot;
use <app>_core::rules::TradingPreferences;

fn create_test_controller() -> (SessionController, Receiver<Snapshot>) {
    let (save_tx, save_rx) = crossbeam_channel::unbounded();
    (SessionController::new(None, save_tx), save_rx)
}

#[test]
fn test_update_preferences_emits_projection() {
    let (mut controller, rx) = create_test_controller();
    let pref = TradingPreferences {
        buy_fee_bps: 20,
        sell_fee_bps: 30,
        max_lots_per_order: 10_000,
    };

    assert!(controller.update_preferences(pref.clone()).is_ok());
    assert_eq!(controller.projection().preferences, pref);
    assert_eq!(controller.projection().revision, 1);
    assert_eq!(rx.try_recv().map(|snapshot| snapshot.revision), Ok(1));
}

#[test]
fn test_invalid_preferences_leave_state_untouched() {
    let (mut controller, rx) = create_test_controller();
    let invalid = TradingPreferences {
        buy_fee_bps: 900,
        ..TradingPreferences::default()
    };

    assert!(controller.update_preferences(invalid).is_err());
    assert_eq!(controller.projection().revision, 0);
    assert!(rx.try_recv().is_err());
}
```

### Persistence Test in `<app>-storage` (`tests/persistence.rs`)
```rust
use std::sync::{Arc, Mutex};

use <app>_app::types::{AppError, SNAPSHOT_SCHEMA_VERSION, SessionRepository, Snapshot};
use <app>_core::rules::TradingPreferences;
use <app>_storage::FileSessionRepository;
use <app>_storage::save_coordinator::spawn_save_coordinator;

fn snapshot(revision: u64) -> Snapshot {
    Snapshot {
        schema_version: SNAPSHOT_SCHEMA_VERSION,
        revision,
        preferences: TradingPreferences::default(),
    }
}

#[test]
fn test_atomic_save_and_recovery() {
    let temp_dir = tempfile::tempdir().unwrap();
    let repo = FileSessionRepository::new(temp_dir.path());

    repo.save_atomic(&snapshot(1)).unwrap();
    repo.save_atomic(&snapshot(2)).unwrap();
    assert!(!temp_dir.path().join("session.json.tmp").exists());
    assert_eq!(repo.load_latest().unwrap().map(|s| s.revision), Some(2));

    // A corrupt live file falls back to the last known-good snapshot
    std::fs::write(temp_dir.path().join("session.json"), b"{ torn write").unwrap();
    assert_eq!(repo.load_latest().unwrap().map(|s| s.revision), Some(1));
}

#[derive(Default)]
struct RecordingRepository {
    saved: Mutex<Vec<u64>>,
}

impl SessionRepository for RecordingRepository {
    fn save(&self, snapshot: &Snapshot) -> Result<(), AppError> {
        self.saved.lock().unwrap().push(snapshot.revision);
        Ok(())
    }

    fn load(&self) -> Result<Option<Snapshot>, AppError> {
        Ok(None)
    }
}

#[test]
fn test_coordinator_coalesces_and_flushes_on_shutdown() {
    let repository = Arc::new(RecordingRepository::default());
    let (tx, rx) = crossbeam_channel::unbounded();
    let handle = spawn_save_coordinator(rx, repository.clone()).unwrap();

    for revision in 1..=3 {
        tx.send(snapshot(revision)).unwrap();
    }
    drop(tx);
    handle.join().unwrap();

    assert_eq!(repository.saved.lock().unwrap().last(), Some(&3));
}
```
