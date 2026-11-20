<script lang="ts">
import { t } from '@utils/i18n'

	import EnterpriseEditor from '../properties/EnterpriseEditor.svelte'
    let enterprise_id:number|false=false,unit_number='',unit_floor=0,hourly_rate=0,daily_rate=0
    let hotel_entry:'reception'|'door'|null=null
    function categoryChanged(){enterprise_id=false;unit_number='';unit_floor=0;hourly_rate=0;daily_rate=0;hotel_entry=null}
	import PhotoEditor from '../properties/PhotoEditor.svelte'
    let photos = []
	import FormWrapperDropdown from '@components/generic/FormWrapperDropdown.svelte'
	import SetNotSetIndicator from '@components/generic/SetNotSetIndicator.svelte'
	import { PROPERTIES } from '@store/stores'
	import { SendNUI } from '@utils/SendNUI'
	import { ReceiveNUI } from '@utils/ReceiveNUI'
	import { SHELLS, TEMP_HIDE } from '@store/stores'

	const propertyTypes = ['mlo', 'shell', 'ipl']
    import {onMount,onDestroy} from 'svelte'
    let step=0,interiorReady=false,selecting=false,error=''
    let interiors:any[]=[]
    const steps=['Informações','Interior','Área / Jardim','Entradas / Saídas','Revisão']
    async function refreshInteriors(){interiors=await SendNUI('create:interiors')||[]}
    onMount(()=>{refreshInteriors();const timer=setInterval(refreshInteriors,10000);return ()=>clearInterval(timer)})
    onDestroy(()=>{SendNUI('create:cancelCreating')})
    async function changeType(){interiorReady=false;zone_data=false;garden_data=false;elements=[{door_data:false,description:'',maxDistance:2.5}];await SendNUI('create:setTextFields',{propertyType:currentType,shell,description,category,price,for_sale,enterprise_id,unit_number,unit_floor,hourly_rate,daily_rate,hotel_entry});await refreshInteriors()}
	let currentType = 'mlo'
    let category = 'house'
    import {categories} from '@utils/categories'
	let existingProperties = $PROPERTIES
	let addingNewProperty = false
    let elements: {door_data: boolean; exit_data?: boolean; description: string; maxDistance: number}[] = [{door_data: false, description: '', maxDistance: 2.5}];
	let description: string = ''
	let for_sale: boolean = true
	let price: number = 0
	let luzAmount: number = 0
	let luzDays: number = 7
	let aguaAmount: number = 0
	let aguaDays: number = 7
	let iptuAmount: number = 0
	let iptuDays: number = 30
 let securityAmount=0,securityDays=30
	let shellOptions: string[] = []
	let shell: string = ''
	let garage_data: boolean = false
	let garden_data: boolean = false
	let house_object: boolean = false
	let zone_data: boolean = false
	let valid: boolean = false

	ReceiveNUI('garageDraftPrepared', (result: { success?: boolean }) => {
		if (result?.success) garage_data = true
	})

	async function createZone (type: 'door' | 'garage' | 'zone' | 'garden', index?: number) {
		$TEMP_HIDE = true
		const success: boolean = await SendNUI('create:createZone', {
			type,
			propertyType: currentType,
			index,
		})
		if (type === 'garage') {
			if (!success) $TEMP_HIDE = false
			return
		}
		if (!success) return

		if (type === 'door' && typeof index === 'number' && elements[index]) {
			elements[index].door_data = true
			elements = [...elements]
		} else if (type === 'zone') zone_data = true
		else if (type === 'garden') garden_data = true
	}

	async function createHouseObject() {
		$TEMP_HIDE = true
		const success: boolean = await SendNUI('create:createHouseObject')
		if (success) house_object = true
		$TEMP_HIDE = false
	}

    async function selectShellType(nextShell:string){
        if(selecting)return
        selecting=true;error='';interiorReady=false
        elements=elements.map(e=>({...e,exit_data:false}))
        try{
            const result=await SendNUI('create:previewShell',{shell:nextShell,propertyType:currentType})
            if(result?.success){shell=result.shell;interiorReady=true}else if(!result?.cancelled)error=result?.message||t('Não foi possível selecionar o interior.')
        }catch(_){error=t('Falha de comunicação.')}finally{selecting=false;await refreshInteriors()}
    }

    async function setExit(index:number){
        const result=await SendNUI('create:exitDoor',{index,shell})
        if(result?.success)elements=elements.map((e,i)=>i===index?{...e,exit_data:true}:e)
    }
	function removeHouseObject() {
		SendNUI('create:removeHouseObject').then(() => {
			house_object = false
		})
	}

	function removeGarage() {
		SendNUI('create:removeGarage').then(()=> {
			garage_data = false
		})
	}

	function removeGarden() {
		SendNUI('create:removeGarden').then(()=> {
			garden_data = false
		})
	}

    function addNewElement() {
        if(elements.length>=16)return
		elements = [...elements, { door_data: false, description: '', maxDistance: 2.5 }]
	}

	async function removeElement(index: number) {
		if (elements.length <= 1) return
		await SendNUI('create:removeDoor', index)
		elements.splice(index, 1)
		elements = [...elements]
	}

	async function createPropertyMethod() {
		await SendNUI('create:setTextFields', {propertyType:currentType,description, category, for_sale, price, shell, enterprise_id,unit_number,unit_floor,hourly_rate,daily_rate,hotel_entry, doors: elements, extra_imgs: photos, tax_data: {luz: {amount: luzAmount, intervalDays: luzDays}, agua: {amount: aguaAmount, intervalDays: aguaDays}, iptu: {amount: iptuAmount, intervalDays: iptuDays}, security: {amount:securityAmount,intervalDays:securityDays}}})
        const result = await SendNUI('create:confirmListing')
		if (result!==true){error=result?.message||t('Não foi possível cadastrar. Confira os campos.');return}
        error='';categoryChanged()
		addingNewProperty = false;interiorReady=false;step=0;await refreshInteriors()

		description = ''
		for_sale = true
		price = 0
		luzAmount = 0
		luzDays = 7
		aguaAmount = 0
		aguaDays = 7
		iptuAmount = 0
		iptuDays = 30
 securityAmount=0;securityDays=30
		zone_data = false
		garden_data = false
		shell = shellOptions[0] || ''
		garage_data = false
		house_object = false
        elements = [{door_data: false, description: '', maxDistance: 2.5}]
        photos = []
	}

	$: shellOptions = interiors.filter(i=>i.type===currentType).map(i=>i.name)
	$: photoInterior = currentType!=='mlo' && !selecting && interiors.some(i=>i.type===currentType && i.name===shell && i.status==='available') ? {shell} : null
	$: if (shellOptions.length > 0 && (!shell || !shellOptions.includes(shell))) {
		shell = shellOptions[0]
	}

	$: {
		valid = description.trim().length > 0
			&& (category==='hotel'?Number.isInteger(hourly_rate)&&hourly_rate>0&&Number.isInteger(daily_rate)&&daily_rate>0:Number(price)>0)
            && (!['apartment','hotel'].includes(category)||(!!enterprise_id&&unit_number.trim().length>0&&Number.isInteger(unit_floor)))
			&& (currentType === 'mlo' ? zone_data : interiorReady && shell.length > 0)
			&& elements.length > 0
			&& elements.every((element) => element.door_data === true && (currentType==='mlo'||element.exit_data===true) && element.maxDistance >= 0.1 && element.maxDistance <= 10)
		SendNUI('create:setTextFields', {
			propertyType: currentType,
            description: description,
            category, enterprise_id,unit_number,unit_floor,hourly_rate,daily_rate,hotel_entry,
            doors: elements,
            extra_imgs: photos,
			for_sale: for_sale,
			price: price,
			shell: shell,
			tax_data: {
				luz: { amount: Number(luzAmount) || 0, intervalDays: Math.max(1, Number(luzDays) || 7) },
				agua: { amount: Number(aguaAmount) || 0, intervalDays: Math.max(1, Number(aguaDays) || 7) },
				security: { amount: Number(securityAmount)||0, intervalDays:Math.max(1,Number(securityDays)||30) },
 iptu: { amount: Number(iptuAmount) || 0, intervalDays: Math.max(1, Number(iptuDays) || 30) },
			},
		})
	}
