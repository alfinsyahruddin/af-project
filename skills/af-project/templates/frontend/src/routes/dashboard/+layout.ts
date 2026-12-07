import { redirect } from '@sveltejs/kit';

export const load = () => {
	const token = typeof window !== 'undefined' ? localStorage.getItem('auth_token') : null;
	if (!token) {
		// `redirect` throws by itself (SvelteKit 2+).
		redirect(302, '/login');
	}
};
