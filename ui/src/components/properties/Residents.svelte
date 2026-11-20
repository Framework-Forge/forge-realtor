<script lang="ts">
 import {onMount} from 'svelte'
 import {REALTOR_BOSS,SHELLS} from '@store/stores'
 import {t,language} from '@utils/i18n'
 import {categories,categoryLabel} from '@utils/categories'
 import {SendNUI} from '@utils/SendNUI'

 export let editProperty:(id:string)=>void
 let rows:any[]=[], people:any[]=[], selected:any=null
 let loading=true, busy=false, search='', category='', error='', notice=''
 let request=0, stayId:string|null=null, expiresAt:number|null=null
 let confirmation:{action:string;person:any}|null=null
 const roleNames={owner:'Proprietário',admin:'Administrador',key:'Portador de chave',holder:'Titular da hospedagem',guest:'Hóspede convidado',visitor:'Visitante'}

 function interior(p:any,shells:any){
   if(p.shell==='mlo') return 'MLO'
   return (p.interior_type==='ipl' || shells?.[p.shell]?.ipl ? 'IPL' : 'Shell')+(p.shell?' · '+p.shell:'')
 }
 function location(p:any){
   const unit=p.unit_number && t('Unidade {0} · Andar {1}',[p.unit_number,p.unit_floor ?? 0])
   return [p.enterprise_name,unit,p.street || p.apartment,p.region].filter(Boolean).join(' · ')
 }
 $: filtered=rows.filter(p=>(!category||p.category===category) &&
   [p.property_id,location(p),p.ownerName,p.shell,interior(p,$SHELLS)].join(' ').toLowerCase().includes(search.trim().toLowerCase()))

 async function load(){
   loading=true;error=''
   try{
     const result=await SendNUI('propertyResidents',{action:'list'})
     rows=result?.success && Array.isArray(result.properties) ? result.properties : []
     if(!result?.success) error=result?.message||t('Não foi possível carregar os imóveis.')
   }catch(_){error=t('Falha de comunicação.')}
   finally{loading=false}
 }
 onMount(load)

 function back(){
   request++;selected=null;people=[];confirmation=null;error='';notice=''
   void load()
 }
 async function details(property:any){
   const token=++request
   selected=property;loading=true;error='';people=[];stayId=null;expiresAt=null
   try{
     const result=await SendNUI('propertyResidents',{action:'details',property_id:property.property_id})
     if(token!==request)return
     if(result?.success){
       people=Array.isArray(result.people)?result.people:[]
       stayId=result.stay_id;expiresAt=result.expires_at
     } else error=result?.message||t('Não foi possível carregar os moradores.')
   }catch(_){if(token===request)error=t('Falha de comunicação.')}
   finally{if(token===request)loading=false}
 }
 async function confirm(){
   if(!confirmation||!selected||busy)return
   const {action,person}=confirmation
   const property=selected
   busy=true;error='';notice=''
   try{
     const result=await SendNUI('propertyResidents',{action,property_id:property.property_id,citizenid:person.citizenid,stay_id:stayId})
     if(!result?.success){error=result?.message||t('Não foi possível concluir a operação.');return}
     confirmation=null
     notice=result.message||t('Alteração aplicada.')
     await details(property)
   }catch(_){error=t('Falha de comunicação.')}
   finally{busy=false}
 }
 function revokeLabel(person:any){
   return person.roles.includes('holder')?'Encerrar hospedagem':person.roles.includes('guest')?'Revogar chave da estadia':'Revogar acesso'
 }
</script>

