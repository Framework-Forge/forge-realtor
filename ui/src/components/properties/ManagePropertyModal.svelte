<script lang="ts">
import { t } from '@utils/i18n'

 import {onMount} from 'svelte'
 import EnterpriseEditor from './EnterpriseEditor.svelte'
 import TaxSettings from './TaxSettings.svelte'
 import HygieneEditor from './HygieneEditor.svelte'
 import DoorPairsEditor from './DoorPairsEditor.svelte'
 import DoorEditor from './DoorEditor.svelte'
 import PhotoEditor from './PhotoEditor.svelte'
 import {categories,propertyCategory} from '@utils/categories'
 import {normalizeImages} from '@utils/property'
 import {SendNUI} from '@utils/SendNUI'
 import {ReceiveNUI} from '@utils/ReceiveNUI'
 import {SHELLS} from '@store/stores'
 export let manageProperty=false,selectedProperty:any=null
 let category=propertyCategory(selectedProperty),description=selectedProperty.description || '',price=Number(selectedProperty.price)||0
 let enterprise_id=selectedProperty.enterprise_id||false,unit_number=selectedProperty.unit_number||'',unit_floor=selectedProperty.unit_floor??0,hourly_rate=selectedProperty.hourly_rate||0,daily_rate=selectedProperty.daily_rate||0
 let hotel_entry:'reception'|'door'|null=selectedProperty.hotel_entry ?? null
 const legacy=!selectedProperty.enterprise_id
 let forSale=selectedProperty.for_sale===true || selectedProperty.for_sale===1,shell=selectedProperty.shell
 let photos=normalizeImages(selectedProperty.extra_imgs),imageName='',imageUrl='',buyer='',busy=false,error='',confirmation=''
 let zoneDebug=false,zoneBusy=false
 async function toggleZone(){zoneBusy=true;error='';try{const result=await SendNUI('propertyZoneDebug',{property_id:id,enabled:!zoneDebug});if(result?.success)zoneDebug=result.enabled;else error=result?.message || t("Falha ao visualizar a zona.")}catch(_){error=t("Falha de comunicação.")}finally{zoneBusy=false}}
 onMount(()=>{SendNUI('propertyZoneDebug',{property_id:id}).then(result=>{zoneDebug=result?.enabled===true}).catch(()=>{})})
 let doors,pairs,hasGarage=!!selectedProperty.garage_data && Object.keys(selectedProperty.garage_data).length>0
 const base=JSON.parse(JSON.stringify({category,description,price,for_sale:forSale,shell,imgs:photos,enterprise_id,unit_number,unit_floor,hourly_rate,daily_rate,hotel_entry}))
 const id=selectedProperty.property_id
 async function save(){
  busy=true;error=''
  try{
   if(doors){const result=await doors.saveAll();if(!result.success){error=result.message;return}}
   if(pairs){const result=await pairs.saveAll();if(!result.success){error=result.message;return}}
   const result=await SendNUI('saveProperty',{property_id:id,input:{base,category,description,price:Number(price),for_sale:forSale,shell,imgs:photos,enterprise_id,unit_number,unit_floor,hourly_rate,daily_rate,hotel_entry}})
   if(result?.success)manageProperty=false
   else error=result?.message || t("Não foi possível salvar o imóvel.")
  }catch(_){error=t("Falha de comunicação ao salvar.")}finally{busy=false}
 }
 async function destructive(){
  busy=true;error=''
  try{
   const result=await SendNUI(confirmation==='delete'?'deleteProperty':'removeOwnerConfirmed',{property_id:id})
   if(!result?.success){error=result?.message || t("Operação recusada.");return}
   if(confirmation==='delete')manageProperty=false
   else{selectedProperty={...selectedProperty,owner:null};forSale=true}
  }catch(_){error=t("Não foi possível concluir a operação.")}finally{busy=false;confirmation=''}
 }
 function addImage(){if(photos.length>=12 || !/^https?:\/\//i.test(imageUrl.trim()))return;photos=[...photos,{url:imageUrl.trim(),label:imageName.trim()}];imageUrl='';imageName=''}
 async function place(type){error='';try{await SendNUI('startZonePlacement',{property_id:id,type})}catch(_){error=t("Não foi possível iniciar o posicionamento.")}}
 async function sell(){busy=true;try{await SendNUI('updatePropertyData',{type:'UpdateOwner',property_id:id,data:{targetSrc:Number(buyer)}})}finally{busy=false}}
 ReceiveNUI('garageMade',()=>hasGarage=true)
</script>
<section class="property-editor" aria-label={t("Editar imóvel")}>
<header class="editor-heading"><div><span class="forge-kicker">{t("IMOBILIÁRIA · CONFIGURAÇÃO")}</span><h1>{t("Gerenciar imóvel")}</h1><p>#{id} · {selectedProperty.street} · {selectedProperty.ownerName || t("Sem proprietário")}</p></div><button class="secondary" disabled={busy} on:click={()=>manageProperty=false}>{t("Voltar ao gerenciamento")}</button></header>
<form on:submit|preventDefault={save}>
<div class="editor-body">
{#if category!=='hotel'}<TaxSettings propertyId={id}/>{/if}
<section class="editor-section"><div class="section-description"><h2>{t("Informações do imóvel")}</h2><p>{t("Categoria, disponibilidade e detalhes do anúncio.")}</p></div><div class="section-fields">
<div class="field-pair"><label>{t("Categoria do imóvel")}<select bind:value={category} disabled={busy}>{#each categories as item}<option value={item.id}>{item.label}</option>{/each}</select></label><label>{t("Situação")}{#if category==='hotel'&&enterprise_id}<input value="Hospedagem" disabled/>{:else if selectedProperty.owner}<input value="Vendida" disabled/>{:else}<select bind:value={forSale} disabled={busy}><option value={true}>{t("À venda")}</option><option value={false}>{t("Em Breve")}</option></select>{/if}</label></div>
<label>{t("Descrição")}<textarea rows="4" maxlength="4000" bind:value={description} disabled={busy} required/></label><div class="field-pair">{#if category!=='hotel'||!enterprise_id}<label>{t("Valor do imóvel")}<input type="number" min="0" max="2000000000" step="1" bind:value={price} disabled={busy} required/></label>{/if}<label>{t("Interior")}{#if shell==='mlo'}<input value="MLO" disabled/>{:else}<select bind:value={shell} disabled>{#each Object.keys($SHELLS || {}).filter(s=>s!=='mlo') as name}<option value={name}>{name}</option>{/each}</select>{/if}</label></div>
</div></section>
{#if category==='apartment'||category==='hotel'}<EnterpriseEditor {category} {legacy} bind:enterprise_id bind:unit_number bind:unit_floor bind:hourly_rate bind:daily_rate bind:hotel_entry/>{/if}
{#if shell==='mlo'}<section class="editor-section full-section"><div class="section-description"><h2>{t("Portas e acessos")}</h2><p>{t("Trancas cadastradas nesta residência. Criações e exclusões são aplicadas ao confirmar; as edições também são salvas pelo botão no rodapé.")}</p></div><DoorEditor propertyId={id} bind:this={doors} saving={busy}/></section>
{:else if !selectedProperty.apartment}<section class="editor-section full-section"><DoorPairsEditor propertyId={id} bind:this={pairs} saving={busy}/></section>{/if}
<section class="editor-section full-section"><HygieneEditor propertyId={id}/></section>
<section class="editor-section"><div class="section-description"><h2>{t("Limites da zona")}</h2><p>{t("Confira o piso azul e o teto laranja definidos no cadastro. Feche o tablet para inspecionar o volume no jogo; BACKSPACE desliga a visualização.")}</p></div><div class="section-fields"><button type="button" class="secondary" disabled={busy || zoneBusy} on:click={toggleZone}>{zoneDebug?t("Desativar debug da zona"):t("Visualizar zona (debug)")}</button></div></section>
<section class="editor-section"><div class="section-description"><h2>{t("Galeria do imóvel")}</h2><p>{t("A primeira imagem será a capa do anúncio.")}</p></div><div class="section-fields"><PhotoEditor bind:photos interior={shell && shell!=='mlo'?{property_id:id}:null}/><div class="image-link"><input aria-label={t("Nome da imagem")} placeholder={t("Descrição da imagem")} bind:value={imageName}/><input aria-label={t("URL da imagem")} placeholder="https://…" bind:value={imageUrl}/><button type="button" disabled={busy || photos.length>=12} on:click={addImage}>{t("Adicionar")}</button></div></div></section>
<section class="editor-section"><div class="section-description"><h2>{t("Garagem")}</h2><p>{hasGarage ? t("Garagem vinculada ao imóvel.") : t("Nenhuma garagem vinculada.")}</p></div><div class="section-fields"><button type="button" disabled={busy} on:click={()=>place('garage')}>{t("Definir localização")}</button></div></section>
{#if !(category==='hotel'&&enterprise_id) && !selectedProperty.owner && selectedProperty.for_sale==1}<section class="editor-section"><div class="section-description"><h2>{t("Vender imóvel")}</h2><p>{t("Salve as alterações antes de enviar. O comprador escolhe a forma de pagamento.")}</p></div><div class="section-fields"><label>{t("ID do comprador")}<input type="number" min="1" bind:value={buyer}/></label><button type="button" disabled={busy || !Number.isInteger(Number(buyer)) || Number(buyer)<=0} on:click={sell}>{t("Enviar proposta")}</button></div></section>{/if}
{#if error}<p class="editor-error" role="alert">{error}</p>{/if}
{#if confirmation}<div class="editor-confirm" role="alert"><p>{confirmation==='delete'?t("Excluir definitivamente este imóvel e suas trancas?"):t("Remover o proprietário e revogar todas as chaves?")} {t("As alterações ainda não salvas não serão aplicadas.")}</p><button type="button" class="danger" disabled={busy} on:click={destructive}>{t("Confirmar")}</button><button type="button" class="secondary" disabled={busy} on:click={()=>confirmation=''}>{t("Cancelar")}</button></div>{/if}
</div>
<footer class="editor-footer"><button type="button" class="danger" disabled={busy} on:click={()=>confirmation='delete'}>{t("Excluir propriedade")}</button><button type="button" class="danger-outline" disabled={busy || !selectedProperty.owner} on:click={()=>confirmation='owner'}>{t("Remover proprietário")}</button><button type="submit" class="save" disabled={busy}>{busy?'Salvando…':t("Salvar")}</button></footer>
</form></section>
<style>
.property-editor{height:100%;display:flex;flex-direction:column;padding:24px 28px 0;color:#eee;box-sizing:border-box}.editor-heading{display:flex;align-items:center;justify-content:space-between;gap:16px;padding-bottom:20px;border-bottom:1px solid #28282e}.editor-heading h1{font-size:23px;margin:5px 0}.editor-heading p,.section-description p{font-size:12px;color:#8e8e9f;margin:6px 0;line-height:1.6}.property-editor form{display:flex;flex-direction:column;flex:1;min-height:0}.editor-body{overflow:auto;flex:1;min-height:0;padding-right:10px}.editor-section{display:grid;grid-template-columns:180px minmax(0,1fr);gap:24px;padding:24px 0;border-bottom:1px solid #25252b}.full-section{display:block}.section-description h2{font-size:14px;font-weight:600;margin:0}.section-fields{display:flex;flex-direction:column;gap:18px;align-items:stretch}.field-pair{display:grid;grid-template-columns:1fr 1fr;gap:16px}.property-editor label{display:flex;flex-direction:column;gap:9px;font-size:12px}.property-editor input,.property-editor select,.property-editor textarea{background:#0f0f11;border:1px solid #303038;border-radius:7px;color:#eee;padding:11px;width:100%;box-sizing:border-box;font-size:12px}.property-editor button{border-radius:6px;background:#ff7a1a;color:#17120d;padding:10px 14px;font-size:12px;cursor:pointer;align-self:flex-start;border:1px solid transparent}.property-editor button:disabled{opacity:.45;cursor:default}.property-editor .secondary{background:#1b1b20;color:#bbb;border-color:#333}.property-editor .danger{background:#411c20;color:#ffafb4;border-color:#66303a}.property-editor .danger-outline{background:transparent;color:#e9a0a6;border-color:#66303a}.editor-footer{display:flex;gap:12px;align-items:center;padding:18px 0;background:#121214;border-top:1px solid #28282e;flex:none}.editor-footer .save{margin-left:auto;min-width:110px}.image-link{display:flex;gap:8px;flex-wrap:wrap}.image-link input{flex:1;min-width:100px}.editor-error{color:#ffafb4;padding:12px}.editor-confirm{padding:18px;background:#25191d;border:1px solid #66303a;border-radius:8px;margin:16px 0}.editor-confirm button{margin-right:10px}.editor-confirm p{font-size:13px;margin-bottom:12px}
</style>
