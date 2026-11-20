<script lang="ts">
 import {ReceiveNUI} from '@utils/ReceiveNUI'
 import {SendNUI} from '@utils/SendNUI'
 import {onMount} from 'svelte'
 import {visibility,TEMP_HIDE} from '@store/stores'
 ReceiveNUI('setVisible',(visible:boolean)=>{$visibility=visible===true;if(!visible)$TEMP_HIDE=false})
 onMount(()=>{
   const key=(event:KeyboardEvent)=>{if($visibility && !$TEMP_HIDE && event.code==='Escape'){event.preventDefault();$visibility=false;$TEMP_HIDE=false;void SendNUI('hideUI')}}
   window.addEventListener('keydown',key)
   return ()=>window.removeEventListener('keydown',key)
 })
</script>
{#if $visibility}<main class="realtor-root"><slot/></main>{/if}
<style>.realtor-root{position:absolute;inset:0;width:100vw;height:100vh;z-index:100;user-select:none}</style>
