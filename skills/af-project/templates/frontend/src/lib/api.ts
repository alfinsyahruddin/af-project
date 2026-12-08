import type { ApiEnvelope, AuthTokens } from '#lib/types.js';

const BASE_URL =
	(import.meta.env.PUBLIC_API_BASE_URL as string | undefined) || 'http://127.0.0.1:8000';
const AUTH_PATHS = new Set(['/api/users/login', '/api/users/refresh']);

export class ApiError extends Error {
	constructor(
		message: string,
		public readonly status: number
	) {
		super(message);
		this.name = 'ApiError';
	}
}

let refreshPromise: Promise<string | null> | null = null;

export function handleAuthFailure(): void {
	if (typeof window === 'undefined') return;
	localStorage.removeItem('auth_token');
	localStorage.removeItem('refresh_token');
	if (!window.location.pathname.startsWith('/login')) {
		window.location.href = '/login';
	}
}

export function attemptTokenRefresh(fetchFn: typeof fetch = fetch): Promise<string | null> {
	// Concurrent 401s share one in-flight refresh instead of racing rotations.
	if (refreshPromise) return refreshPromise;

	const refreshToken = typeof window !== 'undefined' ? localStorage.getItem('refresh_token') : null;
	if (!refreshToken) {
		handleAuthFailure();
		return Promise.resolve(null);
	}

	refreshPromise = (async () => {
		try {
			const res = await fetchFn(`${BASE_URL}/api/users/refresh`, {
				method: 'POST',
				headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
				body: JSON.stringify({ refresh_token: refreshToken })
			});

			const envelope = (await res.json()) as ApiEnvelope<AuthTokens>;
			if (!res.ok || envelope.status >= 400 || !envelope.data) {
				handleAuthFailure();
				return null;
			}

			localStorage.setItem('auth_token', envelope.data.access_token);
			localStorage.setItem('refresh_token', envelope.data.refresh_token);
			return envelope.data.access_token;
		} catch {
			handleAuthFailure();
			return null;
		} finally {
			refreshPromise = null;
		}
	})();

	return refreshPromise;
}

function buildHeaders(
	init: RequestInit | undefined,
	authToken: string | null | undefined
): Headers {
	// `new Headers(...)` accepts every HeadersInit shape (object, array, Headers instance).
	const headers = new Headers(init?.headers);
	if (!headers.has('Accept')) headers.set('Accept', 'application/json');
	// FormData/Blob/URLSearchParams bodies set their own Content-Type (multipart boundary etc.).
	if (typeof init?.body === 'string' && !headers.has('Content-Type')) {
		headers.set('Content-Type', 'application/json');
	}
	if (authToken && !headers.has('Authorization')) {
		headers.set('Authorization', `Bearer ${authToken}`);
	}
	return headers;
}

export async function request<T>(
	path: string,
	init?: RequestInit,
	token?: string,
	retryOnAuth = true,
	fetchFn: typeof fetch = fetch
): Promise<T> {
	const authToken =
		token ?? (typeof window !== 'undefined' ? localStorage.getItem('auth_token') : null);

	const res = await fetchFn(`${BASE_URL}${path}`, {
		...init,
		headers: buildHeaders(init, authToken)
	});

	let envelope: ApiEnvelope<T> | null;
	try {
		envelope = (await res.json()) as ApiEnvelope<T>;
	} catch {
		envelope = null;
	}

	const status = envelope?.status ?? res.status;
	const failed = !res.ok || !envelope || status >= 400;

	if (failed && (res.status === 401 || status === 401) && retryOnAuth && !AUTH_PATHS.has(path)) {
		const newToken = await attemptTokenRefresh(fetchFn);
		if (newToken) return request<T>(path, init, newToken, false, fetchFn);
	}

	if (!envelope) {
		throw new ApiError('An unexpected server response occurred', res.status);
	}
	if (failed) {
		throw new ApiError(envelope.message || 'An unexpected error occurred', status);
	}

	return envelope.data as T;
}
