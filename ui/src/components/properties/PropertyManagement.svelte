<script lang="ts">
import { t, language } from '@utils/i18n'

 import {listingLabel} from "@utils/listing"
 import {categoryLabel} from '@utils/categories'
 import {onMount} from 'svelte'
 import {REALTOR_BOSS,PROPERTIES} from '@store/stores'
 import {SendNUI} from '@utils/SendNUI'
 import ManagePropertyModal from './ManagePropertyModal.svelte'
 let rows=[], authorized=false, loading=true, error='', search=''
 let selectedProperty=null, manageProperty=false, wasEditing=false
 export let initialPropertyId:string|null=null
 let request=0
 async function refresh() {
   const token=++request
   loading=true; error=''
   try {
     const result=await SendNUI('propertyManagementList')
     if(token!==request) return
     authorized=result?.success===true
     rows=authorized && Array.isArray(result.properties) ? result.properties : []
     if(!authorized) error=t("Este painel é exclusivo do boss da imobiliária.")
     else if(initialPropertyId){
       const property=rows.find(p=>String(p.property_id)===initialPropertyId)
       initialPropertyId=null
       if(property) edit(property)
       else error=t('Imóvel não encontrado.')
     }
   } catch (_) { rows=[]; error=t("Não foi possível carregar os imóveis. Tente atualizar.") }
   finally {if(token===request) loading=false}
 }
 onMount(() => {void refresh()})
 $: properties=authorized && $REALTOR_BOSS ? rows.filter(p=>[p.property_id,p.street,p.apartment,p.ownerName,p.description,p.region].join(' ').toLowerCase().includes(search.toLowerCase())) : []
 $: if(wasEditing && !manageProperty) {wasEditing=false;void refresh()}
 function edit(property) {selectedProperty=property;manageProperty=true;wasEditing=true}
 async function remove(event) {
   const id=event.detail.property_id
   const result=await SendNUI('deleteProperty',{property_id:id})
   if(!result?.success) {error=result?.message || t("Não foi possível excluir.");return}
   $PROPERTIES=($PROPERTIES || []).filter(p=>String(p.property_id)!==String(id))
   rows=rows.filter(p=>String(p.property_id)!==String(id))
   manageProperty=false; selectedProperty=null
 }
 const money=value=>Number(value || 0).toLocaleString(language,{style:'currency',currency:'BRL'})
 const hasGarage=p=>p.garage_data && Object.keys(p.garage_data).length>0
</script>
{#if manageProperty && selectedProperty && $REALTOR_BOSS}
<ManagePropertyModal bind:selectedProperty bind:manageProperty/>
{:else}
<section class="management">
 <header><div><span class="eyebrow">{t("IMOBILIÁRIA · GESTÃO")}</span><h2>{t("Propriedades")}</h2><p>{t("Residências cadastradas e informações de propriedade.")}</p></div><span class="count">{rows.length} {t("imóveis")}</span></header>
 <div class="toolbar"><label><i class="fas fa-search" aria-hidden="true"></i><input aria-label={t("Buscar imóveis")} placeholder={t("Buscar endereço, proprietário ou descrição…")} bind:value={search}/></label><button class="refresh" on:click={refresh} disabled={loading}><i class="fas fa-rotate" aria-hidden="true"></i> {t("Atualizar")}</button></div>
 {#if error}<p class="message" role="alert">{error}</p>{/if}
 <div class="table-scroll">
 <table><thead><tr><th>{t("Imóvel / descrição")}</th><th>{t("Proprietário")}</th><th>{t("Valor")}</th><th>{t("Garagem")}</th><th>{t("Situação")}</th><th><span class="sr-only">{t("Ações")}</span></th></tr></thead>
 <tbody>
 {#each properties as property (property.property_id)}
 <tr>
 <td class="property"><strong>#{property.property_id} · {property.street || property.apartment || t("Imóvel")}</strong><span class="description" title={property.description}>{property.description || t("Sem descrição")}</span><small>{categoryLabel(property)} · {property.region || t("Local não informado")} · {property.shell==='mlo' ? 'MLO' : property.shell || t("Shell")}</small></td>
 <td><span class:muted={!property.owner}>{property.owner ? property.ownerName || t("Nome indisponível") : t("Sem proprietário")}</span></td>
 <td class="price">{money(property.price)}</td>
 <td><span class="garage" class:available={hasGarage(property)}>{hasGarage(property) ? t("Sim") : t("Não")}</span></td>
 <td><span class="status" class:owned={!!property.owner}>{listingLabel(property)}</span></td>
 <td><button class="edit" aria-label={t("Gerenciar imóvel ")+property.property_id} on:click={()=>edit(property)}><i class="fas fa-pen" aria-hidden="true"></i> {t("Gerenciar")}</button></td>
 </tr>
 {/each}
 {#if !properties.length}<tr><td colspan="6" class="empty">{loading ? t("Carregando imóveis…") : error ? t("Listagem indisponível.") : t("Nenhum imóvel encontrado.")}</td></tr>{/if}
 </tbody></table>
 </div>
 <footer>{properties.length} {t("de")} {rows.length} {t("imóveis · Acesso exclusivo do boss")}</footer>

</section>
{/if}
<style>
 .management{padding:28px;height:100%;overflow:auto;color:#eee;box-sizing:border-box;font-size:13px}
 header{display:flex;align-items:center;justify-content:space-between;gap:16px}h2{font-size:23px;font-weight:650;margin:5px 0}header p{color:#999;margin:0}.eyebrow{font-size:10px;letter-spacing:1.5px;color:#56b7f1}.count{border:1px solid #3b454b;border-radius:6px;padding:8px 12px;white-space:nowrap;color:#b8d9ed}
 .toolbar{display:flex;gap:12px;margin:24px 0 16px}.toolbar label{display:flex;align-items:center;gap:10px;background:#232323;border:1px solid #3b3b3b;border-radius:6px;padding:0 12px;flex:1;max-width:560px;color:#888}.toolbar input{background:transparent;border:0;color:#eee;padding:11px 0;width:100%;outline:none;font-size:13px}.toolbar label:focus-within{border-color:#0086d4}button{cursor:pointer;border-radius:5px;font-size:12px;padding:9px 12px;white-space:nowrap}.refresh{background:#262626;border:1px solid #444;color:#ddd}button:disabled{opacity:.5;cursor:wait}.edit{background:#007fca;border:1px solid #168bd0;color:white}.edit:hover{background:#0996e6}.table-scroll{overflow:auto;border:1px solid #343434;border-radius:8px;max-height:65vh}table{border-collapse:collapse;width:100%;font-size:12px;text-align:left}th{background:#252525;color:#aaa;font-size:11px;font-weight:600;padding:13px 12px;position:sticky;top:0;z-index:1;white-space:nowrap}td{padding:12px;border-top:1px solid #303030;background:#1c1c1c;vertical-align:middle}tr:hover td{background:#232323}.property{min-width:190px;max-width:280px}.property strong{display:block;font-size:12px;font-weight:600}.description{display:block;color:#aaa;max-width:260px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;margin:5px 0}.property small{font-size:10px;color:#717b82}.price{white-space:nowrap;font-variant-numeric:tabular-nums}.muted{color:#888}.garage{color:#888}.garage.available{color:#87caa1}.status{display:inline-block;padding:4px 7px;border-radius:4px;background:#193329;color:#8bd4b0;font-size:10px;white-space:nowrap}.status.owned{background:#283542;color:#acc8df}.empty{height:120px;text-align:center;color:#999}footer{color:#777;font-size:11px;margin-top:12px}.message{color:#efb5aa;margin:12px 0}
</style>