<section class="residents">
 {#if selected}
   <header>
     <div><h1>{t('Moradores do imóvel')} #{selected.property_id}</h1><p>{location(selected)}</p>
       <p>{categoryLabel(selected)} · {interior(selected,$SHELLS)}</p></div>
     <div class="actions">
       {#if $REALTOR_BOSS}<button class="primary" disabled={busy} on:click={()=>editProperty(String(selected.property_id))}>{t('Editar imóvel')}</button>{/if}
       <button disabled={busy||loading} on:click={()=>details(selected)}>{t('Atualizar')}</button>
       <button disabled={busy} on:click={back}>{t('Voltar aos imóveis')}</button>
     </div>
   </header>
   {#if selected.description}<p class="description">{selected.description}</p>{/if}
   {#if expiresAt}<p>{t('Hospedagem até {0}',[new Date(expiresAt*1000).toLocaleString(language)])}</p>{/if}
   {#if notice}<p class="notice" role="status">{notice}</p>{/if}
   {#if error}<p class="error" role="alert">{error}</p>{/if}
   {#if confirmation}
     <div class="confirm">
       <p>{confirmation.action==='eject' ? t('Retirar {0} do imóvel agora?', [confirmation.person.name])
          : confirmation.person.roles.includes('holder') ? t('Encerrar a hospedagem de {0} e liberar o quarto? O pagamento efetuado será mantido.',[confirmation.person.name])
          : t('Revogar o acesso de {0} a este imóvel?', [confirmation.person.name])}</p>
       <div class="actions"><button class="danger" disabled={busy} on:click={confirm}>{t('Confirmar')}</button>
       <button disabled={busy} on:click={()=>confirmation=null}>{t('Cancelar')}</button></div>
     </div>
   {/if}
   <div class="table-wrap">
     <table><thead><tr><th>{t('Personagem')}</th><th>{t('Vínculo')}</th><th>{t('Presença')}</th><th>{t('Ações')}</th></tr></thead><tbody>
     {#each people as person (person.citizenid)}
       <tr><td><strong>{person.name}</strong><small>{person.citizenid}</small></td>
       <td>{person.roles.map(role=>t(roleNames[role]||role)).join(' · ')}</td>
       <td>{t(person.inside?'Dentro do imóvel':person.online?'Conectado':'Desconectado')}</td>
       <td><div class="actions">
         {#if $REALTOR_BOSS && person.inside}<button disabled={busy} on:click={()=>confirmation={action:'eject',person}}>{t('Retirar do imóvel')}</button>{/if}
         {#if $REALTOR_BOSS && !person.roles.includes('owner') && person.roles.some(role=>['admin','key','holder','guest'].includes(role))}
           <button class="danger" disabled={busy} on:click={()=>confirmation={action:'revoke',person}}>{t(revokeLabel(person))}</button>
         {/if}
       </div></td></tr>
     {:else}
       <tr><td colspan="4" class="empty">{t(loading?'Carregando moradores…':error?'Consulta indisponível.':'Sem moradores, hóspedes ou visitantes.')}</td></tr>
     {/each}
     </tbody></table>
   </div>
 {:else}
   <header><h1>{t('Moradores')}</h1><button disabled={loading} on:click={load}>{t('Atualizar')}</button></header>
   <div class="filters">
     <input aria-label={t('Buscar imóvel ou proprietário')} placeholder={t('Buscar imóvel ou proprietário')} bind:value={search}/>
     <select aria-label={t('Categoria do imóvel')} bind:value={category}>
       <option value="">{t('Todas as categorias')}</option>
       {#each categories as {id,label}}<option value={id}>{label}</option>{/each}
     </select>
   </div>
   {#if error}<p class="error" role="alert">{error}</p>{/if}
   <div class="table-wrap">
     <table><thead><tr><th>{t('Imóvel')}</th><th>{t('Interior')}</th><th>{t('Proprietário')}</th><th>{t('Ações')}</th></tr></thead><tbody>
     {#each filtered as property (property.property_id)}
       <tr><td><strong>#{property.property_id} · {location(property) || t('Imóvel')}</strong><small>{categoryLabel(property)}</small></td>
       <td>{interior(property,$SHELLS)}</td>
       <td>{property.owner ? property.ownerName : '—'}</td>
       <td><button aria-label={t('Ver moradores do imóvel {0}',[property.property_id])} on:click={()=>details(property)}>{t('Ver moradores')}</button></td></tr>
     {:else}
       <tr><td colspan="4" class="empty">{t(loading?'Carregando imóveis…':error?'Consulta indisponível.':'Nenhum imóvel encontrado.')}</td></tr>
     {/each}
     </tbody></table>
   </div>
 {/if}
</section>
<style>
 .residents{height:100%;box-sizing:border-box;padding:28px;overflow:auto;color:#eee;font-size:13px}
 header{display:flex;align-items:flex-start;justify-content:space-between;gap:16px;margin-bottom:20px}
 h1{font-size:24px;margin:0 0 6px}p{margin:6px 0;color:#acacbc}.description{margin-bottom:16px}
 .filters,.actions{display:flex;flex-wrap:wrap;gap:8px}.filters{margin-bottom:16px}.filters input{flex:1;min-width:195px}
 button,input,select{font:inherit;color:inherit;background:#19191d;border:1px solid #37373d;border-radius:7px;padding:9px 12px}
 button{cursor:pointer}button:disabled{opacity:.5;cursor:default}button:hover:not(:disabled){border-color:#ff7a1a}
 .primary{background:#ff7a1a;color:#17120d;border-color:#ff7a1a}.danger{color:#ffb1af;border-color:#793c42}
 .table-wrap{overflow:auto;border:1px solid #33333b;border-radius:8px}
 table{width:100%;border-collapse:collapse;text-align:left}th,td{padding:12px;border-bottom:1px solid #303036}
 th{background:#202025}td{background:#151519}tr:last-child td{border-bottom:0}small{display:block;color:#aaa;margin-top:4px}
 .empty{text-align:center;color:#aaa}.error{color:#ffb1af}.notice{color:#78dba3}
 .confirm{padding:10px 14px;background:#25191a;border:1px solid #793c42;border-radius:8px;margin:10px 0}
</style>
