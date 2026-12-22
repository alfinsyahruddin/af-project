import { redirect } from '@sveltejs/kit';
import type { LayoutLoad } from './$types';

// Assumes CSR (`ssr = false` on this layout or root). For SSR routes, verify an HttpOnly cookie in `+layout.server.ts` instead.
export const load: LayoutLoad = () => {
	const token = typeof window !== 'undefined' ? localStorage.getItem('auth_token') : null;
	if (!token) {
		// `redirect` throws by itself (SvelteKit 2+).
		redirect(302, '/login');
	}
};
