<script lang="ts">
import { t, language } from '@utils/i18n'

    import { CONFIG, FURNITURE_CATALOG } from '@store/stores'
    import { SendNUI } from '@utils/SendNUI'

    let selectedCategory = 'all'
    let search = ''
    let categoryName = ''
    let status = ''
    let statusType: 'ok' | 'error' = 'ok'
    let originalObject = ''
    let form: any = emptyForm()
    let categoryScroller: HTMLElement | null = null

    function emptyForm() {
        return {
            categoryId: '', object: '', label: '', price: 0, payment: '', stock: -1, max: null,
            clothing: false, hygiene: {kind:'auto',distance:1.5,heading:0,offset:{x:0,y:0,z:0.6}},
            trunk: { enable: false, slots: 12, weight: 10 },
            safe: { enable: false, slots: 12, weight: 10 },
        }
    }

    $: categories = Array.isArray($FURNITURE_CATALOG?.categories) ? $FURNITURE_CATALOG.categories : []
    $: if (!form.categoryId && categories.length) form.categoryId = categories[0].id
    $: items = categories.flatMap((category: any) =>
        (category.items || []).map((item: any) => ({ ...item, categoryId: category.id, categoryLabel: category.label }))
    ).filter((item: any) =>
        (selectedCategory === 'all' || item.categoryId === selectedCategory) &&
        (!search || `${item.label} ${item.object}`.toLowerCase().includes(search.toLowerCase()))
    )

    function message(text: string, type: 'ok' | 'error' = 'ok') {
        status = text
        statusType = type
        window.setTimeout(() => { if (status === text) status = '' }, 3500)
    }

    function scrollCategories(amount: number) {
        categoryScroller?.scrollBy({ left: amount, behavior: 'smooth' })
    }

    function handleCategoryWheel(event: WheelEvent) {
        if (!categoryScroller) return
        categoryScroller.scrollLeft += event.deltaY || event.deltaX
    }
    async function createCategory() {
        const label = categoryName.trim()
        if (!label) return message(t("Informe o nome da categoria."), 'error')
        const response = await SendNUI<any>('furniture:saveCategory', { label })
        if (!response?.success) return message(response?.message || t("Falha ao salvar categoria."), 'error')
        categoryName = ''
        message(t("Categoria salva."))
    }

    async function deleteCategory(category: any) {
        if (!confirm(t('Apagar a categoria "{0}" e todos os seus móveis?',[category.label]))) return
        const response = await SendNUI<any>('furniture:deleteCategory', { id: category.id })
        if (!response?.success) return message(response?.message || t("Falha ao apagar categoria."), 'error')
        selectedCategory = 'all'
        resetForm()
        message(t("Categoria removida."))
    }

    function editItem(item: any) {
        originalObject = item.object
        form = {
            categoryId: item.categoryId,
            object: item.object,
            label: item.label,
            price: Number(item.price) || 0,
            payment: item.payment || '',
            stock: item.stock == null ? -1 : Number(item.stock),
            max: item.max ?? null,
            clothing: item.clothing === true, hygiene: {kind:'auto',distance:1.5,heading:0,...(item.hygiene || {}),offset:{x:0,y:0,z:0.6,...(item.hygiene?.offset || {})}},
            trunk: { enable: item.trunk?.enable === true, slots: Number(item.trunk?.slots) || 12, weight: Math.max(1, (Number(item.trunk?.weight) || 10000) / 1000) },
            safe: { enable: item.safe?.enable === true, slots: Number(item.safe?.slots) || 12, weight: Math.max(1, (Number(item.safe?.weight) || 10000) / 1000) },
        }
    }

    function resetForm() {
        originalObject = ''
        form = emptyForm()
        if (categories.length) form.categoryId = categories[0].id
    }

    async function saveItem() {
        if (!form.categoryId || !form.object.trim() || !form.label.trim()) return message(t("Categoria, prop e nome são obrigatórios."), 'error')
        const response = await SendNUI<any>('furniture:saveItem', {
            categoryId: form.categoryId,
            originalObject,
            item: {
                object: form.object.trim(), label: form.label.trim(), price: Number(form.price), payment: form.payment || '', stock: Number(form.stock),
                max: form.max === '' || form.max == null ? null : Number(form.max), clothing: form.clothing, hygiene: form.hygiene,
                trunk: { enable: form.trunk.enable, slots: Number(form.trunk.slots), weight: Math.round(Math.max(1, Number(form.trunk.weight) || 1) * 1000) },
                safe: { enable: form.safe.enable, slots: Number(form.safe.slots), weight: Math.round(Math.max(1, Number(form.safe.weight) || 1) * 1000) },
            }
        })
        if (!response?.success) return message(response?.message || t("Falha ao salvar móvel."), 'error')
        resetForm()
        message(t("Móvel salvo e sincronizado."))
    }

    async function deleteItem() {
        if (!originalObject || !confirm(t('Apagar o móvel "{0}"?',[form.label]))) return
        const response = await SendNUI<any>('furniture:deleteItem', { object: originalObject })
        if (!response?.success) return message(response?.message || t("Falha ao apagar móvel."), 'error')
        resetForm()
        message(t("Móvel removido."))
    }
