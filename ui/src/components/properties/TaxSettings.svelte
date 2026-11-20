<script lang="ts">
import {onMount} from 'svelte'
import {SendNUI} from '@utils/SendNUI'
import {t} from '@utils/i18n'
export let propertyId
let values:any=null,base:any=null,busy=false,message=''
const fields=[['luz','Luz'],['agua','Água'],['iptu','IPTU'],['security','Segurança']]
async function load(){const r=await SendNUI('taxSettings',{property_id:propertyId,action:'list'});if(r?.success){values=r.values;base=JSON.parse(JSON.stringify(values))}else message=r?.message||t('Não foi possível carregar.')}
async function save(){busy=true;try{const r=await SendNUI('taxSettings',{property_id:propertyId,action:'save',input:{base,values}});if(r?.success){values=r.values;base=JSON.parse(JSON.stringify(values));message=t('Salvo.')}else message=r?.message||t('Não foi possível salvar.')}finally{busy=false}}
onMount(()=>{void load()})
</script>
<div class="tax-settings"><h2>{t('Cobranças do imóvel')}</h2><p>{t('A cobrança recorrente de segurança é definida em cada imóvel e começa após a contratação da segurança monitorada.')}</p>{#if values}<div class="tax-grid">{#each fields as [key,label]}<div><h3>{t(label)}</h3><label>{t('Valor da cobrança (R$)')}<input type="number" min="0" max="2000000000" step="1" bind:value={values[key].amount}/></label><label>{t('Cobrar a cada (dias)')}<input type="number" min="1" max="3650" step="1" bind:value={values[key].intervalDays}/></label></div>{/each}</div><button type="button" disabled={busy} on:click={save}>{t('Salvar cobranças')}</button>{/if}{#if message}<p role="status">{message}</p>{/if}</div>
<style>.tax-settings{padding:24px 0;border-bottom:1px solid #333}.tax-settings p{color:#aaa;font-size:12px;margin:12px 0}.tax-grid{display:grid;grid-template-columns:repeat(2,1fr);gap:15px}.tax-grid label{display:block;margin:8px 0;font-size:12px}.tax-grid input{display:block;background:#111;border:1px solid #333;color:#eee;padding:10px;width:100%}.tax-settings button{background:#ff7a1a;padding:10px;color:#111;margin-top:14px;border-radius:6px}</style>
