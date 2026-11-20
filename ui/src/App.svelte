<script lang="ts">
	import VisibilityProvider from '@providers/VisibilityProvider.svelte'
	import { browserMode, resName } from '@store/stores'
	import DebugBrowser from '@providers/DebugBrowser.svelte'
	import AlwaysListener from '@providers/AlwaysListener.svelte'
	import RealtorMenu from '@components/RealtorMenu.svelte'
	import {onMount} from 'svelte'
	import { SendNUI } from '@utils/SendNUI'

	$resName = 'forge-realtor' // Change this to your resource name (case sensitive)

	onMount(() => {
		if ($browserMode) return
		let disposed = false
		let pending: AbortController | undefined

		async function announceReady() {
			for (let attempt = 0; attempt < 20 && !disposed; attempt++) {
				pending = new AbortController()
				const timeout = setTimeout(() => pending?.abort(), 1500)
				try {
					const reply = await SendNUI<{ready: boolean}>('uiLoaded', {}, undefined, pending.signal)
					if (reply?.ready === true) return
				} catch {
					// FiveM can mount the page before Lua registers the callback.
				} finally {
					clearTimeout(timeout)
					pending = undefined
				}
				if (!disposed) await new Promise(resolve => setTimeout(resolve, 400))
			}
		}

		void announceReady()
		return () => {
			disposed = true
			pending?.abort()
		}
	})
</script>

<VisibilityProvider>
	<RealtorMenu />
</VisibilityProvider>

<AlwaysListener />

{#if $browserMode}
	<DebugBrowser />
{/if}
