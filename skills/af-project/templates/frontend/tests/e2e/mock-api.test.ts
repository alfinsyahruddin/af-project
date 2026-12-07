import { expect, test } from '@playwright/test';
import { installApiMocks } from './mock-api.js';

test('home page renders without any network egress', async ({ page }) => {
	const api = await installApiMocks(page, {});

	await page.goto('/');
	await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
	await page.getByRole('button', { name: 'Test Toast' }).click();
	await expect(page.getByRole('status')).toContainText('Notification triggered!');

	api.assertNoUnexpectedRequests();
});

test('reports an unexpected background API request', async ({ page }) => {
	const api = await installApiMocks(page, {});

	await page.goto('/');
	await page.evaluate(async () => {
		try {
			await fetch('/api/background-poll');
		} catch {
			// The mock guard aborts unknown API requests by design.
		}
	});

	expect(() => api.assertNoUnexpectedRequests()).toThrow(
		'Unexpected API requests: GET /api/background-poll'
	);
});

test('reports third-party egress', async ({ page }) => {
	const api = await installApiMocks(page, {});

	await page.goto('/');
	await page.evaluate(async () => {
		try {
			await fetch('https://cdn.example.com/font.woff2');
		} catch {
			// The guard blocks third-party requests by design.
		}
	});

	expect(() => api.assertNoUnexpectedRequests()).toThrow(
		'Third-party egress: GET https://cdn.example.com/font.woff2'
	);
});
