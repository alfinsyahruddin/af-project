import { afterEach, describe, expect, it, vi } from 'vitest';
import { dismissToast, showToast, toasts } from '#lib/helpers/toast.svelte.js';

describe('toast store', () => {
	afterEach(() => {
		toasts.splice(0, toasts.length);
		vi.useRealTimers();
	});

	it('adds a toast and removes it after its duration', () => {
		vi.useFakeTimers();
		showToast('success', 'Saved', 1000);
		expect(toasts).toHaveLength(1);
		expect(toasts[0]).toMatchObject({ type: 'success', message: 'Saved' });

		vi.advanceTimersByTime(1000);
		expect(toasts).toHaveLength(0);
	});

	it('dismisses a toast immediately by id', () => {
		showToast('info', 'Hello');
		dismissToast(toasts[0].id);
		expect(toasts).toHaveLength(0);
	});
});
