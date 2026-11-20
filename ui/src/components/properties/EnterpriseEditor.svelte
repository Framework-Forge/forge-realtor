<script lang="ts">
 import {t} from '@utils/i18n'
 import {onMount} from 'svelte'
 import {SendNUI} from '@utils/SendNUI'
 export let category='apartment', enterprise_id:number|false=false, unit_number='', unit_floor:number=0
 export let hourly_rate:number=0, daily_rate:number=0, hotel_entry:'reception'|'door'|null=null, legacy=false
 let enterprises:any[]=[],draft:any=null,error='',busy=false,enterpriseName=''
 $: kind=category==='hotel'?'hotel':'condominium'
 $: available=enterprises.filter(e=>e.kind===kind)
 $: selected=available.find(e=>Number(e.id)===Number(enterprise_id))
 $: enterpriseName=selected?.name||''
 $: forced=selected?.access_data?.force_reception===true
 async function load(){try{const r=await SendNUI('enterprises',{action:'list'});if(r?.success)enterprises=Array.isArray(r.enterprises)?r.enterprises:[];else error=r?.message||'Não foi possível carregar.'}catch(_){error='Falha de comunicação.'}}
 onMount(load)
 function edit(existing:any=null){error='';draft=existing?JSON.parse(JSON.stringify(existing)):{kind,name:'',access_data:{x:0,y:0,z:0,heading:0}}}
 async function position(laser=false){
  busy=true;error=''
  try {
   const point=await SendNUI('enterprisePosition',{laser})
   if(point?.cancelled) return
   if(!Number.isFinite(point?.x)){error=point?.error||t('Não foi possível capturar a posição.');return}
   draft={...draft,access_data:{...draft.access_data,...point}}
  } catch (_) {error=t('Não foi possível capturar a posição.')}
  finally {busy=false}
 }
 async function save(remove=false){
  if(busy)return
  busy=true;error=''
  try{const r=await SendNUI('enterprises',{action:remove?'delete':'save',input:draft});if(!r?.success){error=r?.message||'Não foi possível salvar.';return}enterprise_id=remove?false:r.id;draft=null;await load()}
  catch(_){error='Falha de comunicação.'}finally{busy=false}
 }
</script>
<section class="enterprise" aria-label="Empreendimento e unidade">
 <h3>{kind==='hotel'?'Hotel e quarto':'Condomínio e apartamento'}</h3>
 {#if legacy&&!enterprise_id}<p>Imóvel existente sem vínculo. Você pode manter o cadastro atual ou vinculá-lo a um empreendimento.</p>{/if}
 <div class="selection"><label>{kind==='hotel'?'Hotel':'Condomínio'}<select bind:value={enterprise_id} disabled={busy}><option value={false}>{legacy?'Manter sem vínculo':'Selecione'}</option>{#each available as item}<option value={item.id}>{item.name}</option>{/each}</select></label>
 <button type="button" on:click={()=>edit()} disabled={busy}>Novo {kind==='hotel'?'hotel':'condomínio'}</button><button type="button" on:click={()=>edit(selected)} disabled={busy||!selected}>Editar empreendimento</button></div>
 {#if enterprise_id||!legacy}<div class="fields"><label>Número da unidade<input maxlength="32" bind:value={unit_number} required/></label><label>Andar<input type="number" step="1" min="-1000" max="1000" bind:value={unit_floor} required/></label>
 {#if kind==='hotel'}<label>Preço por hora real (R$)<input type="number" min="1" max="2000000000" step="1" bind:value={hourly_rate} required/></label><label>Preço por diária de 24 horas reais (R$)<input type="number" min="1" max="2000000000" step="1" bind:value={daily_rate} required/></label>{/if}</div>{/if}
 {#if kind==='hotel' && enterprise_id}
 <label>{t('Target de entrada do quarto')}
 <select value={forced?'reception':hotel_entry || 'reception'} disabled={busy||forced}
  on:change={e=>hotel_entry=e.currentTarget.value==='door'?'door':'reception'}>
  <option value="reception">{t('Usar o Target do hotel')}</option>
  <option value="door">{t('Usar o Target de cada porta cadastrada')}</option>
 </select></label>
 {#if forced}<p>{t('Este hotel usa a recepção para todos os quartos.')}</p>{/if}
 {/if}
 {#if enterpriseName}<p>{enterpriseName} · Unidade {unit_number||'pendente'} · Andar {unit_floor}</p>{/if}
 {#if draft}<div class="draft"><h4>{draft.id?'Editar empreendimento':'Novo empreendimento'}</h4><label>Nome<input maxlength="100" bind:value={draft.name}/></label><p>Defina a localização de referência do empreendimento.</p><div class="actions">
 <button type="button" disabled={busy} on:click={()=>position()}>{t('Usar posição atual')}</button>
 {#if kind==='hotel'}<button type="button" disabled={busy} on:click={()=>position(true)}>{t('Marcar com laser')}</button>{/if}
 </div>
 {#if kind==='hotel'}<label class="checkbox"><input type="checkbox" bind:checked={draft.access_data.force_reception}/> {t('Forçar o Target do hotel para todos os quartos')}</label>{/if}<div class="fields">{#each ['x','y','z','heading'] as key}<label>{key==='heading'?'Direção (graus)':key.toUpperCase()}<input type="number" step="any" bind:value={draft.access_data[key]}/></label>{/each}</div><div class="actions"><button type="button" disabled={busy} on:click={()=>save()}>Salvar empreendimento</button>{#if draft.id}<button type="button" disabled={busy} on:click={()=>save(true)}>Excluir empreendimento vazio</button>{/if}<button type="button" disabled={busy} on:click={()=>draft=null}>Cancelar</button></div></div>{/if}
 {#if error}<p class="error" role="alert">{error}</p>{/if}
</section>
<style>
 .checkbox{flex-direction:row;align-items:center;margin-top:14px}.checkbox input{width:auto;accent-color:#ff7a1a}
 .enterprise{border:1px solid #303038;border-radius:8px;padding:18px;margin:14px 0;color:#eee}.enterprise h3{margin:0 0 14px;font-size:15px}.enterprise p{color:#a6a6b2;font-size:12px;line-height:1.5}.selection{display:flex;gap:10px;align-items:end;flex-wrap:wrap}.selection label{flex:1;min-width:180px}.fields{display:grid;grid-template-columns:repeat(auto-fit,minmax(155px,1fr));gap:12px;margin:14px 0}label{display:flex;flex-direction:column;gap:8px;font-size:12px}input,select{width:100%;box-sizing:border-box;background:#101012;color:#eee;border:1px solid #333;border-radius:6px;padding:10px}button{background:#ff7a1a;border:0;border-radius:6px;color:#17120d;padding:10px 12px;cursor:pointer;font-size:12px}button:disabled{opacity:.4;cursor:default}.draft{background:#19191d;padding:16px;border-radius:7px;margin-top:15px}.actions{display:flex;gap:10px;flex-wrap:wrap}.error{color:#ffb0b0!important}
</style>
