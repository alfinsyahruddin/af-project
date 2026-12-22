# Frontend Foundations

Use the starter files as the source of truth for the centralized API client, CSS tokens, shell layout, and SvelteKit/Vite configuration. This reference explains the mandatory rendering-mode selection and integration decisions without repeating those implementations.

## Rendering mode selection

> [!IMPORTANT]
> **ALWAYS ask the user** whether they want the frontend to be **CSR**, **SSR**, **SSG (Prerendered)**, or **Hybrid** before scaffolding or designing a web frontend. Do **not** assume a default silently.
> Whenever asking, you MUST:
> 1. **Ask explicitly** which rendering mode the user wants (CSR, SSR, SSG, Hybrid, or another target if applicable).
> 2. **Suggest the most suitable mode** for the project and explain *why* based on its purpose (SEO needs, auth model, interactivity, hosting/infra).
> 3. **Present the pros and cons** of each option so the user can make an informed choice.

| Mode | SvelteKit Config & Adapter | Most Suitable For | Pros | Cons |
| :--- | :--- | :--- | :--- | :--- |
| **CSR (Single-Page App)** | `ssr = false`, `prerender = false` in root `+layout.ts`; `@sveltejs/adapter-static` (`fallback: 'index.html'`) | Authenticated dashboards, internal tools, trading/admin consoles, apps behind a login paired with a Rust/Actix API | Simple static hosting (Nginx/CDN); zero Node.js server runtime; clear frontend/backend separation; no SSR hydration mismatches | Poor SEO for unauthenticated public pages; slower First Contentful Paint on cold loads; client-visible `PUBLIC_` config only |
| **SSR (Server-Side Rendering)** | `ssr = true` (default); `@sveltejs/adapter-node` (or target server adapter); `+page.server.ts` / `+server.ts` allowed | Public SEO-critical apps with dynamic/per-request data, social sharing meta tags (Open Graph), or BFF cookie/session handling | Strong SEO & link previews; fast initial HTML paint; server-only secrets/tokens stay off the client in `+page.server.ts` / `+server.ts` | Requires a running Node/Bun server container; higher server CPU/memory usage; must avoid unguarded `window`/`localStorage` access during SSR |
| **SSG (Prerendered Static)** | `prerender = true` in root `+layout.ts`; `@sveltejs/adapter-static` | Marketing sites, documentation, blogs, portfolios, and content that changes only on rebuild | Instant TTFB from CDN/Nginx; strong SEO; zero server runtime overhead or attack surface | Not suitable for per-user or real-time dynamic HTML without client fetching; requires rebuild/redeploy to update static content |
| **Hybrid (Per-Route Mixed)** | Server adapter (`@sveltejs/adapter-node`) with per-route `prerender = true` / `ssr = true` / `ssr = false` | Products combining public SEO landing/docs pages with a rich authenticated app or dashboard (e.g., `/` prerendered, `/dashboard` CSR) | Best of both worlds: fast SEO on public pages and pure client interactivity in app views | More complex mental model and routing rules; still requires a server runtime if any route uses dynamic SSR |

### Recommendation Guide

- **Suggest CSR** when building an authenticated web app, dashboard, SaaS workspace, or tool backed by a standalone Rust/Actix API where search indexing is unnecessary.
- **Suggest SSR** when public pages depend on dynamic database content for SEO, dynamic Open Graph previews, or when the frontend acts as a Backend-for-Frontend (BFF) holding `HttpOnly` session cookies/API keys.
- **Suggest SSG** when the site is mostly static content (landing page, docs, blog) with no per-request server HTML needs.
- **Suggest Hybrid** when the project needs both SEO-indexed public pages (marketing/catalog) and an interactive authenticated workspace.

## API transport

All network calls go through [`src/lib/api.ts`](../../templates/frontend/src/lib/api.ts) and its `request<T>()` function. Keep transport concerns there: JSON headers, bearer token attachment, response-envelope parsing, typed `ApiError`s, and one deduplicated refresh attempt after `401`. UI components call domain API modules and should not call `fetch()` directly.

Set `PUBLIC_API_BASE_URL` for the target environment. The template fallback is intended for local development. Auth state and refresh policy are optional product choices; when auth is not used, remove refresh behavior together with its storage assumptions. In **SSR** or **Hybrid** mode, avoid accessing `localStorage` on the server (guard with `typeof window !== 'undefined'` or `browser` from `$app/environment`), and pass SvelteKit's `fetch` inside universal `load()` functions or move sensitive token/cookie calls into `+page.server.ts`.

## App shell, rendering config, and styling

- [`templates/frontend/`](../../templates/frontend/) provides the **CSR starter baseline**: [`+layout.ts`](../../templates/frontend/src/routes/+layout.ts) sets `export const ssr = false;` and `export const prerender = false;` with `@sveltejs/adapter-static`.
- For **SSG**, set `export const prerender = true;` in root `+layout.ts` and keep `@sveltejs/adapter-static`. Never add dynamic runtime `+server.ts` routes.
- For **SSR** or **Hybrid**, omit global `ssr = false`, switch `vite.config.ts` to a server adapter (e.g. `@sveltejs/adapter-node`), and in **Hybrid** mode set per-route flags (such as `export const prerender = true;` on public pages and `export const ssr = false;` on `src/routes/dashboard/+layout.ts`). Guard browser-only globals (`window`, `document`, `localStorage`) with `browser` from `$app/environment` or `onMount`.
- [`+layout.svelte`](../../templates/frontend/src/routes/+layout.svelte) imports the global stylesheet, renders the route snippet, and mounts the shared toast viewport.
- [`app.html`](../../templates/frontend/src/app.html) is the document shell. Its inline script applies the saved (or system) theme before first paint, so there is no light flash and `ThemeToggle` matches the rendered theme. Keep app-specific metadata and shell attributes here. It links [`static/favicon.svg`](../../templates/frontend/static/favicon.svg), a placeholder for the project's icon; keep a file at the linked path, because prerendering (SSG and Hybrid) fails on a missing one.
- [`app.css`](../../templates/frontend/src/app.css) owns Tailwind CSS v4 setup, dark-mode variant, theme tokens, semantic color variables, and global resets. Put feature styling in component utility classes or scoped styles; avoid global feature abstractions and `@layer components`.

