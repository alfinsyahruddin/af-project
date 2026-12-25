# Frontend Architecture & Code Patterns

This guide defines the architectural standards, layer boundaries, and inviolable code rules for building SvelteKit web frontends with Svelte 5 runes.

---

## 1. Architectural Layers & Unidirectional Data Flow

User actions flow through strictly segregated layers in one direction:

```text
┌─────────────────────────────────────────────────────────────────────┐
│                            User Action                              │
└──────────────────────────────────┬──────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────┐
│ Routes (`src/routes/`)                                              │
│ └─ Page layouts, navigation guards, route params (+server in SSR)   │
└──────────────────────────────────┬──────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────┐
│ UI Components (`src/lib/components/`)                               │
│ └─ Svelte 5 Runes ($props, $state, $derived), presentation, inputs  │
└──────────────────────────────────┬──────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────┐
│ Reactive State Modules (`src/lib/helpers/*.svelte.ts`)              │
│ └─ Shared client stores, mutation methods, optimistic updates       │
└──────────────────────────────────┬──────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────┐
│ Centralized API Transport (`src/lib/api.ts`)                        │
│ └─ Typed request wrapper, auto 401 token refresh, error mapping     │
└──────────────────────────────────┬──────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────────┐
│ Backend REST API (Actix-web)                                        │
│ └─ Unified API envelope: AppResponse<T>                             │
└─────────────────────────────────────────────────────────────────────┘
```

### Layer Responsibilities
- **`src/routes/`**: SvelteKit routes (`+layout.svelte`, `+page.svelte`, `+layout.ts`). Server routes and `ssr` / `prerender` flags follow the chosen [rendering mode](foundations.md#configuration-per-mode).
- **`src/lib/components/`**: Reusable Svelte 5 components. Must use modern Runes exclusively (`$props`, `$state`, `$derived`, `$effect`, `onclick`). Focuses on presentation, user events, and scoped styling.
- **`src/lib/helpers/`**: Reactive state modules encapsulated in `.svelte.ts` files, client stores, and pure client utility functions.
- **`src/lib/api.ts`**: The single transport gateway for all HTTP calls. Handles authentication headers, 401 token refresh deduplication, and maps HTTP error statuses to typed `ApiError` instances.
- **`src/lib/api/`**: Domain API calls built on `request<T>()`, one file per domain.
- **`src/lib/types.ts` and `src/lib/types/`**: Shared and per-domain TypeScript contracts, matching backend DTO schemas.

---

## 2. Inviolable Frontend Rules: Do's & Don'ts

### Svelte 5 Runes Cheat Sheet

| Pattern | Legacy Svelte 3/4 (FORBIDDEN) | Modern Svelte 5 Runes (MANDATORY) |
| :--- | :--- | :--- |
| **Component Props** | `export let title = 'Default';` | `let { title = 'Default' }: Props = $props();` |
| **Local State** | `let count = 0;` | `let count = $state(0);` |
| **Computed / Derived** | `$: doubled = count * 2;` | `const doubled = $derived(count * 2);` |
| **Side Effects** | `$: console.log(count);` | `$effect(() => { console.log(count); });` |
| **Event Listeners** | `<button on:click={handleClick}>` | `<button onclick={handleClick}>` |
| **Dynamic Snippets** | `<slot />` or `<slot name="icon" />` | `{#snippet children()}{/snippet}` and `render` |

### Guardrails: Do's & Don'ts

| Area | Strictly Required (DO) | Invariant Violation (DON'T) |
| :--- | :--- | :--- |
| **Reactivity Syntax** | Use Svelte 5 runes (`$props`, `$state`, `$derived`). | **Never** generate legacy Svelte 3/4 syntax (`export let`, `$:`, `on:click`). |
| **Render Mode** | [Ask first](foundations.md#rendering-mode-selection), then enforce the chosen mode. | **Never** mix server routes into CSR/SSG apps, or call unguarded `window`/`localStorage` during SSR. |
| **Component Styling** | Colocate utility classes in components or scoped `<style>`. | **Never** use `@layer components` or global `@apply` for feature styling. |
| **API Transport** | Call backend endpoints via centralized `request<T>()`. | **Never** invoke raw `fetch()` directly in UI components. |
| **E2E Testing** | Intercept 100% of network calls with Playwright mock fixtures. | **Never** allow E2E tests to egress to a live backend API. |
| **Package Manager** | Use `bun` for script running and package installation. | **Never** run `npm`, `yarn`, or `pnpm`. |
| **Library Imports** | Declare `#lib/*` in `package.json`; use `.js` extensions for TypeScript modules and `.svelte` for components. | **Never** rely on the removed `$lib` alias or extensionless library imports. |

### UI Component Reference Implementation (`src/lib/components/ToastViewport.svelte`)

See [`ToastViewport.svelte`](../../templates/frontend/src/lib/components/ToastViewport.svelte) for a reference implementation demonstrating reactive module state integration, keyed `{#each}` loops, enter/exit transitions (`fly`), Lucide vector iconography, and semantic theme styling.
