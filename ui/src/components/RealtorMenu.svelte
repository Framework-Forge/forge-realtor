<script lang="ts">
import { t, language } from '@utils/i18n'

 import {onMount} from 'svelte'
 import ServicePrices from './properties/ServicePrices.svelte'
 import IPLPrices from './properties/IPLPrices.svelte'
 import OwnerTablet from './properties/OwnerTablet.svelte'
 import {PROPERTY_DETAILS,HOTEL_CATALOG,OWNER_PROPERTY,REALTOR_BOSS,REALTOR_GRADE,TEMP_HIDE,CONFIG,visibility} from '@store/stores'
 import PropertyDetailsModal from './properties/PropertyDetailsModal.svelte'
 import {categories,propertyCategory} from '@utils/categories'
 import {SendNUI} from '@utils/SendNUI'
 import PropertyBase from './properties/PropertyBase.svelte'
 import PropertyManagement from './properties/PropertyManagement.svelte'
 import Residents from './properties/Residents.svelte'
 import ListPropertiesBase from './list-properties/ListPropertiesBase.svelte'
 import FurnitureManager from './furniture/FurnitureManager.svelte'
 let section='house', clock=''
 let hotelCatalog:{id:string;name:string}|null=null, editPropertyId:string|null=null
 $: if($HOTEL_CATALOG){
   section='hotel';hotelCatalog=$HOTEL_CATALOG;directProperty=null;$HOTEL_CATALOG=null
 }
 function navigate(next:string){section=next;hotelCatalog=null;editPropertyId=null}
 function editFromResidents(id:string){editPropertyId=id;section='management'}
 $: if(section==='management' && !$REALTOR_BOSS) section='house'
 let directProperty:any=null, directReserve=false, directHotelState:any
 $: if($PROPERTY_DETAILS){navigate(propertyCategory($PROPERTY_DETAILS.property));directProperty=$PROPERTY_DETAILS.property;directReserve=$PROPERTY_DETAILS.reserve;directHotelState=$PROPERTY_DETAILS.hotelState;$PROPERTY_DETAILS=null}
 function close() { directProperty=null; $visibility=false; $TEMP_HIDE=false; void SendNUI('hideUI') }
 onMount(()=>{const tick=()=>clock=new Date().toLocaleTimeString(language,{hour:'2-digit',minute:'2-digit'});tick();const timer=setInterval(tick,10000);return ()=>clearInterval(timer)})
</script>
<div class="forge-tablet" class:suspended={$TEMP_HIDE} aria-hidden={$TEMP_HIDE}>
 <div class="tablet-camera"></div>
 <div class="tablet-screen">
 <header class="tablet-topbar"><div class="forge-brand"><span class="forge-symbol">F</span><div><strong>FORGE <span>{$OWNER_PROPERTY ? t("MINHA CASA") : t("IMÓVEIS")}</span></strong><small>{t("Seu próximo endereço começa aqui.")}</small></div></div><div class="tablet-system"><span>{clock}</span><i class="fas fa-wifi" aria-hidden="true"></i><i class="fas fa-battery-full" aria-hidden="true"></i><button class="tablet-close" aria-label={t("Fechar tablet")} on:click={close}>×</button></div></header>
 <div class="tablet-workspace">
 {#if !$OWNER_PROPERTY}<aside class="tablet-nav"><p>{t("ENCONTRE SEU LUGAR")}</p><nav aria-label={t("Categorias de imóveis")}>{#each categories as category}<button class:active={section===category.id} on:click={()=>navigate(category.id)}><i class={'fas '+category.icon} aria-hidden="true"></i>{category.label}</button>{/each}</nav>
 {#if $REALTOR_GRADE>=0 || $REALTOR_BOSS}<p>{t("IMOBILIÁRIA")}</p><nav aria-label={t("Ferramentas da imobiliária")}>
 {#if $REALTOR_BOSS}<button class:active={section==='management'} on:click={()=>navigate('management')}><i class="fas fa-list" aria-hidden="true"></i>{t("Gerenciar imóveis")}</button>{/if}
 {#if $REALTOR_BOSS || $REALTOR_GRADE >= $CONFIG.listNewProperty}<button class:active={section==='create'} on:click={()=>section='create'}><i class="fas fa-plus" aria-hidden="true"></i>{t("Cadastrar imóvel")}</button>{/if}
 {#if $REALTOR_BOSS || $REALTOR_GRADE >= $CONFIG.setApartments}<button class:active={section==='tenants'} on:click={()=>navigate('tenants')}><i class="fas fa-users" aria-hidden="true"></i>{t("Moradores")}</button>{/if}
 {#if $REALTOR_GRADE >= $CONFIG.manageFurniture}<button class:active={section==='furniture'} on:click={()=>section='furniture'}><i class="fas fa-couch" aria-hidden="true"></i>{t("Móveis")}</button>{/if}
 {#if $REALTOR_BOSS}<button class:active={section==='ipls'} on:click={()=>section='ipls'}><i class="fas fa-palette" aria-hidden="true"></i>IPLs</button>{/if}
 {#if $REALTOR_BOSS}<button class:active={section==='servicePrices'} on:click={()=>section='servicePrices'}><i class="fas fa-coins" aria-hidden="true"></i>{t('Serviços e taxas')}</button>{/if}
 </nav>{/if}
 <div class="nav-foot"><span class="connection-dot"></span> Forge Realty <small>{t("Catálogo da cidade")}</small></div></aside>{/if}
 <div class="tablet-content">
 {#if $OWNER_PROPERTY}<OwnerTablet propertyId={$OWNER_PROPERTY}/>{:else}
 {#key section}
 {#if section==='management' && $REALTOR_BOSS}<PropertyManagement initialPropertyId={editPropertyId}/>
 {:else if section==='create'}<ListPropertiesBase/>
 {:else if section==='tenants'}<Residents editProperty={editFromResidents}/>
 {:else if section==='furniture'}<FurnitureManager/>
 {:else if section==='servicePrices' && $REALTOR_BOSS}<ServicePrices/>
 {:else if section==='ipls' && $REALTOR_BOSS}<IPLPrices/>
 {:else}<PropertyBase category={section} initialHotel={section==='hotel'?hotelCatalog:null}/>{/if}
 {/key}{/if}
 </div></div>
 {#if directProperty}{#key directProperty.property_id}<PropertyDetailsModal bind:selectedProperty={directProperty} reserve={directReserve} hotelState={directHotelState}/>{/key}{/if}
 <footer class="tablet-bottom"><span>FORGEBOX · REALTY</span><button on:click={()=>navigate('house')} aria-label={t("Início do tablet")} class="home-indicator"></button><span>{t("ESC para fechar")}</span></footer>
 </div>
</div>
