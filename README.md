<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./resources/af-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="./resources/af-light.svg">
  <img src="./resources/af-light.svg" alt="af-project Logo" width="88" height="88" />
</picture>

# af-project

**A reusable project guideline and agent skill for Alfin's personal software projects across platforms.**

<p align="center">
    <a href="./skills/af-project/LICENSE"><img src="https://img.shields.io/badge/License-Viewing--Only-blue" alt="License"/></a>
    <a href="https://www.rust-lang.org/"><img src="https://img.shields.io/badge/Rust-1.100+-orange?logo=rust" alt="Rust"/></a>
    <a href="https://svelte.dev/"><img src="https://img.shields.io/badge/Svelte-5_Runes-FF3E00?logo=svelte" alt="Svelte 5"/></a>
    <a href="https://github.com/longbridge/gpui-kit"><img src="https://img.shields.io/badge/GPUI_Kit-1.1.0-blueviolet" alt="GPUI Kit"/></a>
</p>

<br />

</div>

It provides strict architectural invariants, progressive setup workflows, and concrete reference implementations.

---

## What's Included?

- 🦀 **Backend Architecture**: Layered Rust API (Actix).
- ⚡ **Frontend Architecture**: SvelteKit 3 (Svelte 5, Bun, Tailwind CSS).
- 🖥️ **Desktop Architecture (Cross-Platform)**: Native 4-crate Rust + GPUI application (`core`, `app`, `storage`, `desktop`) with cross-platform packaging (macOS DMG, Windows Inno Setup EXE, Linux DEB).
- 🍎 **iOS & macOS Architecture (Apple-Native)**: 100% Apple-native SwiftUI apps for iPhone, iPad and Mac, with one multiplatform `app/` when a project has both (SwiftData, Charts, Swift 6 with `MainActor` default isolation, MV, opt-in multi-profile isolation, and protocol-driven HTTP services).
- 🔒 **Security**: Argon2id password hashing, revocable Redis multi-device session tracking, and JWT auth.
- 🧪 **Testing**: Rust HTTP contract and workspace tests, Vitest unit suites, Playwright E2E journeys, and modern Apple Swift Testing suites.
- 🐳 **Containerized**: Production-ready multi-stage Dockerfiles and healthchecked Docker Compose services.
- 🔍 **Code Review & HTML Reports**: Standardized review checklist, ambiguity handling, language selection (English/Indonesian), and self-contained interactive HTML review artifacts.

---

## Commands

### 1. Installation

Make sure Node.js is installed, then run:

```sh
npx skills add alfinsyahruddin/af-project
```

### 2. Update

```sh
npx skills update af-project
```

### 3. Remove

```sh
npx skills remove af-project
```

---

## Usage in Coding Agents

Instruct your agent to follow this guideline by adding this line to your project's `AGENTS.md` or `CLAUDE.md`:

```markdown
Use `af-project` skill.
```

---

## License

This is a private project. The skill source is available for viewing only under [`skills/af-project/LICENSE`](./skills/af-project/LICENSE).
