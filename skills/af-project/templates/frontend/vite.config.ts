import adapter from '@sveltejs/adapter-static';
import { vitePreprocess } from '@sveltejs/vite-plugin-svelte';
import { sveltekit } from '@sveltejs/kit/vite';
import tailwindcss from '@tailwindcss/vite';
import Icons from 'unplugin-icons/vite';
import { defineConfig } from 'vite';

export default defineConfig({
	envPrefix: ['VITE_', 'PUBLIC_'],
	plugins: [
		tailwindcss(),
		// Lucide icons compile to Svelte components at build time: only used icons are bundled
		// and nothing is fetched at runtime (zero third-party egress).
		Icons({ compiler: 'svelte' }),
		sveltekit({
			preprocess: vitePreprocess(),
			compilerOptions: {
				// Enforce Svelte 5 runes for application code (libraries keep their own mode).
				runes: ({ filename }) =>
					filename.split(/[/\\]/).includes('node_modules') ? undefined : true
			},
			adapter: adapter({ fallback: 'index.html' })
		})
	],
	server: {
		port: 3000
	}
});
