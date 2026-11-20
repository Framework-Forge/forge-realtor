<script lang="ts">
import { t } from '@utils/i18n'

 import {onMount} from "svelte"
 import {getPropertyPreview,normalizeProperty} from '@utils/property'
 import {hotelName,listingVisible,listingPrice} from "@utils/listing"
 import {SendNUI} from "@utils/SendNUI"
 let serverTime=0
 onMount(()=>{let alive=true;const tick=async()=>{const r=await SendNUI("catalog");if(alive && r?.success){serverTime=Number(r.now)||0;$PROPERTIES=(Array.isArray(r.properties)?r.properties:[]).map(normalizeProperty)}};void tick();const timer=setInterval(tick,30000);return()=>{alive=false;clearInterval(timer)}})
 import {PROPERTIES,SHELLS} from '@store/stores'
 import {categories,propertyCategory} from '@utils/categories'
 import PropertyCard from './PropertyCard.svelte'
 import PropertyPhoto from './PropertyPhoto.svelte'
 import PropertyDetailsModal from './PropertyDetailsModal.svelte'
 export let category='house'
 export let initialHotel:{id:string;name:string}|null=null
 let search='',sort='price-asc',selectedProperty=null,selectedHotelId:string|null=initialHotel?.id ?? null
 let openedHotel=initialHotel
 $: if(initialHotel && initialHotel!==openedHotel) {
   openedHotel=initialHotel;search='';selectedProperty=null;selectedHotelId=initialHotel.id
 }
 $: isHotel=category==='hotel'
 $: title=categories.find(c=>c.id===category)?.label || t("Casas")
 $: filtered=(Array.isArray($PROPERTIES)?$PROPERTIES:[]).filter(p=>p && listingVisible(p,serverTime || Number.MAX_SAFE_INTEGER) && propertyCategory(p)===category && [p.street,p.description,p.region,p.property_id,p.hotel_name,p.unit_floor,p.unit_number].join(' ').toLowerCase().includes(search.trim().toLowerCase())).sort((a,b)=>sort==='price-asc'?listingPrice(a)-listingPrice(b):listingPrice(b)-listingPrice(a))
 $: hotels=isHotel ? groupHotels(filtered) : []
 $: selectedHotel=hotels.find(hotel=>hotel.id===selectedHotelId)
 $: searchLabel=isHotel ? t("Hotel, endereço ou número do quarto") : t("Endereço, região ou descrição")
 $: if(selectedProperty && !filtered.some(p=>String(p.property_id)===String(selectedProperty.property_id))) selectedProperty=null

 function groupHotels(rooms:any[]) {
   const groups=new Map<string,{id:string,name:string,rooms:any[]}>()
   for (const room of rooms) {
     const id=room.enterprise_id ? String(room.enterprise_id) : 'room:'+room.property_id
     let group=groups.get(id)
     if (!group) {
       group={id,name:hotelName(room),rooms:[]}
       groups.set(id,group)
     }
     group.rooms.push(room)
   }
   return [...groups.values()]
 }
</script>
<section class="catalog-page">
 {#if selectedHotelId}<button class="forge-secondary" type="button" on:click={()=>{selectedHotelId=null;search=''}}>{t("Voltar aos hotéis")}</button>{/if}
 <div class="catalog-heading">
  <div>
   {#if !isHotel}<span class="forge-kicker">{t("UM NOVO CAPÍTULO")}</span>{/if}
   <h1>{selectedHotel?.name || (selectedHotelId===openedHotel?.id && openedHotel?.name) || (isHotel ? t("Hotéis") : title)}</h1>
   {#if !isHotel}<p>{t("Explore os imóveis disponíveis e encontre o seu próximo endereço.")}</p>{/if}
  </div>
  <span class="forge-count">{selectedHotelId ? t("{0} quartos",[selectedHotel?.rooms.length || 0]) : isHotel ? t("{0} hotéis",[hotels.length]) : t("{0} anúncios",[filtered.length])}</span>
 </div>
 <div class="catalog-controls"><label class="catalog-search"><i class="fas fa-search" aria-hidden="true"></i><input aria-label={isHotel ? t("Buscar hotéis e quartos") : t("Buscar imóveis")} placeholder={searchLabel} bind:value={search}/></label><select aria-label={t("Ordenar por preço")} bind:value={sort}><option value="price-asc">{t("Menor preço")}</option><option value="price-desc">{t("Maior preço")}</option></select></div>
 <div class="catalog-grid">
  {#if isHotel && !selectedHotelId}
   {#each hotels as hotel (hotel.id)}
    <button class="estate-card" on:click={()=>selectedHotelId=hotel.id} aria-label={t("Ver quartos de {0}",[hotel.name])}>
     <div class="estate-photo"><PropertyPhoto src={getPropertyPreview(hotel.rooms[0],$SHELLS)}/></div>
     <div class="estate-info">
      <p class="estate-region">{[hotel.rooms[0].street,hotel.rooms[0].region].filter(Boolean).join(' · ')}</p>
      <h2>{hotel.name}</h2>
      <div class="estate-price"><span>{t("{0} quartos",[hotel.rooms.length])}</span><span>{t("Ver quartos ↗")}</span></div>
     </div>
    </button>
   {/each}
  {:else}
   {#each selectedHotelId ? (selectedHotel?.rooms || []) : filtered as property (property.property_id)}
    <PropertyCard {property} bind:selectedProperty/>
   {/each}
  {/if}
 </div>
 {#if !(selectedHotelId ? selectedHotel?.rooms.length : filtered.length)}<div class="catalog-empty"><h2>{selectedHotelId ? t("Nenhum quarto encontrado") : t("Nenhum imóvel disponível")}</h2></div>{/if}
 {#if selectedProperty}<PropertyDetailsModal bind:selectedProperty/>{/if}
</section>
