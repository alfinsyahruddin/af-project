# Documentation Standards: README, AGENTS.md, & Docs

Clear, accurate, and actionable documentation is mandatory. `README.md` introduces the project to human developers; `AGENTS.md` enforces architecture invariants for AI coding agents and contributors; `docs/` houses modular deep dives.

The starter templates in [`templates/`](../templates/) are the source of truth for the `README.md` and `AGENTS.md` skeletons; this guide only explains what goes in them.

---

## 1. Root `README.md`

Every project keeps a root `README.md` based on [`templates/README.md`](../templates/README.md). The template shows the full-stack web case; its comments say what to change for desktop and Apple projects.

### Headings & Layout Structure

The root `README.md` begins with a centered branding and preview block followed by detailed overview, features, tech stack, and setup instructions:

1. **Centered Header Block (`<div align="center">`)**:
   - **Theme-aware Logo (Web)** or **Rounded App Logo (iOS, macOS & Desktop)**:
     - *Web*: `<picture>` block specifying dark mode (`./frontend/static/logo-dark.svg`) and light mode (`./frontend/static/logo-light.svg`) with `height="36"`.
     - *iOS, macOS & Desktop*: Pre-rounded app logo (`<img src="./resources/logo-rounded.png" alt="<Project Name> Logo" width="88" height="88" />`) generated per [App Logo & README Branding](setup-project.md#5-app-logo--readme-branding-apple--desktop) (rounded corners baked into the transparent-background PNG so they render on GitHub).
   - **App Name**: App / Project Name
   - **Tagline**: Single bold sentence defining core purpose and problem solved.
   - **Badges**: Centered badges in `<p align="center">` for the project's tech stack and its primary data or third-party service providers.
2. **Overview (`## Overview`)**:
   - Bold project name followed by a comprehensive summary of functionality, target audience, and key value proposition.
   - Quick resource links: 🌐 Live Preview, 🎬 1-min Teaser, 🎥 3-min Demo.
3. **Features (`## Features`)**: Bulleted list summarizing core features.
4. **Tech Stack (`## Tech Stack`)**: Breakdown of the stacks the project has.
5. **Quick Start (`## Quick Start`)**: Step-by-step setup (Prerequisites, Environment Setup, Backing Services, Development Servers).
6. **Verification & Testing (`## Verification & Testing`)**: Focused checks vs full-suite execution guidance.
7. **License (`## License`)**: Project licensing terms.

A project may add one full-width product screenshot below the badges, inside the centered block.

---

## 2. Contributor Guide (`AGENTS.md`)

`AGENTS.md` is the primary instruction file for AI agents working in the repository. Keep it compact, prescriptive, and focused on non-negotiable rules. It explicitly instructs coding agents to use the `af-project` skill (`Use \`af-project\` skill.`).

Start from the template for the project type:

| Project | Template |
| :--- | :--- |
| Backend and web | [`templates/AGENTS.md`](../templates/AGENTS.md) |
| Desktop (GPUI) | [`templates/desktop/AGENTS.md`](../templates/desktop/AGENTS.md) |
| iOS and macOS | [`templates/apple/AGENTS.md`](../templates/apple/AGENTS.md) |

Each has three sections:
1. **Documentation Index**: the modular guides under `docs/`.
2. **Golden Rules**: the project's non-negotiable constraints, written out so the file stands on its own.
3. **Verification Checklist**: what to run and report.

A repository with several project types merges the rules that apply into one `AGENTS.md`. Delete rows and rules for parts the project does not have.

---

## 3. Modular `docs/` Directory Guidelines

> [!TIP]
> When a project grows, avoid bloating `AGENTS.md`. Split deep domain rules into focused markdown files in `docs/`, one topic per file. Create each when it has content:

- `docs/backend.md`: Deep dive on entities, transactions, external client retry backoff, and SQL queries.
- `docs/frontend.md`: Component catalog, theme tokens, client session helpers, and modal patterns.
- `docs/environment.md`: Full reference table of all environment variables, public vs secret attributes, and default ports.
- `docs/testing.md`: Testing guidelines, mock fixture setups, and contract validation.
- `docs/workflow.md`: Contributor git workflows, migration verification steps, and release tagging.
- `docs/code-review.md`: Project-specific review checks, on top of the skill's review procedure.

Desktop and Apple projects use `docs/architecture.md`, `docs/ui-ux.md`, and `docs/workflow.md`.

When committing a change to an invariant, endpoint, or environment variable, update its documentation in that commit.
