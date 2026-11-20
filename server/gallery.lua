local busy, recent, drafts, sessions = {}, {}, {}, {}
local readLegacyMetadata = PRCore.load('@pr_bridge/bridge/compat/housing/gallery_metadata')

local function photoMetadata(id)
    local ownerKey, propertyKey = 'gallery_owner:' .. id, 'gallery_property:' .. id
    local owner, linked = GetResourceKvpString(ownerKey), GetResourceKvpString(propertyKey)
    if owner and linked then return owner, linked end

    local oldOwner, oldLink = readLegacyMetadata(id)
    if not owner and oldOwner then
        SetResourceKvp(ownerKey, oldOwner)
        owner = oldOwner
    end
    if not linked and oldLink then
        SetResourceKvp(propertyKey, oldLink)
        linked = oldLink
    end
    return owner, linked
end

local legacySequence
local function nextPhotoSequence()
    legacySequence = legacySequence or readLegacyMetadata()
    local sequence = math.max(GetResourceKvpInt('gallery_sequence'), legacySequence or 0) + 1
    SetResourceKvpInt('gallery_sequence', sequence)
    return sequence
end

local function identity(source)
    local p=exports['qb-core']:GetCoreObject().Functions.GetPlayer(source)
    return p and p.PlayerData.citizenid
end
local function allowed(source)
    return RealtorAllowed(source,'listNewProperty') or RealtorAllowed(source,'manageProperty')
end
pr_lib.callback.register('forge-realtor:capturePhoto',function(source)
    local citizen=identity(source)
    if not citizen or not allowed(source) then return {error=HousingT('Sem permissão.')} end
    if GetResourceState('screencapture')~='started' then return {error=HousingT('Inicie o recurso screencapture.')} end
    if busy[source] or (recent[source] and os.time()-recent[source]<3) then return {error=HousingT('Aguarde a captura anterior.')} end
    sessions[source]=citizen
    drafts[citizen]=drafts[citizen] or {}
    if #drafts[citizen]>=24 then return {error=HousingT('Limite de capturas temporárias atingido. Salve o imóvel ou reinicie a sessão.')} end
    local pending=promise.new()
    busy[source]=pending; recent[source]=os.time()
    local finished=false
    local function finish(result)
        if finished then return end
        finished=true
        if busy[source]==pending then busy[source]=nil end
        pending:resolve(result)
    end
    SetTimeout(30000,function() finish({error=HousingT('A captura demorou demais. Tente novamente.')}) end)
    local ok,err=pcall(function()
        exports.screencapture:requestClientScreenshot(source,{encoding='jpeg',quality=0.8,maxWidth=1600,maxHeight=900},function(error,data)
            if finished then return end
            if error or not data or identity(source)~=citizen or not allowed(source) then finish({error=HousingT('Não foi possível capturar a imagem.')}); return end
            local sequence=nextPhotoSequence()
            local id=('photo_%s_%s'):format(os.time(),sequence)
            if not exports[GetCurrentResourceName()]:SaveGalleryImage(id,data) then finish({error=HousingT('Não foi possível salvar a foto na pasta gallery.')}); return end
            drafts[citizen][#drafts[citizen]+1]=id
            SetResourceKvp('gallery_owner:'..id,citizen)
            finish({url='realtor-photo:'..id,label=HousingT('Foto do imóvel')})
        end)
    end)
    if not ok then print('[forge-realtor:gallery] '..tostring(err)); finish({error=HousingT('Falha ao iniciar captura.')}) end
    return Citizen.Await(pending)
end)
-- Only generated filenames are accepted; no paths supplied by clients are read.
pr_lib.callback.register('forge-realtor:readPhoto',function(source,id)
    if type(id)~='string' or not id:match('^photo_%d+_%d+$') then return false end
    return exports[GetCurrentResourceName()]:ReadGalleryImage(id) or false
end)
function RealtorValidatePhotos(source,images,propertyId)
    if type(images)~='table' or #images>12 then return nil end
    local citizen=identity(source)
    if not citizen then return nil end
    local result={}
    for _,image in ipairs(images) do
        if type(image)~='table' or type(image.url)~='string' or #image.url>2048 then return nil end
        local id=image.url:match('^realtor%-photo:(photo_%d+_%d+)$')
        if id then
            local owner, linked = photoMetadata(id)
            if owner~=citizen and (not propertyId or linked~=tostring(propertyId)) then return nil end
        elseif not image.url:match('^https?://') then return nil end
        result[#result+1]={url=image.url,label=tostring(image.label or ''):sub(1,100)}
    end
    return result
end
function RealtorLinkPhotos(source,images,propertyId)
    local citizen=identity(source)
    for _,image in ipairs(images or {}) do
        local id=image.url:match('^realtor%-photo:(photo_%d+_%d+)$')
        if id then
            SetResourceKvp('gallery_property:'..id,tostring(propertyId))
            for i=#(drafts[citizen] or {}),1,-1 do if drafts[citizen][i]==id then table.remove(drafts[citizen],i) end end
        end
    end
end
AddEventHandler('playerDropped',function()
    local citizen=sessions[source]
    if citizen then drafts[citizen]=nil end
    sessions[source]=nil
    recent[source]=nil
end)
