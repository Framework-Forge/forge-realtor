<script lang="ts">
import { t, language } from '@utils/i18n'

 import {hotelName,hotelRoomLabel,listingLabel,listingPrice} from "@utils/listing"
 import {SHELLS} from '@store/stores'
 import {getPropertyPreview,getPropertyImages} from '@utils/property'
 import PropertyPhoto from './PropertyPhoto.svelte'
 export let property:any=null,selectedProperty:any=null
 $: isHotel=property.category==='hotel'
 $: preview=getPropertyPreview(property,$SHELLS)
</script>
<button class="estate-card" on:click={()=>selectedProperty=property} aria-label={isHotel ? t("Ver {0}",[hotelRoomLabel(property)]) : t("Ver imóvel ")+property.property_id}>
 <div class="estate-photo"><PropertyPhoto src={preview}/><span class="sale-label">{listingLabel(property)}</span><span class="photo-count"><i class="fas fa-camera" aria-hidden="true"></i> {getPropertyImages(property,$SHELLS).length}</span></div>
 <div class="estate-info"><p class="estate-region">{isHotel ? [property.street,property.region].filter(Boolean).join(' · ') : property.region || t("Imóvel na cidade")}</p>
 <h2>{isHotel ? hotelName(property) : property.street || property.apartment || t("Imóvel")}{#if !isHotel} <span>#{property.property_id}</span>{/if}</h2>
 <p class="estate-description">{isHotel ? hotelRoomLabel(property) : property.description || t("Conheça este imóvel.")}</p><div class="estate-specs"><span>{property.shell==='mlo'?t("Interior MLO"):t("Interior próprio")}</span><span>{property.garage_data && Object.keys(property.garage_data).length?t("Com garagem"):t("Sem garagem")}</span></div><div class="estate-price">{#if property.category==='hotel' && property.enterprise_id}<div class="hotel-rates"><div><small>Valor à hora</small><strong>{Number(property.hourly_rate).toLocaleString(language,{style:'currency',currency:'BRL'})}</strong></div><div><small>Valor da diária</small><strong>{Number(property.daily_rate).toLocaleString(language,{style:'currency',currency:'BRL'})}</strong></div></div>{:else}{listingPrice(property).toLocaleString(language,{style:'currency',currency:'BRL'})}{/if}<span>{t("Ver detalhes ↗")}</span></div></div>
</button>

<style>.estate-price:has(.hotel-rates){flex-wrap:wrap;gap:12px}.hotel-rates{display:flex;flex-direction:column;width:100%;gap:10px}.hotel-rates>div{display:flex;flex-direction:column;gap:3px}.hotel-rates small{font-size:11px;color:#aaa;font-weight:400}.hotel-rates strong{font-size:17px}</style>
