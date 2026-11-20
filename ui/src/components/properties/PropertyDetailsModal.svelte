<script lang="ts">
import {onMount,tick} from 'svelte'
import { t, language } from '@utils/i18n'

 import {hotelName,hotelRoomLabel,listingLabel} from "@utils/listing"
 import {SHELLS} from '@store/stores'
 import {getPropertyImages,getPropertyPreview} from '@utils/property'
 import {categoryLabel} from '@utils/categories'
 import {SendNUI} from '@utils/SendNUI'
 import PropertyPhoto from './PropertyPhoto.svelte'
 import HotelBooking from './HotelBooking.svelte'
 export let selectedProperty:any=null
 export let reserve=false
 export let hotelState:any=null
 let bookingSection:HTMLElement
 onMount(async()=>{await tick();if(reserve)bookingSection?.scrollIntoView({block:"start"})})
 let photo=0
 $: isHotel=selectedProperty?.category==='hotel'
 $: images=selectedProperty ? getPropertyImages(selectedProperty,$SHELLS) : []
</script>
{#if selectedProperty}<div class="estate-modal-backdrop"><section class="estate-modal" role="dialog" aria-modal="true" aria-label={t("Detalhes do imóvel")}><header><span class="forge-kicker">{categoryLabel(selectedProperty)}{#if !isHotel} · #{selectedProperty.property_id}{/if}</span><button aria-label={t("Fechar detalhes")} on:click={()=>selectedProperty=null}>×</button></header><div class="estate-detail-photo"><PropertyPhoto src={images[photo]?.url || getPropertyPreview(selectedProperty,$SHELLS)}/></div>{#if images.length>1}<div class="estate-thumbnails">{#each images as image,index}<button class:chosen={photo===index} aria-label={t("Foto ")+(index+1)} on:click={()=>photo=index}><PropertyPhoto src={image.url}/></button>{/each}</div>{/if}<div class="estate-detail-copy"><p class="estate-region">{isHotel ? [selectedProperty.street,selectedProperty.region].filter(Boolean).join(' · ') : selectedProperty.region || ""}</p>
<h1>{isHotel ? hotelName(selectedProperty) : (selectedProperty.street || selectedProperty.apartment) + ' #' + selectedProperty.property_id}</h1>
<p>{isHotel ? hotelRoomLabel(selectedProperty) : listingLabel(selectedProperty)}</p>
{#if selectedProperty.description && (!isHotel || selectedProperty.description!==hotelName(selectedProperty))}<p>{selectedProperty.description}</p>{/if}<div class="estate-specs"><span>{selectedProperty.shell}</span><span>{selectedProperty.garage_data && Object.keys(selectedProperty.garage_data).length?t("Com garagem"):t("Sem garagem")}</span><span>{images.length} {t("fotos")}</span></div><div class="estate-detail-actions">{#if selectedProperty.category!=='hotel'}<strong>{Number(selectedProperty.price).toLocaleString(language,{style:'currency',currency:'BRL'})}</strong>{/if}<button class="forge-primary" on:click={()=>SendNUI('setWaypoint',{property_id:selectedProperty.property_id})}>{t("Marcar no GPS")}</button></div>{#if selectedProperty.category==='hotel'}{#key selectedProperty.property_id}<div bind:this={bookingSection}><HotelBooking propertyId={selectedProperty.property_id} initialState={hotelState}/></div>{/key}{/if}</div></section></div>{/if}
