# Code Review Guidelines & Checklist

Use this procedure whenever reviewing a pull request, commit, branch comparison, or local patch in an AF-Project.

---

## 1. Scope, Language & Boundary

### 1.1 Review Scope

| Review Type | Command | When to Use |
| :--- | :--- | :--- |
| **Between branches** | `git diff <base-branch>...<head-branch>` | Feature branch, PR, or branch comparison (e.g. `origin/main...feature/user-auth`) |
| **Single commit** | `git show <commit-sha>` or `git diff <commit-sha>^!` | A specific commit, or the latest one (`HEAD^!`) |
| **Uncommitted changes** | `git diff HEAD` (staged only: `git diff --cached`) | Local working directory modifications |

> [!IMPORTANT]
> **Never assume the scope.** If the request does not name a commit or comparison (*"review my code"*), ask which one: the latest commit, a specific SHA, a branch comparison, or uncommitted changes.

### 1.2 Report Language

> [!IMPORTANT]
> **ALWAYS ask whether the HTML report should be in English or Indonesia (Indonesian)** unless the user already said. Never default to either. If the scope is also unclear, ask both in one question.

All narrative content in the report follows the chosen language:

| Content | English | Indonesian |
| :--- | :--- | :--- |
| Verdict badge | `CHANGES REQUIRED` / `APPROVED` | `PERUBAHAN DIPERLUKAN` / `DISETUJUI` |
| Finding title (example) | `Unwrap Used in Production Service` | `Unwrap Digunakan pada Layanan Produksi` |
| Rationale labels | `Reason` / `Impact` | `Alasan` / `Dampak` |
| AI prompt | `Remove findings number...` | `Hapus temuan nomor...` |

Section headings, executive summary, and suggested-fix notes follow it too.

### 1.3 Diff-Only Boundary
- **Review only added and modified lines.** Never flag untouched, pre-existing code.
- Where a changed line interfaces with existing code, keep recommendations to the safety, correctness, and architecture conformance of the change itself.

---

## 2. Review Priorities

### 2.1 Preserve Business Flow
- Do not alter business flows or user journeys.
- Fixes target code quality, performance, architecture conformance, stability, and security, and must be drop-in replacements that keep the intended behavior.

### 2.2 Standards by Stack

