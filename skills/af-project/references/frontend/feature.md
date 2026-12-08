# Frontend Vertical Slice Feature

This reference implementation demonstrates how to build a complete vertical slice through every frontend layer: Domain Types, API Client, Reactive State Module, Svelte 5 UI Component, Page Route, Unit Test, and Mocked E2E Browser Journey.

It matches the backend [`app_settings` vertical slice](../backend/feature.md).

---

## 1. Domain Types (`src/lib/types/settings.ts`)

Define strongly typed frontend interfaces matching the backend API contracts:

```ts
export interface AppSettings {
	maintenance_mode: boolean;
	system_announcement: string | null;
}

export interface UpdateAppSettingsInput {
	maintenance_mode: boolean;
	system_announcement: string | null;
}
```

---

## 2. API Client Methods (`src/lib/api/settings.ts`)

Encapsulate HTTP requests through the centralized transport in [`src/lib/api.ts`](foundations.md#api-transport):

```ts
import { request } from '#lib/api.js';
import type { AppSettings, UpdateAppSettingsInput } from '#lib/types/settings.js';

export async function fetchSettings(
	fetchFn: typeof fetch = fetch,
	token?: string
): Promise<AppSettings> {
	return request<AppSettings>('/api/settings', undefined, token, true, fetchFn);
}

export async function updateSettings(input: UpdateAppSettingsInput): Promise<AppSettings> {
	return request<AppSettings>('/api/settings', {
		method: 'PATCH',
		body: JSON.stringify(input)
	});
}
```

---

## 3. Reactive State Module (`src/lib/helpers/settings.svelte.ts`)

Manage domain state, loading indicators, and error tracking using Svelte 5 runes and toast notifications. Load and save failures are tracked separately: a failed save must never replace the form (and the user's unsaved input) with an error screen:

```ts
import { fetchSettings, updateSettings } from '#lib/api/settings.js';
import { toast } from '#lib/helpers/toast.svelte.js';
import type { AppSettings, UpdateAppSettingsInput } from '#lib/types/settings.js';

class SettingsState {
	data = $state<AppSettings>({
		maintenance_mode: false,
		system_announcement: null
	});
	isLoading = $state(false);
	isSaving = $state(false);
	/** Blocks the page: there is no data to edit. */
	loadError = $state<string | null>(null);
	/** Shown inline above the form: the user's edits stay on screen. */
	saveError = $state<string | null>(null);

	async load() {
		this.isLoading = true;
		this.loadError = null;
		try {
			this.data = await fetchSettings();
		} catch (err: unknown) {
			this.loadError = err instanceof Error ? err.message : 'Failed to load settings';
			toast.error(this.loadError);
		} finally {
			this.isLoading = false;
		}
	}

	async save(input: UpdateAppSettingsInput) {
		this.isSaving = true;
		this.saveError = null;
		try {
			this.data = await updateSettings(input);
			toast.success('Settings updated successfully');
			return true;
		} catch (err: unknown) {
			this.saveError = err instanceof Error ? err.message : 'Failed to update settings';
			toast.error(this.saveError);
			return false;
		} finally {
			this.isSaving = false;
		}
	}
}

export const settingsState = new SettingsState();
```

---

## 4. UI Component (`src/lib/components/SettingsCard.svelte`)

Implement the UI with Svelte 5 runes (`$props`, `$state`, `$derived`, `onclick`), scoped Tailwind utility styling, and accessibility attributes:

```svelte
<script lang="ts">
	import IconCheck from '~icons/lucide/check';
	import IconLoaderCircle from '~icons/lucide/loader-circle';
	import IconSettings from '~icons/lucide/settings';
	import type { AppSettings, UpdateAppSettingsInput } from '#lib/types/settings.js';

	interface Props {
		settings: AppSettings;
		isSaving?: boolean;
		onSave: (updated: UpdateAppSettingsInput) => void;
	}

	let { settings, isSaving = false, onSave }: Props = $props();

	let maintenanceMode = $state(false);
	let systemAnnouncement = $state('');

	$effect(() => {
		maintenanceMode = settings.maintenance_mode;
		systemAnnouncement = settings.system_announcement ?? '';
	});

	const hasChanges = $derived(
		maintenanceMode !== settings.maintenance_mode ||
			(systemAnnouncement || null) !== settings.system_announcement
	);

	function handleSubmit(e: SubmitEvent) {
		e.preventDefault();
		onSave({
			maintenance_mode: maintenanceMode,
			system_announcement: systemAnnouncement.trim() ? systemAnnouncement.trim() : null
		});
	}
</script>

<div class="rounded-xl border border-(--border) bg-(--bg-card) p-6 shadow-xs">
	<div class="mb-6 flex items-center gap-3">
		<div
			class="flex size-10 items-center justify-center rounded-lg bg-(--color-accent)/10 text-(--color-accent)"
		>
			<IconSettings width="22" height="22" aria-hidden="true" />
		</div>
		<div>
			<h2 class="text-lg font-semibold text-(--fg)">System Settings</h2>
			<p class="text-sm text-(--fg-muted)">
				Manage platform maintenance mode and broadcast announcements.
			</p>
		</div>
	</div>

	<form onsubmit={handleSubmit} class="space-y-5">
		<!-- Maintenance Toggle -->
		<div class="flex items-center justify-between rounded-lg border border-(--border) p-4">
			<div>
				<span class="block font-medium text-(--fg)">Maintenance Mode</span>
				<span class="block text-sm text-(--fg-muted)">
					Block non-admin users from accessing platform APIs
				</span>
			</div>
			<label class="relative inline-flex cursor-pointer items-center">
				<input
					type="checkbox"
					bind:checked={maintenanceMode}
					class="peer sr-only"
					data-testid="maintenance-toggle"
				/>
				<div
					class="peer h-6 w-11 rounded-full bg-(--border) transition-colors peer-checked:bg-(--color-accent) peer-focus:ring-2 peer-focus:ring-(--color-accent)/20 after:absolute after:top-0.5 after:left-[2px] after:size-5 after:rounded-full after:bg-white after:transition-all after:content-[''] peer-checked:after:translate-x-full"
				></div>
			</label>
		</div>

		<!-- Announcement Textarea -->
		<div>
			<label for="announcement" class="mb-1.5 block text-sm font-medium text-(--fg)">
				System Announcement
			</label>
			<textarea
				id="announcement"
				rows="3"
				bind:value={systemAnnouncement}
				placeholder="Enter public broadcast message..."
				data-testid="announcement-input"
				class="w-full rounded-lg border border-(--border) bg-(--bg) p-3 text-sm text-(--fg) placeholder:text-(--fg-muted) focus:border-(--color-accent) focus:outline-hidden"
			></textarea>
		</div>

		<!-- Action Footer -->
		<div class="flex justify-end pt-2">
			<button
				type="submit"
				disabled={!hasChanges || isSaving}
				data-testid="save-settings-btn"
				class="inline-flex items-center gap-2 rounded-lg bg-(--color-accent) px-5 py-2.5 text-sm font-medium text-white transition-opacity hover:opacity-90 disabled:cursor-not-allowed disabled:opacity-50"
			>
				{#if isSaving}
					<IconLoaderCircle class="animate-spin" width="16" height="16" aria-hidden="true" />
					Saving...
				{:else}
					<IconCheck width="16" height="16" aria-hidden="true" />
					Save Settings
				{/if}
			</button>
		</div>
	</form>
</div>
```

---

## 5. Route Page (`src/routes/settings/+page.svelte`)

Mount the feature in a route page. In **CSR** (or a **Hybrid** route with `ssr = false`), trigger the initial load in `onMount`:

```svelte
<script lang="ts">
	import { onMount } from 'svelte';
	import SettingsCard from '#lib/components/SettingsCard.svelte';
	import { settingsState } from '#lib/helpers/settings.svelte.js';
	import type { UpdateAppSettingsInput } from '#lib/types/settings.js';

	onMount(() => {
		void settingsState.load();
	});
</script>

<svelte:head>
	<title>System Settings | App</title>
</svelte:head>

<main class="mx-auto max-w-3xl px-4 py-8">
	{#if settingsState.isLoading}
		<div class="flex justify-center p-12 text-(--fg-muted)" data-testid="settings-loading">
			Loading system settings...
		</div>
	{:else if settingsState.loadError}
		<div
			role="alert"
			class="rounded-lg border border-red-500/20 bg-red-500/10 p-4 text-sm text-red-500"
		>
			{settingsState.loadError}
		</div>
	{:else}
		{#if settingsState.saveError}
			<p role="alert" class="mb-4 text-sm text-red-500" data-testid="settings-save-error">
				{settingsState.saveError}
			</p>
		{/if}
		<SettingsCard
			settings={settingsState.data}
			isSaving={settingsState.isSaving}
			onSave={(updated: UpdateAppSettingsInput) => void settingsState.save(updated)}
		/>
	{/if}
</main>
```

### SSR / Hybrid Server Load Variant (`src/routes/settings/+page.server.ts`)

When the project uses **SSR** (or an SSR-enabled route in **Hybrid** mode), load initial data on the server using SvelteKit's `fetch` and forward the session cookie/token so the HTML renders with data immediately:

```ts
// src/routes/settings/+page.server.ts
import { fetchSettings } from '#lib/api/settings.js';
import type { PageServerLoad } from './$types';

export const load: PageServerLoad = async ({ fetch, cookies }) => {
	const token = cookies.get('auth_token');
	const settings = await fetchSettings(fetch, token);
	return { settings };
};
```

Then pass `data.settings` directly via `$props()` (avoiding module-level singleton mutations during SSR) and refresh server data with `invalidateAll()` after saving:

```svelte
<script lang="ts">
	import { invalidateAll } from '$app/navigation';
	import SettingsCard from '#lib/components/SettingsCard.svelte';
	import { settingsState } from '#lib/helpers/settings.svelte.js';
	import type { UpdateAppSettingsInput } from '#lib/types/settings.js';
	import type { PageData } from './$types';

	let { data }: { data: PageData } = $props();

	async function handleSave(updated: UpdateAppSettingsInput) {
		if (await settingsState.save(updated)) {
			await invalidateAll();
		}
	}
</script>

<SettingsCard
	settings={data.settings}
	isSaving={settingsState.isSaving}
	onSave={(updated: UpdateAppSettingsInput) => void handleSave(updated)}
/>
```

---

## 6. Vitest Component Unit Test (`tests/unit/SettingsCard.test.ts`)

Test component rendering, reactive property binding, and save callbacks:

```ts
import { render, screen, fireEvent } from '@testing-library/svelte';
import { describe, it, expect, vi } from 'vitest';
import SettingsCard from '#lib/components/SettingsCard.svelte';

describe('SettingsCard Component', () => {
	it('renders with initial values and disables save button when unchanged', () => {
		render(SettingsCard, {
			props: {
				settings: { maintenance_mode: false, system_announcement: 'Hello' },
				onSave: vi.fn()
			}
		});

		const toggle = screen.getByTestId<HTMLInputElement>('maintenance-toggle');
		const input = screen.getByTestId<HTMLTextAreaElement>('announcement-input');
		const saveBtn = screen.getByTestId<HTMLButtonElement>('save-settings-btn');

		expect(toggle.checked).toBe(false);
		expect(input.value).toBe('Hello');
		expect(saveBtn.disabled).toBe(true);
	});

	it('enables save button and fires onSave with modified values', async () => {
		const onSave = vi.fn();
		render(SettingsCard, {
			props: {
				settings: { maintenance_mode: false, system_announcement: null },
				onSave
			}
		});

		const toggle = screen.getByTestId('maintenance-toggle');
		await fireEvent.click(toggle);

		const saveBtn = screen.getByTestId<HTMLButtonElement>('save-settings-btn');
		expect(saveBtn.disabled).toBe(false);

		await fireEvent.click(saveBtn);
		expect(onSave).toHaveBeenCalledWith({
			maintenance_mode: true,
			system_announcement: null
		});
	});
});
```

---

## 7. Zero-Egress Playwright E2E Test (`tests/e2e/settings.test.ts`)

Playwright tests exercise user journeys against the frontend dev server. Every backend API interaction must be strictly intercepted and mocked. Tests must pass reliably without running a live API, PostgreSQL, or Redis instance.

### Network Boundary Invariants

| Practice | Strictly Required (DO) | Invariant Violation (DON'T) |
| :--- | :--- | :--- |
| **API Interception** | Route every request (`**/*`) before `page.goto`: mock `/api/**`, pass through the app's own origin, block and record everything else. | **Never** let requests hit a real backend or a third party (fonts, CDNs, icon APIs, analytics). |
| **Unmocked Endpoints** | Record and abort the request, then assert the guard after the journey so background calls fail the test. | **Never** return generic fallback 200 `{}` envelopes to mask unmocked paths. |
| **DOM Selectors** | Use accessible queries (`getByRole`, `getByTestId`, `getByText`). | **Never** use brittle class or tag selectors (e.g. `div.container > button:nth-child(2)`). |
| **Assertions & Timing** | Use auto-waiting web assertions (`await expect(...).toBeVisible()`). | **Never** use arbitrary hardcoded sleep timers (`page.waitForTimeout(2000)`). |
| **Service Workers** | Block service workers in config (`serviceWorkers: 'block'`). | **Never** allow service workers to bypass Playwright route interception. |

### Starter Configuration and API Guard

Use [`playwright.config.ts`](../../templates/frontend/playwright.config.ts) for the dev-server-only setup and service-worker blocking. Install the reusable [`mock-api.ts`](../../templates/frontend/tests/e2e/mock-api.ts) guard before navigation, then call `assertNoUnexpectedRequests()` after the journey. Unknown `/api/**` calls and any third-party request are recorded and aborted, so background polling or hidden egress is reported even when the page handles the failed fetch. Icons are compiled in at build time (`unplugin-icons`), so rendering never needs the network.

The isolated [`mock-api.test.ts`](../../templates/frontend/tests/e2e/mock-api.test.ts) renders the home page with zero egress, then deliberately issues an unexpected API request and a third-party request and verifies that the guard reports both. Extend this pattern with endpoint fixtures for each product journey; mock known method/path pairs and never use a permissive fallback.

### Execution Command
```sh
bun run test:e2e
```