</script>

<div class="furniture-manager">
    <header>
        <div><h1>{t("Gerenciamento de móveis")}</h1><p>{t("Catálogo, estoque e funcionalidades da loja.")}</p></div>
        <div class="counter">{items.length} {t("itens")}</div>
    </header>

    {#if status}<div class:success={statusType === 'ok'} class:error={statusType === 'error'} class="status">{status}</div>{/if}

    <section class="category-strip">
        <button class="category-nav" aria-label={t("Categorias anteriores")} title={t("Mover para a esquerda")} on:click={() => scrollCategories(-420)}><i class="fas fa-chevron-left" /></button>
        <div class="category-bar" bind:this={categoryScroller} on:wheel|preventDefault={handleCategoryWheel}>
            <button class:active={selectedCategory === 'all'} on:click={() => selectedCategory = 'all'}>{t("Todos")}</button>
            {#each categories as category}
                <div class="category-chip" class:active={selectedCategory === category.id}>
                    <button on:click={() => selectedCategory = category.id}>{t(category.label)}</button>
                    <button class="trash" title={t("Apagar categoria")} on:click={() => deleteCategory(category)}><i class="fas fa-trash" /></button>
                </div>
            {/each}
            <div class="new-category"><input bind:value={categoryName} placeholder={t("Nova categoria")} /><button on:click={createCategory}><i class="fas fa-plus" /></button></div>
        </div>
        <button class="category-nav" aria-label={t("Próximas categorias")} title={t("Mover para a direita")} on:click={() => scrollCategories(420)}><i class="fas fa-chevron-right" /></button>
    </section>

    <div class="workspace">
        <section class="catalog-list">
            <div class="search"><i class="fas fa-search" /><input bind:value={search} placeholder={t("Buscar nome ou prop...")} /></div>
            <div class="cards">
                {#each items as item}
                    <button class="item-card" class:out={item.stock === 0} class:selected={originalObject === item.object} on:click={() => editItem(item)}>
                        <div class="item-icon"><i class="fas {item.safe?.enable ? 'fa-lock' : item.trunk?.enable ? 'fa-box-open' : item.clothing ? 'fa-shirt' : 'fa-couch'}" /></div>
                        <div class="item-info"><strong>{item.label}</strong><span>{item.object}</span><small>{item.payment ? item.payment.toUpperCase() : t('SELECIONÁVEL')} {Number(item.price).toLocaleString(language)} · {item.stock < 0 ? t("Ilimitado") : t('{0} em estoque',[item.stock])}</small></div>
                    </button>
                {/each}
                {#if items.length === 0}<div class="empty">{t("Nenhum móvel nesta seleção.")}</div>{/if}
            </div>
        </section>

        <section class="editor">
            <div class="editor-title">
                <div><h2>{originalObject ? t("Editar móvel") : t("Cadastrar móvel")}</h2><p>{t("Organize os dados e funcionalidades do prop.")}</p></div>
                <button on:click={resetForm}>{t("Novo")}</button>
            </div>

            <div class="config-box">
                <div class="box-heading"><i class="fas fa-couch" /><div><h3>{t("Item")}</h3><p>{t("Identificação e categoria do móvel.")}</p></div></div>
                <div class="form-grid">
                    <label class="full">{t("Categoria")}<select bind:value={form.categoryId}>{#each categories as category}<option value={category.id}>{t(category.label)}</option>{/each}</select></label>
                    <label>{t("Modelo do prop")}<input bind:value={form.object} placeholder="prop_model" /></label>
                    <label>{t("Título exibido")}<input bind:value={form.label} placeholder={t("Nome exibido")} /></label>
                </div>
            </div>

            <div class="config-box">
                <div class="box-heading"><i class="fas fa-coins" /><div><h3>{t("Valor e estoque")}</h3><p>{t("Preço, disponibilidade e limite por residência.")}</p></div></div>
                <div class="form-grid adaptive">
                    <label>{t("Preço")}<input type="number" min="0" bind:value={form.price} /></label>
                    <label>{t("Forma de pagamento")}<select bind:value={form.payment}><option value="">{t("Selecionável pelo jogador no carrinho")}</option>{#each ($CONFIG.paymentsType || []) as payment}<option value={payment}>{payment.toUpperCase()}</option>{/each}</select></label>
                    <label>{t("Quantidade em estoque")} <small>{t("(-1 = ilimitado)")}</small><input type="number" min="-1" bind:value={form.stock} /></label>
                    <label>{t("Limite por casa")}<input type="number" min="1" bind:value={form.max} placeholder={t("Sem limite")} /></label>
                </div>
            </div>

            <div class="config-box">
                <div class="box-heading"><i class="fas fa-shirt" /><div><h3>{t("Guarda-roupa")}</h3><p>{t("Integração com illenium-appearance.")}</p></div></div>
                <label class="toggle"><input type="checkbox" bind:checked={form.clothing} /><span>{t("Ativar função de guarda-roupa")}</span></label>
            </div>

            <div class="config-box">
                <div class="box-heading"><i class="fas fa-box-open" /><div><h3>{t("Baú")}</h3><p>{t("Armazenamento integrado ao ox_inventory.")}</p></div></div>
                <label class="toggle"><input type="checkbox" bind:checked={form.trunk.enable} /><span>{t("Ativar função de baú")}</span></label>
                <div class="form-grid">
                    <label>{t("Slots")}<input type="number" min="1" bind:value={form.trunk.slots} disabled={!form.trunk.enable} /></label>
                    <label>{t("Peso máximo (kg)")}<input type="number" min="1" step="1" bind:value={form.trunk.weight} disabled={!form.trunk.enable} /></label>
                </div>
            </div>

            <div class="config-box">
                <div class="box-heading"><i class="fas fa-lock" /><div><h3>{t("Cofre com senha")}</h3><p>{t("Armazenamento protegido por senha.")}</p></div></div>
                <label class="toggle"><input type="checkbox" bind:checked={form.safe.enable} /><span>{t("Ativar função de cofre")}</span></label>
                <div class="form-grid">
                    <label>{t("Slots")}<input type="number" min="1" bind:value={form.safe.slots} disabled={!form.safe.enable} /></label>
                    <label>{t("Peso máximo (kg)")}<input type="number" min="1" step="1" bind:value={form.safe.weight} disabled={!form.safe.enable} /></label>
                </div>
            </div>

            <div class="config-box"><div class="box-heading"><i class="fas fa-shower"/><h3>{t('Função de higiene')}</h3></div>
              <div class="form-grid"><label>{t('Função de higiene')}<select bind:value={form.hygiene.kind}><option value="auto">{t('Automático pelo modelo')}</option><option value="none">{t('Desativado')}</option><option value="sink">{t('Pia')}</option><option value="shower">{t('Chuveiro')}</option><option value="toilet">{t('Vaso sanitário')}</option></select></label>
              <label>{t('Distância (m)')}<input type="number" min="0.5" max="3" step="any" bind:value={form.hygiene.distance}/></label><label>{t('Direção (graus)')}<input type="number" step="any" min="-360" max="360" bind:value={form.hygiene.heading}/></label>
              {#each ['x','y','z'] as axis}<label>{t('Ponto de interação')} {axis.toUpperCase()}<input type="number" min="-3" max="3" step="any" bind:value={form.hygiene.offset[axis]}/></label>{/each}</div></div>
            <div class="actions">{#if originalObject}<button class="danger" on:click={deleteItem}>{t("Apagar")}</button>{/if}<button class="save" on:click={saveItem}>{t("Salvar móvel")}</button></div>
        </section>
    </div>
</div>

<style>
    .furniture-manager{height:100%;padding:2.2rem;box-sizing:border-box;display:flex;flex-direction:column;gap:1.2rem;background:#111;overflow:hidden}
    header{display:flex;justify-content:space-between;align-items:center;gap:1rem}h1{font-size:2.4rem}header p{color:#9ca3af;margin-top:.4rem}.counter{background:#1f2528;border:1px solid #334155;padding:.7rem 1.2rem;border-radius:.8rem;white-space:nowrap}
    .status{padding:.9rem 1.2rem;border-radius:.6rem}.success{background:#123b2d;color:#5ee0ad}.error{background:#421f24;color:#ff8d98}
    .category-strip{display:grid;grid-template-columns:3.8rem minmax(0,1fr) 3.8rem;gap:.7rem;align-items:center;min-width:0}
    .category-nav{height:4rem;border:1px solid #30383d;border-radius:.6rem;background:#1f2528;color:#cbd5e1;display:grid;place-items:center}.category-nav:hover{border-color:var(--color-accent);color:var(--color-accent)}
    .category-bar{display:flex;gap:.7rem;overflow-x:auto;min-width:0;min-height:4.6rem;align-items:center;scroll-behavior:smooth;scrollbar-width:thin;scrollbar-color:var(--color-accent) #191d20;padding-bottom:.35rem}
    .category-bar::-webkit-scrollbar{height:.55rem}.category-bar::-webkit-scrollbar-track{background:#191d20;border-radius:1rem}.category-bar::-webkit-scrollbar-thumb{background:var(--color-accent);border-radius:1rem}
    .category-bar>button,.category-chip,.new-category{background:#1f2528;border:1px solid #30383d;border-radius:.6rem;white-space:nowrap;flex:0 0 auto}.category-bar button{padding:.8rem 1rem}.category-bar>button.active,.category-chip.active{border-color:var(--color-accent);background:#15343a}.category-chip{display:flex}.category-chip .trash{color:#ff6572;border-left:1px solid #30383d}.new-category{display:flex}.new-category input{background:transparent;padding:0 1rem;width:13rem;color:#fff}
    .workspace{display:grid;grid-template-columns:minmax(28rem,1.05fr) minmax(34rem,.95fr);gap:1.2rem;min-height:0;flex:1}.catalog-list,.editor{background:#181b1d;border:1px solid #2b3135;border-radius:.8rem;min-width:0;min-height:0}
    .catalog-list{display:flex;flex-direction:column}.search{display:flex;align-items:center;gap:1rem;padding:1.2rem;border-bottom:1px solid #2b3135}.search input{background:#101214;border:1px solid #30383d;border-radius:.5rem;padding:.9rem;flex:1;min-width:0;color:#fff}
    .cards{padding:1rem;overflow-y:auto;display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:.8rem}.item-card{display:flex;text-align:left;background:#22272a;border:1px solid transparent;border-radius:.6rem;padding:1rem;gap:1rem;min-width:0}.item-card:hover,.item-card.selected{border-color:var(--color-accent)}.item-card.out{opacity:.42}.item-icon{width:3.8rem;height:3.8rem;flex:0 0 3.8rem;border-radius:.5rem;background:#11343a;display:grid;place-items:center;color:#49cde4}.item-info{display:flex;flex-direction:column;min-width:0}.item-info strong,.item-info span,.item-info small{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.item-info span,.item-info small{color:#9ca3af;font-size:1.15rem;margin-top:.25rem}.empty{color:#9ca3af;padding:2rem}
    .editor{padding:1.3rem;overflow-y:auto}.editor-title{display:flex;justify-content:space-between;align-items:center;gap:1rem;margin-bottom:1rem}.editor-title h2{font-size:1.8rem}.editor-title p{font-size:1.1rem;color:#87929a;margin-top:.25rem}.editor-title button{background:#26343a;padding:.7rem 1rem;border-radius:.5rem}
    .config-box{background:#202426;border:1px solid #30383d;border-radius:.7rem;padding:1rem;margin-bottom:.9rem}.box-heading{display:flex;align-items:center;gap:.8rem;margin-bottom:1rem;padding-bottom:.8rem;border-bottom:1px solid #30383d}.box-heading>i{width:3rem;height:3rem;border-radius:.5rem;background:#11343a;color:#49cde4;display:grid;place-items:center}.box-heading h3{font-size:1.35rem}.box-heading p{font-size:1.05rem;color:#909ba2;margin-top:.2rem}
    .form-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:.8rem}.form-grid.adaptive{grid-template-columns:repeat(auto-fit,minmax(11.5rem,1fr))}.form-grid .full{grid-column:1/-1}
    .editor label{display:flex;flex-direction:column;gap:.45rem;color:#b5bec4;font-size:1.15rem;margin:0;min-width:0}.editor input,.editor select{width:100%;min-width:0;box-sizing:border-box;background:#101214;border:1px solid #30383d;border-radius:.5rem;padding:.82rem;color:#fff}.editor input:focus,.editor select:focus{border-color:var(--color-accent);outline:none}.editor input:disabled{opacity:.4}.editor small{color:#7f8a91}
    .toggle{flex-direction:row!important;align-items:center!important;font-weight:700;font-size:1.2rem!important;margin-bottom:.9rem!important}.toggle input{width:auto;accent-color:var(--color-accent)}
    .actions{position:sticky;bottom:-1.3rem;display:flex;justify-content:flex-end;gap:.8rem;padding:1rem 0 1.3rem;background:linear-gradient(transparent,#181b1d 25%)}.actions button{padding:.9rem 1.4rem;border-radius:.5rem;font-weight:700}.save{background:var(--color-accent)}.danger{background:#9f2631}
    @media(max-width:1050px){.workspace{grid-template-columns:minmax(25rem,.9fr) minmax(31rem,1.1fr)}.cards{grid-template-columns:1fr}}
    @media(max-width:760px){.furniture-manager{overflow-y:auto}.workspace{grid-template-columns:1fr;flex:none}.catalog-list{height:42rem}.editor{overflow:visible}.category-strip{grid-template-columns:3.4rem minmax(0,1fr) 3.4rem}}
</style>