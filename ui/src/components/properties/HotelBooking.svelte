<script lang="ts">
 import {onMount,onDestroy} from 'svelte'
 import {SendNUI} from '@utils/SendNUI'
 import {language} from '@utils/i18n'
 export let propertyId:number
 export let initialState:any=null
 let state:any=null,quote:any=null,busy=false,message='',unit='hour',quantity=1,account='bank',disposed=false,now=0
 const money=(n:any)=>Number(n||0).toLocaleString(language,{style:'currency',currency:'BRL'})
 const date=(n:any)=>new Date(Number(n)*1000).toLocaleString(language)
 const request=(action:string,input:any={})=>SendNUI('hotelStay',{action,property_id:propertyId,input})
 $: activeStay=Boolean(state?.access && state?.stay)
 $: canExtend=activeStay && state.holder === true
 async function refresh(){busy=true;quote=null;message='';try{const r=await request('state');if(!disposed){state=r;now=Number(r?.now)||Math.floor(Date.now()/1000);if(!r?.success)message=r?.message||'Não foi possível consultar o quarto.'}}catch{message='Falha de comunicação. Tente novamente.'}finally{busy=false}}
 function changed(){quote=null;message=''}
 async function review() {
   if (busy) return
   busy=true
   message=''
   quote=null
   try {
     const result=await request('quote',{unit,quantity,extend:canExtend})
     if (disposed) return
     if (result?.success) {
       quote=result.quote
       state={...state,balances:result.balances||state.balances}
       now=Number(result.now)||now
     } else {
       message=result?.message||'Não foi possível cotar a hospedagem.'
     }
   } catch {
     message='Falha de comunicação. Tente novamente.'
   } finally {
     busy=false
   }
 }
 async function pay() {
   if (busy || !quote) return
   busy=true
   message=''
   const token=quote.token
   quote=null
   try {
     const result=await request('confirm',{token,account})
     if (disposed) return
     if (result?.success && result.stay) {
       state={...state,available:false,access:true,holder:true,stay:result.stay}
       message=result.message||'Hospedagem confirmada. Seu acesso já está liberado.'
     } else if (result?.success) {
       state=null
       message=result.message||'Hospedagem confirmada. Atualize para consultar seu acesso.'
     } else {
       message=result?.message||'Pagamento não confirmado. Atualize a hospedagem antes de tentar novamente.'
     }
   } catch {
     state=null
     message='Não foi possível confirmar o resultado. Atualize a hospedagem antes de tentar novamente.'
   } finally {
     busy=false
   }
 }
 onMount(()=>{
   if (initialState?.success) {
     state=initialState
     now=Number(initialState.now)||Math.floor(Date.now()/1000)
   } else {
     void refresh()
   }
 })
 onDestroy(()=>disposed=true)
</script>
<section class="booking" aria-label="Reservar hospedagem">
 <h2>Hospedagem</h2>
 <p>Horas e diárias em tempo real. Cada diária dura 24 horas. A estadia começa após o pagamento e continua durante desconexões e reinícios.</p>
 {#if message}<p role="status" class="notice">{message}</p>{/if}
 {#if !state?.success}<button disabled={busy} on:click={refresh}>{busy?'Consultando…':'Atualizar disponibilidade'}</button>
 {:else if activeStay}
 <h3>Seu acesso ao quarto está liberado</h3>
 <p>Válido até <strong>{date(state.stay.expires_at)}</strong>. A entrada é pela recepção do hotel.</p>
 <div class="actions">
  <button disabled={busy} on:click={refresh}>Atualizar hospedagem</button>
 </div>
 {:else if !state.available}<p>Este quarto está indisponível para reserva.</p><button disabled={busy} on:click={refresh}>Atualizar disponibilidade</button>
 {/if}
 {#if state?.success && (state.available || canExtend)}
 <div class="rates"><span>Valor à hora: <strong>{money(state.hourly_rate)}</strong></span><span>Valor da diária (24 horas): <strong>{money(state.daily_rate)}</strong></span></div>
 <div class="fields"><label>Período<select aria-label="Período" bind:value={unit} disabled={busy} on:change={changed}><option value="hour">Hora</option><option value="day">Diária (24 horas)</option></select></label><label>Quantidade<input type="number" min="1" max={unit==='day'?30:720} step="1" bind:value={quantity} disabled={busy} on:input={changed}/></label></div>
 <button class="primary" disabled={busy||!Number.isInteger(quantity)||quantity<1||quantity>(unit==='day'?30:720)} on:click={review}>{busy?'Aguarde…':canExtend?'Revisar prorrogação':'Revisar reserva'}</button>
 {#if quote}
 <div class="confirmation">
  <h3>{quote.expires_at?'Confirmar prorrogação':'Confirmar hospedagem'}</h3>
  <p>{quote.quantity} {quote.unit==='day'?'diária(s)':'hora(s)'} · <strong>{money(quote.total)}</strong></p>
  <p>{quote.expires_at?'O tempo será somado ao vencimento atual. Novo término previsto':'A estadia começa após o pagamento. Término previsto'} <strong>{date(quote.expires_at ?? now+Number(quote.seconds))}</strong>.</p>
  <p>Ao vencer, o acesso termina e você será conduzido à recepção se estiver no quarto.</p>
  <label>Forma de pagamento<select aria-label="Forma de pagamento" bind:value={account} disabled={busy}><option value="bank">Banco · {money(state.balances?.bank)}</option><option value="cash">Dinheiro · {money(state.balances?.cash)}</option></select></label>
  <div class="actions"><button disabled={busy} on:click={()=>quote=null}>Cancelar</button><button class="primary" disabled={busy} on:click={pay}>{busy?'Processando…':'Concordar e pagar '+money(quote.total)}</button></div>
 </div>
 {/if}
 {/if}
</section>
<style>
.booking{border-top:1px solid #34343c;margin-top:20px;padding-top:20px;color:#eee}.booking h2{font-size:20px;margin:0 0 12px}.booking h3{font-size:16px;margin:8px 0}.booking p{font-size:12px;line-height:1.6;color:#b6b6be;margin:10px 0}.rates,.fields,.actions{display:flex;gap:14px;flex-wrap:wrap}.rates{flex-direction:column;color:#ff9a35;margin:16px 0}.fields>label{flex:1;min-width:150px}label{display:block;font-size:12px;margin:10px 0}select,input{display:block;width:100%;margin-top:7px;border:1px solid #41414a;border-radius:6px;padding:10px;background:#16161b;color:#fff}button{padding:11px 15px;background:#292930;border:1px solid #44444b;border-radius:6px;color:#eee;cursor:pointer}button.primary{background:#ff7a1a;border-color:#ff7a1a;color:#17100a}button:disabled{opacity:.5;cursor:default}.confirmation{padding:18px;border:1px solid #c17530;border-radius:9px;margin-top:18px}.notice{padding:12px;background:#29241e;border-radius:6px}
</style>