### Rendering Mode Configuration Examples

- **SSG (`src/routes/+layout.ts`)**:
  ```ts
  export const prerender = true;
  ```
- **SSR or Hybrid (`vite.config.ts`)**: replace `@sveltejs/adapter-static` in [`templates/frontend/vite.config.ts`](../../templates/frontend/vite.config.ts) with a server adapter:
  ```ts
  import adapter from '@sveltejs/adapter-node';
  // ...
  sveltekit({
  	preprocess: vitePreprocess(),
  	compilerOptions: {
  		runes: ({ filename }) =>
  			filename.split(/[/\\]/).includes('node_modules') ? undefined : true
  	},
  	adapter: adapter()
  })
  ```
- **Hybrid per-route overrides**: keep root SSR enabled, prerender static marketing routes (`src/routes/+page.ts`), and disable SSR on client-only authenticated workspaces (`src/routes/dashboard/+layout.ts`):
  ```ts
  // src/routes/+page.ts
  export const prerender = true;

  // src/routes/dashboard/+layout.ts
  export const ssr = false;
  ```
- **SSR / Hybrid `Dockerfile` runner stage**: replace the Nginx stage in [`templates/frontend/Dockerfile`](../../templates/frontend/Dockerfile) with a Node/Bun runtime serving the built app (`build/index.js`):
  ```dockerfile
  FROM oven/bun:1.5.0-alpine AS runner
  WORKDIR /app
  COPY --from=builder /app/build ./build
  COPY --from=builder /app/package.json ./
  EXPOSE 3000
  ENV PORT=3000
  CMD ["bun", "run", "build/index.js"]
  ```

## Build and test configuration

The authoritative setup is in [`vite.config.ts`](../../templates/frontend/vite.config.ts), [`tsconfig.json`](../../templates/frontend/tsconfig.json), [`vitest.config.ts`](../../templates/frontend/vitest.config.ts), [`playwright.config.ts`](../../templates/frontend/playwright.config.ts), [`eslint.config.js`](../../templates/frontend/eslint.config.js), and [`prettier.config.js`](../../templates/frontend/prettier.config.js). Icons come from `unplugin-icons` (`import IconSun from '~icons/lucide/sun'`), configured in `vite.config.ts` and typed via `unplugin-icons/types/svelte` in `tsconfig.json`. The matching scripts and dependency versions live in [`package.json`](../../templates/frontend/package.json).

### TypeScript 7 alongside the TypeScript 6 API

`typescript-eslint` does not support TypeScript 7 yet, so `package.json` installs both compilers side by side, following the TypeScript team's recipe:

| Dependency | Installs | Used by |
| :--- | :--- | :--- |
| `"@typescript/native": "npm:typescript@^7.x"` | TypeScript 7 (native compiler, `tsc`) | `bun run check`: all type errors in `.ts` and `.svelte` files |
| `"typescript": "npm:@typescript/typescript6@^6.x"` | TypeScript 6 JavaScript API (`tsc6`) | `typescript-eslint` (type-aware lint) and `svelte-kit sync` |

- `check` and `check:watch` must pass `--tsgo` to `svelte-check`. Without it they silently type-check with TypeScript 6. The output must start with `experimental TypeScript 7 support, with TypeScript 7.x (@typescript/native)`; `svelte-check` still labels this support experimental.
- TypeScript 7 reads `.svelte` files through `@sveltejs/ts-content-mapper`, registered under `contentMappers` in `tsconfig.json`. Running `tsc` directly also needs `--runExternalCode`.
- Route modules are not typed implicitly: annotate `load` and other exports in `+page.ts`, `+layout.ts`, `+server.ts`, and hooks with the types from `./$types` (for example `export const load: LayoutLoad = ...`).
- `vite build` and Vitest strip types without checking them, so `bun run check` is the only type gate.
- `check` needs Node.js 20.16 or newer on `PATH`. Under Bun's `node` fallback the content mapper fails, so add Node to Bun-only images (such as `oven/bun`) before type-checking in CI. The template `Dockerfile` only builds and is unaffected.
- Do not replace either alias with a plain `typescript` version. Collapse them into one `typescript@^7` only after `typescript-eslint` lists TypeScript 7 in its peer range.

When adapting these files, preserve the `#lib/*` import mapping and `.js` extensions on TypeScript imports. Keep Vitest on jsdom (run under Node with `vitest run`) and Playwright pointed at the frontend dev server only. Playwright must block service workers, mock every API request, and block third-party requests; see [the E2E feature guidance](feature.md#7-zero-egress-playwright-e2e-test-testse2esettingstestts).

## Adding a foundation module

1. Copy the required files from [`templates/frontend/`](../../templates/frontend/).
2. Align package scripts, imports, and configuration paths with the copied files.
3. Keep API types aligned with backend DTOs and add focused unit tests for parsing, auth refresh, and error behavior that the project uses.
4. Add an E2E mock for every endpoint the page needs before navigation. Unknown requests must be recorded, aborted, and asserted after the journey so background polling cannot go unnoticed.
