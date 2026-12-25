# Agent & Contributor Guide

Use `af-project` skill.

Welcome to **<Project Name>**, a cross-platform desktop app built with Rust and GPUI. This document establishes the core architectural principles, golden rules, and verification procedures.

---

## 1. Documentation Index

Create each guide when it has content.

| Guide | Content |
| :--- | :--- |
| `docs/architecture.md` | Crate boundaries, state ownership, persistence |
| `docs/ui-ux.md` | Layout, theme tokens, shortcuts, feedback |
| `docs/workflow.md` | Verification gates, packaging, pre-handoff checklist |

---

## 2. Inviolable Golden Rules

1. **4-Crate Boundaries**: `desktop` -> `app` -> `core`, with `storage` implementing the `app` repository port. `core` never imports UI, storage, clocks, random generators, or filesystem APIs. `app` never imports GPUI or concrete storage. `storage` never calls back into views.
2. **Single State Owner**: The session controller lives on the UI executor, and all mutations run there in order. Views read `Arc` projections.
3. **Responsive UI**: No disk or network I/O on the UI thread. Saves run on a background worker with debouncing and flush on quit.
4. **Safe Persistence**: Write `.tmp`, sync, keep a `.recovery` copy, then rename atomically.
5. **No Unwraps in Production**: No `.unwrap()` or `.expect()`; use typed errors and `?`.
6. **Checked Arithmetic**: Integer math only for money, quantities, and IDs; never floating point.
7. **Locked Toolchain**: Upgrade `rust-toolchain.toml`, `gpui-kit`, and `Cargo.lock` together. Use `gpui_kit` re-exports. Run cargo with `--locked`.
8. **Ask and Stay Put**: Ask about unclear decisions. Never create or switch Git branches unless asked.
9. **Natural Language Commits**: When a commit is authorized, use concise natural language without Conventional Commit prefixes (`feat:`, `fix:`).

---

## 3. Verification Checklist

Choose checks based on the files and behavior changed.

1. **All gates**: `./test.sh` (format check, Clippy, workspace tests).
2. **One crate**: `cargo test --locked -p <app>-core` (or `-app`, `-storage`, `-desktop`).
3. **Local Scripts**: `./run.sh` launches the app; `./release.sh` builds the macOS `.app`.
4. **Git Review**: Check `git status --short` and inspect `git diff`. Preserve unrelated user changes.

Report the commands run and their results, and distinguish failures caused by the change from unrelated or baseline failures. An uncommitted working tree is a valid handoff. Commit only when the user has authorized it.
