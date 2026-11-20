<script lang="ts">
import { t } from '@utils/i18n'

 import { SendNUI } from '@utils/SendNUI'
 import { TEMP_HIDE } from '@store/stores'
 import PropertyPhoto from './PropertyPhoto.svelte'
 import { createEventDispatcher } from 'svelte'
 export let photos: {url:string;label:string}[] = []
 export let interior: {shell?:string;property_id?:number|string}|null = null
 export let exterior = true
 const dispatch=createEventDispatcher()
 let busy=false, error=''
 async function capture(inside=false) {
   busy=true; error=''; $TEMP_HIDE=true
   try {
     const result=await SendNUI('capturePropertyPhoto',inside ? {interior} : {})
     if(result?.url && photos.length<12) { photos=[...photos,{url:result.url,label:result.label || ''}]; dispatch('change') }
     else if(result?.error) error=result.error
   } catch (_) { error=t("Não foi possível capturar a foto.") }
   finally { busy=false; $TEMP_HIDE=false }
 }
 function remove(index:number) { photos=photos.filter((_,i)=>i!==index); dispatch('change') }
</script>
<section style="margin:16px 0;">
 <p>{t("Galeria do imóvel (")}{photos.length}/12)</p>
 <p style="font-size:12px;">{t("Use a câmera livre e pressione Enter. A primeira foto será a capa.")}</p>
 <div class="photo-actions">
 {#if exterior}<button type="button" class="regular-button" disabled={busy || photos.length>=12} on:click={()=>capture()}>{t("Fotografar imóvel")}</button>{/if}
 {#if interior}<button type="button" class="regular-button" disabled={busy || photos.length>=12} on:click={()=>capture(true)}>{t("Fotografar interior")}</button>{/if}
 </div>
 {#if error}<p role="alert">{error}</p>{/if}
 <div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px;margin-top:10px;">
 {#each photos as photo,index}
 <div><PropertyPhoto src={photo.url}/><input aria-label={t("Legenda da foto")} maxlength="100" bind:value={photo.label} on:change={()=>dispatch('change')}/>
 <button type="button" on:click={()=>remove(index)}>{t("Remover foto")}</button></div>
 {/each}
 </div>
</section>
<style>
 .photo-actions{display:flex;flex-wrap:wrap;gap:8px}
</style>