</script>
<div class="wizard">
 <header><div><small>FORGE · {t('IMOBILIÁRIA')}</small><h2>{t('Cadastrar imóvel')}</h2></div><span>{step+1} / {steps.length}</span></header>
 <nav aria-label={t('Etapas do cadastro')}>{#each steps as label,i}<button class:active={step===i} on:click={()=>step=i}><b>{i+1}</b>{t(label)}</button>{/each}</nav>
 <main>
 {#if error}<p role="alert" class="notice">{error}</p>{/if}
 {#if step===0}
 <h3>{t('Informações do imóvel')}</h3><div class="grid">
 <label>{t('Categoria do imóvel')}<select bind:value={category} on:change={categoryChanged}>{#each categories as item}<option value={item.id}>{item.label}</option>{/each}</select></label>
 {#if category!=='hotel'}<label>{t('Situação do anúncio')}<select bind:value={for_sale}><option value={false}>{t('Em Breve')}</option><option value={true}>{t('À venda')}</option></select></label>
 <label>{t('Valor')}<input aria-label={t('Valor')} type="number" min="1" bind:value={price}/></label>{:else}<p>Quarto para hospedagem. Tarifas individuais abaixo.</p>{/if}
 </div>
 {#if category==='apartment'||category==='hotel'}<EnterpriseEditor {category} bind:enterprise_id bind:unit_number bind:unit_floor bind:hourly_rate bind:daily_rate bind:hotel_entry/>{/if}<label>{t('Descrição')}<textarea aria-label={t('Descrição')} rows="4" bind:value={description}/></label><PhotoEditor bind:photos interior={photoInterior}/>
 {:else if step===1}
 <h3>{t('Tipo de interior')}</h3><div class="grid"><label>{t('Tipo')}<select aria-label={t('Tipo')} bind:value={currentType} on:change={changeType}>{#each propertyTypes as type}<option value={type}>{type.toUpperCase()}</option>{/each}</select></label>
 {#if currentType!=='mlo'}<label>{t('Modelo')}<select aria-label={t('Modelo')} bind:value={shell} on:change={()=>{interiorReady=false;elements=elements.map(e=>({...e,exit_data:false}))}}>{#each interiors.filter(i=>i.type===currentType) as item}<option value={item.name} disabled={item.status!=='available'}>{item.name} · {item.status==='created'?t('Já cadastrado'):item.status==='reserved'?t('Reservado'):item.status==='unavailable'?t('Indisponível'):t('Disponível')}{item.propertyId?' #'+item.propertyId:''}</option>{/each}</select></label>{/if}</div>
 {#if currentType!=='mlo'}<p>{t('Inspecione o interior com WASD e mouse. PGUP/PGDN alternam os modelos. ENTER confirma; BACKSPACE cancela.')}</p><button class="primary" disabled={selecting||!shell||interiors.find(i=>i.name===shell)?.status!=='available'} on:click={()=>selectShellType(shell)}>{t('Selecionar e visualizar interior')}</button><p class:done={interiorReady}>{interiorReady?t('Interior configurado'):t('Configure o interior antes das entradas e saídas.')}</p>
 {#if currentType==='shell'}<p>{t('Após escolher o modelo: WASD move a shell, Q/E ajusta a altura e Z/X gira. Confirme com ENTER.')}</p>{/if}
 {#if photoInterior}<PhotoEditor bind:photos interior={photoInterior} exterior={false}/>{/if}
 {:else}<p>{t('Defina a área do MLO na próxima etapa e depois cadastre as trancas.')}</p>{/if}
 {:else if step===2}
 <h3>{t('Área / Jardim')}</h3>
 {#if currentType==='mlo'}<p class="notice">{zone_data?t('Área definida'):t('Defina a área do imóvel antes de concluir o cadastro.')}</p><button on:click={()=>createZone('zone')}>{zone_data?t('Refazer área'):t('Definir área')}</button>
 {:else}<p>{t('O jardim é opcional. Delimite a área externa para este imóvel.')}</p><button on:click={()=>garden_data?removeGarden():createZone('garden')}>{garden_data?t('Remover área'):t('Definir jardim')}</button><button on:click={()=>house_object?removeHouseObject():createHouseObject()}>{house_object?t('Remover prop'):t('Add prop house')}</button>{/if}
 <h3>{t('Garagem')}</h3><button on:click={()=>garage_data?removeGarage():createZone('garage')}>{garage_data?t('Remover garagem'):t('Definir garagem')}</button>
 {:else if step===3}
 <h3>{t('Entradas / Saídas')}</h3>
 {#if currentType!=='mlo'&&!interiorReady}<p class="notice">{t('Configure o interior antes das entradas e saídas.')}</p>{/if}
 {#if currentType==='mlo'&&!zone_data}<p class="notice">{t('Defina primeiro a área do imóvel.')}</p>{/if}
 <p>{t('Cada entrada leva somente à saída do mesmo par. Defina todos os pontos internos.')}</p>
 {#each elements as element,index}<section class="door"><strong>{t('Porta')} {String.fromCharCode(65+index)}</strong>
 {#if currentType==='mlo'}<label>{t('Descrição (opcional)')}<input maxlength="80" bind:value={element.description}/></label><label>{t('Distância (m)')}<input type="number" min="0.1" max="10" step="any" bind:value={element.maxDistance}/></label>{/if}
 <button disabled={currentType==='mlo'?!zone_data:!interiorReady} on:click={()=>createZone('door',index)}>{element.door_data?t('Refazer entrada'):t('Definir entrada')}</button>
 {#if currentType!=='mlo'}<button disabled={!interiorReady||!element.door_data} on:click={()=>setExit(index)}>{element.exit_data?t('Refazer saída'):t('Definir saída')}</button>{/if}
 {#if elements.length>1}<button class="danger" on:click={()=>removeElement(index)} aria-label={t('Excluir')}><i class="fas fa-trash"/></button>{/if}
 </section>{/each}<button on:click={addNewElement} disabled={elements.length>=16}>{t('Nova entrada')}</button>
 {:else}
 <h3>{t('Revisão')}</h3><dl><dt>{t('Tipo de interior')}</dt><dd>{currentType.toUpperCase()} {currentType!=='mlo'?shell:''}</dd><dt>{t('Descrição')}</dt><dd>{description||t('Pendente')}</dd>{#if category==='hotel'}<dt>Tarifas</dt><dd>R$ {hourly_rate} / hora · R$ {daily_rate} / diária</dd>{:else}<dt>{t('Valor')}</dt><dd>$ {price}</dd>{/if}{#if enterprise_id}<dt>Unidade / andar</dt><dd>{unit_number} · {unit_floor}</dd>{/if}<dt>{t('Entradas / Saídas')}</dt><dd>{elements.filter(e=>e.door_data&&(currentType==='mlo'||e.exit_data)).length} / {elements.length}</dd></dl>
 {#if !valid}<p class="notice">{t('Preencha os campos e defina todas as entradas')}</p>{/if}
 {#if category!=='hotel'}<h3>{t('Impostos da propriedade')}</h3><div class="grid">
 <section><h4>{t('Conta de luz')}</h4><label>{t('Valor da cobrança (R$)')}<input type="number" min="0" bind:value={luzAmount}/></label><label>{t('Cobrar a cada (dias)')}<input type="number" min="1" bind:value={luzDays}/></label></section>
 <section><h4>{t('Conta de água')}</h4><label>{t('Valor da cobrança (R$)')}<input type="number" min="0" bind:value={aguaAmount}/></label><label>{t('Cobrar a cada (dias)')}<input type="number" min="1" bind:value={aguaDays}/></label></section>
 <section><h4>{t('Segurança')}</h4><p>{t('Cobrança iniciada após contratar segurança monitorada.')}</p><label>{t('Valor da cobrança (R$)')}<input type="number" min="0" bind:value={securityAmount}/></label><label>{t('Cobrar a cada (dias)')}<input type="number" min="1" bind:value={securityDays}/></label></section>
 <section><h4>{t('IPTU')}</h4><label>{t('Valor da cobrança (R$)')}<input type="number" min="0" bind:value={iptuAmount}/></label><label>{t('Cobrar a cada (dias)')}<input type="number" min="1" bind:value={iptuDays}/></label></section>
 </div>{/if}
 {/if}
 </main><footer><span>{valid?t('Cadastro pronto para finalizar'):t('Existem etapas pendentes')}</span><div>{#if step>0}<button on:click={()=>step--}>{t('Voltar')}</button>{/if}{#if step<4}<button on:click={()=>step++}>{t('Próxima etapa')}</button>{/if}<button class="primary" disabled={!valid||selecting} on:click={createPropertyMethod}>{t('Criar propriedade')}</button></div></footer>
</div>
<style>
.wizard{display:flex;flex-direction:column;max-height:100%;height:100%;color:#eee}header{display:flex;justify-content:space-between;align-items:center;padding:4px 0 18px}small{color:#ff981e;letter-spacing:1.5px}h2{font-size:24px;margin-top:8px}h3{font-size:18px;margin:12px 0 20px}nav{display:flex;gap:8px;flex-wrap:wrap;border-bottom:1px solid #323237;padding-bottom:15px}button,input,select,textarea{font:inherit;border:1px solid #36363c;border-radius:8px;background:#1b1b20;color:#eee;padding:10px 13px}button{cursor:pointer}button:disabled{opacity:.4;cursor:not-allowed}nav button{display:flex;gap:9px;align-items:center;font-size:12px}nav b{border-radius:50%;padding:3px 7px;background:#303036}nav .active{border-color:#ff7a1a;color:#ff9e4c}.primary{background:#ff7a1a;color:#17120d;border-color:#ff7a1a}main{overflow:auto;flex:1;padding:20px 4px 24px;min-height:0}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(180px,1fr));gap:18px;margin-bottom:20px}label{display:flex;flex-direction:column;gap:8px;font-size:12px;margin:12px 0}input,select,textarea{width:100%;box-sizing:border-box}p{font-size:13px;line-height:1.6;color:#aaa;margin:14px 0}.notice{padding:12px;border-left:3px solid #ff971f;background:#291d13}.done{color:#61d19b}.door{display:flex;align-items:center;flex-wrap:wrap;gap:12px;padding:14px;background:#17171c;border:1px solid #323238;border-radius:9px;margin:12px 0}.door label{max-width:190px}.danger{color:#fa7777}footer{display:flex;justify-content:space-between;align-items:center;gap:12px;border-top:1px solid #323237;padding:14px 0;font-size:12px;color:#aaa}footer div{display:flex;gap:8px}dl{display:grid;grid-template-columns:170px 1fr;gap:12px;font-size:13px}dt{color:#999}dd{margin:0}main>button{margin-right:8px}
</style>
