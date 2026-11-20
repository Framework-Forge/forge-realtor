<script lang="ts">
import {onMount} from 'svelte'
import {SendNUI} from '@utils/SendNUI'
import {t} from '@utils/i18n'
let values:any=null,busy=false,message=''
const fields=[['alarmPrice','Alarme residencial'],['securityPrice','Segurança monitorada'],['keyPrice','Emissão da chave:'],['adminPrice','Acesso administrativo'],['transferTaxPercent','Imposto de transferência (%)']]
async function load(){const r=await SendNUI('servicePrices',{action:'list'});if(r?.success)values=r.settings;else message=r?.message||t('Não foi possível carregar.')}
async function save(){busy=true;try{const r=await SendNUI('servicePrices',{action:'save',input:values});if(r?.success){values=r.settings;message=t('Salvo.')}else message=r?.message||t('Não foi possível salvar.')}finally{busy=false}}
onMount(()=>{void load()})
</script>
<section class="prices"><h1>{t('Serviços e taxas')}</h1><p>{t('Defina os preços de contratação e o imposto descontado do vendedor na transferência.')}</p>{#if message}<p role="status">{message}</p>{/if}{#if values}<form on:submit|preventDefault={save}>{#each fields as [key,label]}<label>{t(label)}<input type="number" min="0" max={key==='transferTaxPercent'?100:2000000000} step={key==='transferTaxPercent'?'any':'1'} required bind:value={values[key]}/></label>{/each}<p>{t('A cobrança recorrente de segurança é definida em cada imóvel e começa após a contratação da segurança monitorada.')}</p><button disabled={busy}>{t('Salvar')}</button></form>{/if}</section>
<style>.prices{padding:28px;max-width:850px}.prices h1{font-size:24px}.prices p{color:#aaa;margin:14px 0;font-size:13px}.prices label{display:block;margin:18px 0}.prices input{display:block;width:100%;background:#17171b;border:1px solid #444;color:#eee;padding:12px;border-radius:6px}.prices button{background:#ff7a1a;color:#111;padding:12px 25px;border-radius:6px}</style>
