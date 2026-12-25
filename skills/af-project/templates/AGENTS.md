# Agent & Contributor Guide

Use `af-project` skill.

Welcome to <Project Name>. This document establishes the core architectural principles, golden rules, and verification procedures.

---

## 1. Documentation Index

Create each guide when it has content.

| Guide | Content |
| :--- | :--- |
| `docs/backend.md` | Layer segregation, error mapping, SQLx patterns |
| `docs/frontend.md` | Svelte 5 runes, state helpers, routing guards |
| `docs/environment.md` | Host vs container ports, default local credentials |
| `docs/testing.md` | Unit tests, HTTP contract tests, Playwright E2E |
| `docs/workflow.md` | Contributor workflows, verification checklists, git guidelines |
| `docs/code-review.md` | Code review checklist, scope ambiguity handling, HTML report standard |

---

## 2. Inviolable Golden Rules

1. **Strict Layering**: Routes only extract HTTP inputs and invoke services. Services hold business rules. Repositories only execute parameterized SQL. All DTOs reside in `backend/src/entities/`.
2. **Unified API Envelope**: Every endpoint returns `AppResponse<T>` via `.json()` or `.json_data()`. Never return raw ad-hoc JSON.
3. **No Unwraps in Production**: No `.unwrap()` or `.expect()`; use `Result<T, AppError>` and `?`.
4. **Svelte 5 Runes Only**: Strictly use `$props`, `$state`, `$derived`, and `$effect`. No legacy Svelte 3/4 syntax.
5. **Frontend Render Mode (<CSR | SSR | SSG | Hybrid>)**: Follow the chosen rendering mode (CSR: `export const ssr = false;` in root `+layout.ts` with `@sveltejs/adapter-static` and no server routes; SSG: `export const prerender = true;` with `@sveltejs/adapter-static`; SSR/Hybrid: `@sveltejs/adapter-node` and guard browser-only APIs against server execution).
6. **Zero-Egress E2E**: Playwright tests mock all API endpoints, block third-party requests, and run against the frontend dev server only.
7. **Commit Message Style**: When a commit is authorized, use concise natural language. Do NOT use Conventional Commit prefixes (`feat:`, `fix:`). Multiline commit messages with dashed list details are explicitly intended for multi-part changes. This style guidance does not authorize creating a commit.
8. **Append-Only Migrations**: Never modify or reorder migrations that have already run. Always create a new sequential file under `backend/migrations/`.
9. **No `@layer components` for Views**: Never use Tailwind `@layer components` or global `@apply` abstractions for feature- or page-specific styling. Colocate styles directly in Svelte components with utility classes or scoped `<style>` blocks.
10. **Ask and Stay Put**: Ask about unclear decisions. Never create or switch Git branches unless asked.

---

## 3. Verification Checklist

Choose checks based on the files and behavior changed. Run focused checks for the affected area; run the full suite when the change spans areas or focused checks do not give enough coverage. Report the commands run and their results, and distinguish failures caused by the change from unrelated or baseline failures. An uncommitted working tree is a valid handoff when the changes are reviewable and unrelated user changes are preserved.
Commit only when the user has authorized it.

| Area | Commands |
| :--- | :--- |
| Backend (`backend/`) | `cargo fmt --check`, `cargo test`, `cargo clippy --all-targets --all-features --locked -- -D warnings` |
| Frontend (`frontend/`) | `bun run check`, `bun run lint`, `bun run test:unit`, `bun run test:e2e` |
