<script lang="ts">
 import {onMount} from 'svelte'
 import {t} from '@utils/i18n'
 import {SendNUI} from '@utils/SendNUI'
 export let propertyId:any
 let points:any[]=[],revision=0,busy=false,error='',label='',selected=['hands']
 const names:Record<string,string>={hands:'Lavar as mãos',face:'Lavar o rosto',shower:'Tomar banho',pee:'Fazer xixi',poop:'Fazer cocô',flush:'Dar descarga'}
 const wet=(a:string)=>['hands','face','shower'].includes(a)
 function normalise(p:any){return {...p,actions:p.actions||(p.kind==='sink'?['hands','face']:p.kind==='toilet'?['pee','poop','flush']:['shower']),animations:p.animations||{},particles:Object.fromEntries(Object.entries(p.particles||{}).map(([a,e]:[string,any])=>[a,{...e,type:e.type||(a==='shower'?'shower':'tap')}]))}}
 async function load(){busy=true;try{const r=await SendNUI('hygienePoints',{property_id:propertyId});if(r?.success){points=(r.points||[]).map(normalise);revision=r.revision;error=''}else error=r?.message||t('Falha de comunicação.')}catch(_){error=t('Falha de comunicação.')}finally{busy=false}}
 onMount(load)
 async function add(){busy=true;error='';try{const r=await SendNUI('captureHygienePoint',{property_id:propertyId,stage:'marker'});if(r?.success)points=[...points,normalise({kind:'custom',label,actions:[...selected],coords:r.coords,space:r.space,heading:r.heading,distance:2,exactMarker:true})];else if(!r?.cancelled)error=r?.message||t('Falha de comunicação.')}catch(_){error=t('Falha de comunicação.')}finally{busy=false}}
 async function position(index:number,stage:string,action?:string){
  busy=true;error=''
  try{
   const p=points[index]
   const current=stage==='particle'?p.particles[action]:p.animations[action]
   const pose=current?{...current,space:p.space}:p
   const r=await SendNUI('captureHygienePoint',{property_id:propertyId,stage,action:stage==='animation'?action:null,urineEffect:p.particles.pee,pose,scale:current?.scale||0.15,effectType:current?.type||(action==='shower'?'shower':'tap'),steam:current?.steam===true})
   if(r?.success){
    if(stage==='marker'){
     p.coords=r.coords;p.space=r.space;p.heading=r.heading;p.exactMarker=true
    }else if(r.space===p.space){
     if(stage==='particle'){p.particles={...p.particles,[action]:{coords:r.coords,rotation:r.rotation,scale:r.scale,type:current?.type||(action==='shower'?'shower':'tap'),steam:current?.steam===true}}}
     else{p.animations={...p.animations,[action]:{coords:r.coords,heading:r.heading}};if(action==='pee'&&r.urineEffectChanged)p.particles={...p.particles,pee:r.urineEffect}}
    }
    points=[...points]
   }else if(!r?.cancelled){error=r?.message||t('Falha de comunicação.')}
  }catch(_){error=t('Falha de comunicação.')}finally{busy=false}
 }
 function toggle(p:any,a:string){p.actions=p.actions.includes(a)?p.actions.filter(x=>x!==a):[...p.actions,a];delete p.animations[a];delete p.particles[a];points=[...points]}
 async function save(){error='';if(points.some(p=>['x','y','z'].some(axis=>!Number.isFinite(p.coords[axis])||Math.abs(p.coords[axis])>20000))){error=t('Pontos de higiene inválidos.');return}if(points.some(p=>!p.actions.length||p.exactMarker&&p.actions.some(a=>a!=='flush'&&!p.animations[a]))){error=t('Selecione as ações e posicione todas as animações.');return}busy=true;try{const r=await SendNUI('hygienePoints',{property_id:propertyId,action:'save',input:{revision,points}});if(r?.success){revision=r.revision;points=r.points.map(normalise);error=t('Pontos salvos.')}else error=r?.message||t('Falha de comunicação.')}catch(_){error=t('Falha de comunicação.')}finally{busy=false}}
