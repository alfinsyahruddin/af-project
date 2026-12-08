<script lang="ts">
	import IconMoon from '~icons/lucide/moon';
	import IconSun from '~icons/lucide/sun';
	import { getCurrentTheme, toggleTheme } from '#lib/helpers/theme.js';

	interface Props {
		ariaLabel?: string;
	}

	const { ariaLabel = 'Toggle theme' }: Props = $props();

	let theme = $state<'dark' | 'light'>('light');
	const isDark = $derived(theme === 'dark');

	$effect(() => {
		theme = getCurrentTheme();
	});

	function handleToggle() {
		theme = toggleTheme();
	}
</script>

<button
	type="button"
	onclick={handleToggle}
	class="flex size-9 cursor-pointer items-center justify-center rounded-lg transition-colors duration-150 hover:bg-(--bg-card-hover)"
	style="color: var(--fg-muted);"
	aria-label={ariaLabel}
	title={isDark ? 'Switch to light mode' : 'Switch to dark mode'}
>
	{#if isDark}
		<IconSun width="18" height="18" aria-hidden="true" />
	{:else}
		<IconMoon width="18" height="18" aria-hidden="true" />
	{/if}
</button>
