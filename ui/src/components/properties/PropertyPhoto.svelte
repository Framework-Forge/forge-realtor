<script lang="ts">
import { t } from '@utils/i18n'

 import { resolvePhoto } from '@utils/photos'
 export let src: string
 export let alt = t("Foto do imóvel")
 let resolved = ''
 let requested = ''
 async function resolve(url: string) {
   requested=url; resolved=''
   if (!url?.startsWith('realtor-photo:')) { resolved=url; return }
   const data=await resolvePhoto(url)
   if (requested===url) resolved=typeof data==='string' ? data : 'images/property-card-img.png'
 }
 $: resolve(src)
</script>
<img src={resolved || 'images/property-card-img.png'} {alt} on:error={() => resolved='images/property-card-img.png'} style="width:100%;object-fit:cover;" />
