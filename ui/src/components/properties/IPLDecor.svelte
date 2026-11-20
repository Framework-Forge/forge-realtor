<script lang="ts">
 import {onMount,onDestroy} from 'svelte'
 import {SendNUI} from '@utils/SendNUI'
 import {iplLabel} from '@utils/iplLabels'
 import {t,language} from '@utils/i18n'
 export let propertyId:any
 let buying=false,pendingReload=false
 let data:any=null,selection:Record<string,string>={},busy=false,message='',quote:any=null,account='bank',search=''
 const money=(v:number)=>Number(v||0).toLocaleString(language,{style:'currency',currency:'BRL'})
 const label=iplLabel
 async function load(){busy=true;try{const r=await SendNUI('ownerIPL',{property_id:propertyId});if(r?.success){data=r;selection={...r.record.selection};quote=null}else message=r?.message||t('Personalização indisponível.')}catch{message=t('Falha de comunicação.')}finally{busy=false}}
 async function change(group:string,value:string){busy=true;quote=null;const old={...selection};selection={...selection,[group]:value};try{const r=await SendNUI('previewIPL',{property_id:propertyId,selection});if(!r?.success){selection=old;message=t('Não foi possível aplicar a prévia.')}}catch{selection=old;message=t('Falha de comunicação.')}finally{busy=false}}
 async function review(){busy=true;message='';try{const r=await SendNUI('quoteIPL',{property_id:propertyId,selection,revision:data.record.revision});if(r?.success)quote=r;else message=r?.message||t('Falha de comunicação.')}catch{message=t('Falha de comunicação.')}finally{busy=false}}
 async function buy(){if(busy||!quote)return;busy=true;buying=true;message='';const payment=account;try{const r=await SendNUI('buyIPL',{property_id:propertyId,token:quote.token,account:payment});message=r?.message||t('Falha de comunicação.');if(r?.success){data.record=r.record;data.balances=r.balances||data.balances;selection={...r.record.selection};quote=null}}catch{message=t('Falha de comunicação.')}finally{busy=false;buying=false;if(pendingReload){pendingReload=false;await load()}}}
 async function cancel(){await SendNUI('cancelIPL');await load()}
 function changed(e:MessageEvent){if(e.data?.action==='iplDecorChanged'&&String(e.data.data?.id)===String(propertyId)){if(buying){pendingReload=true;return}quote=null;void load()}}
 onMount(()=>{void load();window.addEventListener('message',changed)})
 onDestroy(()=>{window.removeEventListener('message',changed);void SendNUI('cancelIPL')})
 $: groups=(data?.groups||[]).filter(g=>label(g.id).toLowerCase().includes(search.toLowerCase()))
 $: total=(data?.groups||[]).reduce((sum,g)=>sum+(selection[g.id]!==data.record.selection[g.id]?(g.options.find(o=>o.id===selection[g.id])?.price||0):0),0)
</script>
<div class="decor"><header><div><h2>{t('Personalizar IPL')}</h2><p>{t('Experimente os acabamentos. O pagamento acontece somente ao confirmar a compra.')}</p></div><strong>{money(total)}</strong></header>
{#if message}<p role="status">{message}</p>{/if}
{#if data}<input class="search" aria-label={t('Buscar categoria')} placeholder={t('Buscar categoria')} bind:value={search}/>
<div class="groups">{#each groups as group}<section><label for={'decor-'+group.id}>{label(group.id)}</label><select id={'decor-'+group.id} disabled={busy} value={selection[group.id]||''} on:change={e=>change(group.id,e.currentTarget.value)}><option value="" disabled>{t('Visual atual')}</option>{#each group.options as o}<option value={o.id}>{label(o.id)} · {money(o.price)}</option>{/each}</select><small>{group.options.length} {t('opções disponíveis')}</small></section>{/each}</div>
{#if !data.groups.length}<p>{t('Este interior não possui opções de personalização no provedor instalado.')}</p>{/if}
<footer><button disabled={busy} on:click={cancel}>{t('Descartar prévia')}</button><button disabled={busy||!data.groups.length} on:click={()=>SendNUI('inspectIPL')}>{t('Ver no ambiente')}</button><button class="primary" disabled={busy||!data.groups.length} on:click={review}>{t('Salvar e revisar valor')}</button></footer>{/if}
{#if quote}<div class="confirmation" role="alertdialog" aria-label={t('Confirmar compra')}><h3>{t('Confirmar compra')}</h3>{#if message}<p role="alert">{message}</p>{/if}<p>{quote.count} {t('alterações')} · <strong>{money(quote.total)}</strong></p><p>{t('Pagamento')}</p><div class="payment-options">{#each [{id:'bank',label:'Banco',icon:'fa-credit-card'},{id:'cash',label:'Dinheiro',icon:'fa-money-bill-wave'}] as method}<button type="button" disabled={busy} class:selected={account===method.id} aria-pressed={account===method.id} on:click={()=>account=method.id}><i class={'fas '+method.icon}></i> {t(method.label)}{#if data.balances}<small>{money(data.balances[method.id])}</small>{/if}</button>{/each}</div><button type="button" disabled={busy} on:click={()=>quote=null}>{t('Cancelar')}</button><button type="button" class="primary" disabled={busy} on:click={buy}>{t('Concordar e pagar')}</button></div>{/if}</div>
<style>
.payment-options{display:flex;gap:10px}.payment-options button.selected{border-color:#ff7a1a;background:#3c2818;color:#ffad66}
.decor{position:relative}header{display:flex;justify-content:space-between;gap:20px;align-items:center}h2{font-size:23px;margin-bottom:8px}p,small{color:#aaa;font-size:12px;line-height:1.6}header>strong{color:#ff9a35;font-size:22px;white-space:nowrap}.search{margin:20px 0;width:100%}.groups{display:grid;grid-template-columns:repeat(auto-fit,minmax(260px,1fr));gap:12px}section{background:#18181d;border:1px solid #34343c;border-radius:10px;padding:16px}label{display:block;font-size:13px;margin-bottom:10px}select,input{width:100%;background:#101014;color:#eee;border:1px solid #3b3b43;border-radius:7px;padding:10px;font:inherit}small{display:block;margin-top:8px}footer{position:sticky;bottom:-24px;background:#111114;padding:16px 0;display:flex;justify-content:flex-end;gap:10px;margin-top:22px}button{border:1px solid #37373f;border-radius:7px;padding:11px 16px;background:#222228;color:#eee;font-size:12px}button:disabled{opacity:.4}.primary{background:#ff7a1a;color:#17100b;border-color:#ff7a1a}.confirmation{position:sticky;bottom:12px;padding:22px;border:1px solid #ff7a1a;background:#202025;border-radius:12px;box-shadow:0 0 25px #0008}.confirmation h3{font-size:18px}.confirmation button{margin:14px 8px 0 0}
</style>
