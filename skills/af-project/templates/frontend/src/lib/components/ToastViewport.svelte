<script lang="ts">
	import IconCircleAlert from '~icons/lucide/circle-alert';
	import IconCircleCheck from '~icons/lucide/circle-check';
	import IconInfo from '~icons/lucide/info';
	import IconX from '~icons/lucide/x';
	import { dismissToast, toasts, type ToastType } from '#lib/helpers/toast.svelte.js';
	import { fly } from 'svelte/transition';
	import { backIn, backOut } from 'svelte/easing';

	const palette: Record<ToastType, { bg: string; border: string; icon: string }> = {
		success: {
			bg: 'rgba(34, 197, 94, 0.14)',
			border: 'rgba(34, 197, 94, 0.35)',
			icon: 'var(--success, #22c55e)'
		},
		error: {
			bg: 'rgba(239, 68, 68, 0.14)',
			border: 'rgba(239, 68, 68, 0.35)',
			icon: 'var(--danger, #ef4444)'
		},
		info: {
			bg: 'rgba(48, 180, 201, 0.14)',
			border: 'rgba(48, 180, 201, 0.35)',
			icon: 'var(--accent, #30b4c9)'
		}
	};
</script>

<!-- Live region: screen readers announce toasts without moving focus. -->
<div
	role="status"
	aria-live="polite"
	aria-atomic="false"
	class="pointer-events-none fixed inset-x-4 bottom-4 z-100 flex flex-col gap-2.5 sm:left-auto sm:w-88"
>
	{#each toasts as toast (toast.id)}
		<div
			in:fly={{ x: 150, duration: 400, easing: backOut }}
			out:fly={{ x: 150, duration: 300, easing: backIn }}
			class="pointer-events-auto flex items-center gap-3 rounded-2xl border px-4 py-3.5 shadow-xl backdrop-blur-xl"
			style:background-color={palette[toast.type].bg}
			style:border-color={palette[toast.type].border}
			style:box-shadow="0 12px 30px -4px rgba(0, 0, 0, 0.15), 0 4px 12px -2px rgba(0, 0, 0, 0.08)"
		>
			<div class="shrink-0" style:color={palette[toast.type].icon} aria-hidden="true">
				{#if toast.type === 'success'}
					<IconCircleCheck width="18" height="18" />
				{:else if toast.type === 'error'}
					<IconCircleAlert width="18" height="18" />
				{:else}
					<IconInfo width="18" height="18" />
				{/if}
			</div>

			<p class="flex-1 text-sm leading-snug font-semibold" style="color: var(--fg)">
				{toast.message}
			</p>

			<button
				type="button"
				onclick={() => dismissToast(toast.id)}
				class="-mr-1 cursor-pointer rounded-lg p-1 transition-colors duration-150 hover:bg-black/5 dark:hover:bg-white/10"
				style="color: var(--fg-muted);"
				aria-label="Dismiss notification"
			>
				<IconX width="14" height="14" aria-hidden="true" />
			</button>
		</div>
	{/each}
</div>
