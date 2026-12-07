import { ApiError, handleAuthFailure, request } from '#lib/api.js';
import type { UserSession } from '#lib/types.js';

class AuthState {
	user = $state<UserSession | null>(null);
	isAuthenticated = $derived(this.user !== null);
	isLoading = $state(true);
	/** Set when the session could not be verified for a non-auth reason (offline, 5xx). */
	error = $state<string | null>(null);

	init() {
		const token = typeof window !== 'undefined' ? localStorage.getItem('auth_token') : null;
		if (token) {
			void this.fetchCurrentUser();
		} else {
			this.isLoading = false;
		}
	}

	async fetchCurrentUser() {
		this.isLoading = true;
		this.error = null;
		try {
			this.user = await request<UserSession>('/api/users/me');
		} catch (error) {
			// Only a rejected session logs out; a network blip or 5xx keeps the tokens.
			if (error instanceof ApiError && (error.status === 401 || error.status === 403)) {
				this.user = null;
				handleAuthFailure();
			} else {
				this.error = error instanceof Error ? error.message : 'Unable to verify session';
			}
		} finally {
			this.isLoading = false;
		}
	}

	setSession(token: string, refreshToken: string, user: UserSession) {
		localStorage.setItem('auth_token', token);
		localStorage.setItem('refresh_token', refreshToken);
		this.user = user;
	}

	logout() {
		this.user = null;
		handleAuthFailure();
	}
}

export const authState = new AuthState();
