<script lang="ts">
 import {onMount} from 'svelte'
 import {SendNUI} from '@utils/SendNUI'
 import {t} from '@utils/i18n'
 export let propertyId:any
 export let saving=false
 let doors:any[]=[],base:any[]=[],shell='',busy=false,error=''
 async function load(){busy=true;try{const r=await SendNUI('propertyDoorPairs',{property_id:propertyId});if(r?.success){doors=r.doors||[];base=JSON.parse(JSON.stringify(doors));shell=r.shell;error=''}else error=r?.message||t('Falha de comunicação.')}catch(_){error=t('Falha de comunicação.')}finally{busy=false}}
 onMount(load)
 async function pick(index:number,inside:boolean){busy=true;try{const r=await SendNUI('pickDoorEndpoint',{shell,exterior:doors[0],initial:inside?doors[index]?.exit:null,inside});if(r?.point){doors=doors.map((d,i)=>i===index?(inside?{...d,exit:r.point}:{...r.point,exit:d.exit,origin:d.origin}):d)}}catch(_){error=t('Falha de comunicação.')}finally{busy=false}}
 export async function saveAll(){
  if(busy)return {success:false,message:t('Aguarde o posicionamento.')}
  if(doors.length&&JSON.stringify(doors)===JSON.stringify(base))return {success:true}
  if(!doors.length||doors.some(d=>!Number.isFinite(d.x)||!d.exit))return {success:false,message:t('Defina entradas e saídas distintas para todos os pares.')}
  const result=await SendNUI('propertyDoorPairs',{property_id:propertyId,action:'save',input:{base,doors}})
  if(result?.success){doors=result.doors;base=JSON.parse(JSON.stringify(doors))}
  return result||{success:false,message:t('Falha de comunicação.')}
 }
</script>
<div class="pairs"><header><h2>{t('Pares de entrada e saída')}</h2><button type="button" disabled={busy||saving||doors.length>=16} on:click={()=>doors=[...doors,{}]}>{t('Novo par')}</button></header>
<p>{t('Cada entrada leva somente à saída do mesmo par. Defina todos os pontos internos.')}</p>
{#each doors as door,index}<div class="pair"><strong>{t('Porta')} {String.fromCharCode(65+index)}</strong><button type="button" disabled={busy||saving} on:click={()=>pick(index,false)}>{t('Entrada')} · {Number.isFinite(door.x)?t('Refazer'):t('Definir')}</button><span>↔</span><button type="button" disabled={busy||saving||!Number.isFinite(doors[0]?.x)} on:click={()=>pick(index,true)}>{t('Saída')} · {door.exit?t('Refazer'):t('Definir')}</button><button type="button" disabled={busy||saving||doors.length===1} on:click={()=>{const origin=doors[0]?.origin;doors=doors.filter((_,i)=>i!==index);if(doors[0])doors[0].origin=origin}}>{t('Excluir')}</button></div>{/each}
{#if error}<p role="alert">{error}</p>{/if}
</div>
<style>.pairs{border:1px solid #303038;border-radius:8px;padding:18px;background:#17171c}.pairs header,.pair{display:flex;gap:12px;align-items:center;flex-wrap:wrap}.pairs header{justify-content:space-between}.pairs h2{font-size:15px}.pairs p{font-size:12px;color:#aaa;margin:12px 0}.pair{padding:12px 0;border-top:1px solid #303038}.pair strong{min-width:70px;font-size:13px}.pair button,.pairs header button{padding:9px 12px;border-radius:6px;background:#28252a;color:#eee;border:1px solid #474049;font-size:12px}.pair button:hover{border-color:#ff7a1a}button:disabled{opacity:.4}</style>