</script>
<div class="hygiene-editor">
 <h2>{t('Pontos de higiene')}</h2><p>{t('1. Interact e ações · 2. Efeito de água · 3. Animação do personagem')}</p>
 <div class="controls"><input aria-label={t('Descrição')} placeholder={t('Descrição')} maxlength="80" bind:value={label}/></div>
 <div class="choices">{#each Object.entries(names) as [a,name]}<label><input type="checkbox" value={a} bind:group={selected}/>{t(name)}</label>{/each}</div>
 <button type="button" disabled={busy||!selected.length||points.length>=32} on:click={add}>{t('Criar interact com laser')}</button>
 {#each points as p,index}<details class="fixture" open={index===0}>
 <summary><strong>{index+1}. {p.label||t('Pontos de higiene')}</strong><small>{p.actions.map(a=>t(names[a])).join(' · ')}</small></summary>
 <header><strong>{index+1}. {p.label||t('Pontos de higiene')}</strong><button type="button" disabled={busy} on:click={()=>points=points.filter((_,i)=>i!==index)}>{t('Excluir')}</button></header>
 <h3>{t('1. Interact e ações')}</h3><div class="controls"><input aria-label={t('Descrição')} bind:value={p.label}/><label>{t('Distância (m)')}<input type="number" min="0.5" max="3" step="any" bind:value={p.distance}/></label><button type="button" disabled={busy} on:click={()=>position(index,'marker')}>{t('Reposicionar com laser')}</button></div>
 <div class="controls">{#each ['x','y','z'] as axis}<label>{t('Ponto de interação')} {axis.toUpperCase()}<input type="number" min="-20000" max="20000" step="any" required disabled={busy} bind:value={p.coords[axis]}/></label>{/each}</div>
 <div class="choices">{#each Object.entries(names) as [a,name]}<label><input type="checkbox" checked={p.actions.includes(a)} disabled={busy} on:change={()=>toggle(p,a)}/>{t(name)}</label>{/each}</div>
 <h3>{t('2. Efeito de água')}</h3><p>{t('Opcional por ação. Posicione o jato com o gizmo ou deixe sem efeito.')}</p>
 {#each p.actions.filter(wet) as a}<div class="effect"><span>{t(names[a])}</span><button type="button" disabled={busy} on:click={()=>position(index,'particle',a)}>{t('Posicionar água')}</button><button type="button" disabled={busy} on:click={()=>{delete p.particles[a];points=[...points]}}>{t('Sem efeito')}</button>
 {#if p.particles[a]}<label>{t('Tipo de água')}<select bind:value={p.particles[a].type}><option value="tap">{t('Torneira')}</option><option value="shower">{t('Chuveiro')}</option></select></label>{#if p.particles[a].type==='shower'}<label><input type="checkbox" bind:checked={p.particles[a].steam}/>{t('Vapor')}</label>{/if}<div class="controls">{#each ['x','y','z'] as axis}<label>{t('Saída de água')} {axis.toUpperCase()}<input type="number" step="any" bind:value={p.particles[a].coords[axis]}/></label>{/each}</div><label>{t('Escala')}<input type="number" min="0.01" max="2" step="any" bind:value={p.particles[a].scale}/></label>{:else}<small>{t('Sem efeito')}</small>{/if}</div>{/each}
 {#if p.actions.includes('pee')}
 <div class="effect"><span>{t('Fazer xixi')}</span>
 <button type="button" disabled={busy} on:click={()=>position(index,'animation','pee')}>{t('Posicionar animação e efeito')}</button>
 <button type="button" disabled={busy} on:click={()=>{delete p.particles.pee;points=[...points]}}>{t('Sem efeito')}</button>
 {#if p.particles.pee}<label>{t('Partícula')}<select bind:value={p.particles.pee.type}>{#each ['ent_amb_sprinkler_golf','ent_amb_sprinkler_crop','ent_amb_sprinkler_city','ent_amb_sprinkler_city_sml'] as effect}<option value={effect}>{effect}</option>{/each}</select></label>
 <p>{t('Efeito preso à cintura, somente durante a ação. Ajuste o deslocamento e a rotação relativos ao personagem.')}</p>
 <div class="controls">{#each ['x','y','z'] as axis}<label>{t('Deslocamento')} {axis.toUpperCase()}<input type="number" min="-1" max="1" step="any" bind:value={p.particles.pee.coords[axis]}/></label><label>{t('Rotação')} {axis.toUpperCase()}<input type="number" min="-360" max="360" step="any" bind:value={p.particles.pee.rotation[axis]}/></label>{/each}<label>{t('Escala')}<input type="number" min="0.01" max="0.5" step="any" bind:value={p.particles.pee.scale}/></label></div>
 {/if}</div>{/if}
 <h3>{t('3. Animação do personagem')}</h3>
 {#each p.actions.filter(a=>a!=='flush') as a}<div class="pose"><div class="controls"><span>{t(names[a])}</span><button type="button" disabled={busy} on:click={()=>position(index,'animation',a)}>{t('Posicionar animação')}</button><small>{p.animations[a]?t('Definido'):t('Pendente')}</small></div>
 {#if p.animations[a]}<div class="controls">{#each ['x','y','z'] as axis}<label>{axis.toUpperCase()}<input type="number" step="any" bind:value={p.animations[a].coords[axis]}/></label>{/each}<label>{t('Direção (graus)')}<input type="number" min="-360" max="360" step="any" bind:value={p.animations[a].heading}/></label></div>{/if}</div>{/each}
 </details>{/each}
 <div class="controls"><button type="button" disabled={busy} on:click={load}>{t('Atualizar')}</button><button type="button" disabled={busy} on:click={save}>{t('Salvar pontos')}</button></div>
 {#if error}<p role="status">{error}</p>{/if}
</div>
<style>
summary{cursor:pointer;padding:8px 0}summary small{display:block;margin-left:16px}.hygiene-editor{padding:18px;background:#17171c;border:1px solid #303039;border-radius:8px;color:#eee}h2{font-size:15px}h3{font-size:13px;color:#ffac68;margin:20px 0 12px}p,small{font-size:12px;color:#aaa;line-height:1.5;margin:10px 0}.controls,.effect,header,.choices{display:flex;align-items:center;gap:12px;margin:12px 0;flex-wrap:wrap}header{justify-content:space-between}.fixture{border:1px solid #39353d;border-radius:8px;padding:16px;margin:20px 0}.pose,.effect{padding:10px 0;border-bottom:1px solid #333}label{font-size:11px;display:flex;flex-direction:column;gap:5px}.choices label{flex-direction:row;align-items:center;gap:7px}input[type=number]{width:110px}input:not([type=checkbox]){background:#101013;border:1px solid #373740;border-radius:6px;color:#eee;padding:9px}button{background:#ff7a1a;color:#17120d;border-radius:6px;padding:10px;font-size:12px}button:disabled{opacity:.4}.effect span,.pose span{min-width:110px;font-size:12px}
</style>
