import type { Page, Route } from '@playwright/test';

export type ApiMock = (route: Route) => Promise<void>;

/**
 * Zero-egress guard. Intercepts EVERY request the page makes:
 * - `/api/**` on any origin: served by a matching mock, otherwise recorded and aborted.
 * - other requests to the app's own origin (HTML, JS, CSS, assets): passed through.
 * - anything else (fonts, CDNs, analytics, icon APIs): recorded as egress and aborted.
 */
export async function installApiMocks(page: Page, mocks: Record<string, ApiMock>) {
	const unexpectedRequests: string[] = [];
	const egressRequests: string[] = [];
	let appOrigin: string | null = null;

	await page.route('**/*', async (route) => {
		const request = route.request();
		const url = new URL(request.url());
		appOrigin ??= request.isNavigationRequest() ? url.origin : null;

		if (url.pathname.startsWith('/api/')) {
			const key = `${request.method()} ${url.pathname}`;
			const mock = mocks[key];
			if (mock) {
				await mock(route);
				return;
			}
			unexpectedRequests.push(key);
			await route.abort('failed');
			return;
		}

		if (url.origin === appOrigin || url.protocol === 'data:' || url.protocol === 'blob:') {
			await route.continue();
			return;
		}

		egressRequests.push(`${request.method()} ${url.origin}${url.pathname}`);
		await route.abort('blockedbyclient');
	});

	return {
		assertNoUnexpectedRequests() {
			const problems = [
				unexpectedRequests.length > 0
					? `Unexpected API requests: ${unexpectedRequests.join(', ')}`
					: null,
				egressRequests.length > 0 ? `Third-party egress: ${egressRequests.join(', ')}` : null
			].filter((problem): problem is string => problem !== null);
			if (problems.length > 0) {
				throw new Error(problems.join('; '));
			}
		}
	};
}