Check changed lines against the [golden rules](../SKILL.md#golden-rules), then the list for the stacks in the diff. The linked guide defines each rule.

#### Backend ([Code Patterns](backend/code-patterns.md))
- No `.unwrap()` / `.expect()`; errors use `Result<T, AppError>` and `?`.
- Endpoints return `AppResponse<T>`.
- Layer boundaries hold: no SQL or HTTP logic in `entities/`, no validation or response formatting in `repositories/`, thin `routes/`.
- SQL is parameterized; never concatenated.
- CPU-heavy or blocking work runs in `web::block`; shared locks cannot deadlock.
- Migrations are new files; applied ones are untouched.

#### Web ([Code Patterns](frontend/code-patterns.md))
- Svelte 5 runes only.
- The diff matches the rendering mode recorded in `AGENTS.md` / `README.md`.
- API calls go through `src/lib/api.ts`; theme tokens stay in `src/app.css`.
- Playwright tests make no live requests.
- No `@layer components` or global `@apply` for feature styling.

#### Desktop ([Code Patterns](desktop/code-patterns.md))
- Crate dependencies follow the permitted/forbidden matrix.
- No disk or network I/O on the UI thread; mutations stay on the UI executor.
- No floating point in domain arithmetic; counters and money math are checked.
- Persistence keeps the atomic `.tmp` → `.recovery` → rename sequence.
- Toolchain, `gpui-kit`, and `Cargo.lock` change together.

#### Apple ([Code Patterns](apple/code-patterns.md))
- No `!` / `as!`; no `@unchecked Sendable` used to silence the compiler.
- MV only; files are placed correctly, one type per file.
- Server response types are `nonisolated` and `Sendable`.
- No network calls outside `Classes/HttpClient/` and `Services/`; tokens go only to the app's own API; headers, queries, and bodies are not logged.
- `#Predicate` stays simple; `profileId` only in multi-profile apps.
- Numbers use `FormatHelpers` and `.monospacedDigit()`; tests use Swift Testing.

#### All Stacks
- No hardcoded secrets (API keys, JWT secrets, database credentials, sensitive URLs).
- No stray debug output (`dbg!()`, `println!()`, `console.log()`, `print()`).
- New public behavior has tests. Run the relevant [verification commands](workflow.md#1-automated-verification-commands).

---

## 3. Severity Levels

| Severity | Color | Definition |
| :--- | :--- | :--- |
| **`CRITICAL`** | Red (`#EF4444`) | Production panic or unwrap, SQL injection, hardcoded credential, broken layer or crate boundary, data loss or corruption, build-breaking error |
| **`HIGH`** | Orange (`#F97316`) | Race condition, blocking I/O on the UI thread, legacy Svelte syntax, render-mode violation, missing error mapping, test making live requests |
| **`MEDIUM`** | Amber (`#F59E0B`) | Missing test coverage, `@layer components` for feature styling, magic numbers, missing validation |
| **`LOW`** | Green (`#22C55E`) | Naming inconsistency, minor formatting, leftover debug output |

---

## 4. Report Artifact

### 4.1 Output Path
Save to `CODE-REVIEW/code-review-<slug>.html` in the project root. Create the folder if needed, and add `CODE-REVIEW/` to `.gitignore` if it is missing, so reports are never committed.

The slug is lowercase alphanumeric; every run of other characters becomes one hyphen:
- Branch `feature/user-auth` → `code-review-feature-user-auth.html`
- Commit `Fix session token expiry (8a3d1f2)` → `code-review-fix-session-token-expiry-8a3d1f2.html`

### 4.2 Template
Render the report from [`templates/code-review-template.html`](../templates/code-review-template.html) in this skill. The template owns the visual design (monochrome light and dark themes, AF-Project mark, SVG icons, no emoji toggles). The requirements below cover the content you fill in.

### 4.3 Header & Summary
- **Scope badge** (`.ref-badge`): the full branch name or target scope (`{{BRANCH_NAME}}`), **never truncated** or ellipsized.
- **Target Scope**: the full diff target.
- **Architecture / Stack**: the detected stack (e.g. `Rust Actix + SvelteKit 3`).
- **Timestamp**: exactly `Sun, 1 Jun 2026 18.30 WIB` (`<Day3>, <D> <Month3> <YYYY> <HH>.<mm> <TZ>`, with a dot between hours and minutes, in local time).
- **Reviewer**: the output of `git config user.name` (`{{REVIEWER_NAME}}`).
- **Verdict badge** with an SVG icon, plus a severity breakdown bar and filter tabs (`All`, `Critical`, `High`, `Medium`, `Low`).

### 4.4 Each Finding
1. **Number**: `#1`, `#2`, `#3` (not `#01`).
2. **Badge line**: `#1` • `CRITICAL` • `Security` • `Rust`.
3. **File path and line numbers**, with a file icon.
4. **Rationale**: *Reason* (direct technical cause) and *Impact* (practical consequence), brief; the Impact panel is colored by severity.
5. **Code viewer**:
   - Always dark, even in light mode, with Prism highlighting.
   - Line numbers in an unselectable column (`user-select: none; pointer-events: none;`).
   - **Current Code (Diff)**: the commit or PR diff, before versus after (`-` and `+` lines). **Never** a diff between the current code and your suggestion.
   - **✨ Suggested Fix**: clean replacement code without diff markers, with a **Copy Code** button.
6. **"Valid" checkbox**: top right above the file path, circled (`border-radius: 50%`), checked by default.

### 4.5 Exclusion Prompt
When any finding is unchecked, an **"AI Prompt (Excluded Findings)"** container floats at the bottom with a circled **"Request Fix"** checkbox (checked by default) to the left of a **Copy Prompt** button:

| "Request Fix" | Generated prompt |
| :--- | :--- |
| Checked | `Remove findings number #1, and fix the remaining findings!` / `Hapus temuan nomor #1, dan perbaiki temuan yang tersisa!` |
| Unchecked | `Remove findings number #1!` / `Hapus temuan nomor #1!` |

---

## 5. Execution Steps

1. **Clarify** the scope and report language (§1).
2. **Collect** the diff for that scope, `git config user.name`, and the timestamp.
3. **Inspect only the diff** (§1.3, §2).
4. **Classify** and rank findings (§3).
5. **Render** the report (§4) and make sure `CODE-REVIEW/` is git-ignored.
6. **Summarize in chat**: scope, reviewer, verdict, counts per severity, the top critical findings with `file:line`, and a clickable link to the report.
