<script lang="ts">
import { t } from '@utils/i18n'

 import {onMount} from 'svelte'
 import {SendNUI} from '@utils/SendNUI'
 export let propertyId
 export let saving=false
 let baseline={},doors=[],busy=false,error='',pending=false,confirmDelete=null
 async function refresh(){const r=await SendNUI('propertyDoors',{property_id:propertyId});if(r?.success){doors=r.doors || [];baseline=Object.fromEntries(doors.map(d=>[d.id,{description:d.description || '',maxDistance:d.maxDistance,autolock:d.autolock || 0,locked:d.state===1}]));pending=r.pending}else error=r?.message || t("Não foi possível carregar as trancas.")}
 function patch(d){const base=baseline[d.id];if(!base)return null;const current={description:d.description || '',maxDistance:d.maxDistance,autolock:d.autolock || 0,locked:d.state===1};const delta={id:d.id,base};let changed=false;for(const key of Object.keys(current)){if(current[key]!==base[key]){delta[key]=current[key];changed=true}}return changed?delta:null}
 async function action(action,index=null,input=null){
  busy=true;error=''
  try{
   const door=doors.find(d=>d.index===index)
   const data=action==='save'?patch(door):{id:door?.id}
   if(action==='save'&&!data)return
   const r=await SendNUI('propertyDoors',{property_id:propertyId,action,index,input:data})
   if(!r?.success){error=r?.message || t("Operação recusada.");return}
   await refresh()
  }catch(_){error=t("Falha de comunicação.")}finally{busy=false;confirmDelete=null}
 }
 async function create(){busy=true;error='';try{const r=await SendNUI('createPropertyDoor',{property_id:propertyId});if(!r?.success&&!r?.cancelled)error=r?.message || t("Falha na criação.");await refresh()}catch(_){error=t("Falha de comunicação.")}finally{busy=false}}
 export async function saveAll(){
   if(busy) return {success:false,message:t("Aguarde a operação das trancas.")}
   busy=true;error=''
   try{
    for(const d of doors){
     if(!d.id) return {success:false,message:t("Recrie as trancas ausentes antes de salvar.")}
     const input=patch(d);if(!input)continue
     const r=await SendNUI('propertyDoors',{property_id:propertyId,action:'save',index:d.index,input})
     if(!r?.success){error=r?.message || t("Não foi possível salvar a tranca.");return {success:false,message:error}}
    }
    await refresh()
    return {success:true}
   }catch(_){return {success:false,message:t("Falha ao salvar as trancas.")}}finally{busy=false}
 }
 onMount(()=>{void refresh()})
</script>
<section class="door-editor"><header><h3>{t("Trancas do imóvel")}</h3><button type="button" disabled={saving || busy} on:click={refresh}>{t("Atualizar lista")}</button><button type="button" disabled={saving || busy} on:click={create}>{t("+ Criar tranca")}</button>{#if pending}<button type="button" disabled={saving || busy} on:click={()=>action('retry')}>{t("Recriar pendentes")}</button>{/if}</header>
<p>{t("Selecione uma porta no ambiente ao criar. As edições permanecem neste tablet.")}</p>{#if error}<p role="alert">{error}</p>{/if}
<div class="table-scroll"><table><thead><tr><th>{t("Porta / descrição")}</th><th>{t("Distância (m)")}</th><th>{t("Tranca automática (s)")}</th><th>{t("Trancada")}</th><th>{t("Ações")}</th></tr></thead><tbody>
{#each doors as door}<tr><td><small>{door.name}</small><input aria-label={t("Descrição da porta ")+door.index} maxlength="80" bind:value={door.description}/></td><td><input aria-label={t("Distância da porta ")+door.index} type="number" min="0.1" max="10" step="any" bind:value={door.maxDistance}/></td><td><input aria-label={t("Tranca automática ")+door.index} type="number" min="0" max="3600" bind:value={door.autolock}/></td><td><input aria-label={t("Trancada ")+door.index} type="checkbox" checked={door.state===1} on:change={e=>door.state=e.currentTarget.checked?1:0}/></td><td><button type="button" disabled={saving || busy || !door.id} on:click={()=>action('save',door.index,{...door,locked:door.state===1})}>{t("Salvar")}</button><button type="button" disabled={saving || busy} on:click={()=>confirmDelete=door.index}>{t("Excluir")}</button>{#if confirmDelete===door.index}<span>{t("Excluir esta tranca?")}</span><button type="button" disabled={saving || busy} on:click={()=>action('delete',door.index)}>{t("Confirmar exclusão")}</button><button type="button" on:click={()=>confirmDelete=null}>{t("Cancelar")}</button>{/if}</td></tr>{/each}
{#if !doors.length}<tr><td colspan="5">{t("Nenhuma tranca cadastrada.")}</td></tr>{/if}</tbody></table></div></section>
<style>.door-editor{padding:16px;border:1px solid #333;border-radius:8px;margin:15px 0}.door-editor header{display:flex;gap:12px;align-items:center}.door-editor p,small{color:#999;font-size:12px}small{display:block}table{width:100%;font-size:12px}td,th{padding:8px;text-align:left}input{max-width:170px}td:nth-child(2) input,td:nth-child(3) input{width:85px}button{padding:8px;background:#ff7a1a;border-radius:5px;margin:3px;color:#111}.table-scroll{overflow:auto}</style>
