<script lang="ts">
	import '../app.css';
	import type { Snippet } from 'svelte';
	import ToastViewport from '#lib/components/ToastViewport.svelte';

	interface Props {
		children: Snippet;
	}

	let { children }: Props = $props();
</script>

<div class="min-h-screen bg-(--bg) font-sans text-(--fg) antialiased">
	{@render children()}
	<ToastViewport />
</div>
