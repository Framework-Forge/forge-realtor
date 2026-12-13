local QBCore = exports['qb-core']:GetCoreObject()
local function isPaymentTypeAllowed(paymentType)
    if type(paymentType) ~= 'string' or paymentType == '' then return false end

    paymentType = paymentType:lower()
    if type(Config.PaymentsType) == 'string' then
        return Config.PaymentsType:lower() == paymentType
    end

    if type(Config.PaymentsType) ~= 'table' then return false end

    for key, value in pairs(Config.PaymentsType) do
        local configuredType = type(key) == 'number' and value or (value == true and key or nil)
        if type(configuredType) == 'string' and configuredType:lower() == paymentType then
            return true
        end
    end

    return false
end

exports('IsPaymentTypeAllowed', isPaymentTypeAllowed)

exports('GetPaymentsType', function()
    local paymentTypes = {}
    if type(Config.PaymentsType) == 'string' then
        paymentTypes[1] = Config.PaymentsType:lower()
    elseif type(Config.PaymentsType) == 'table' then
        for key, value in pairs(Config.PaymentsType) do
            local configuredType = type(key) == 'number' and value or (value == true and key or nil)
            if type(configuredType) == 'string' then
                paymentTypes[#paymentTypes + 1] = configuredType:lower()
            end
        end
    end
    return paymentTypes
end)

local function isShellAllowed(shell, propertyType)
    shell = tostring(shell or '')
    if propertyType == 'mlo' then return shell == 'mlo' end

    local ok, registered = pcall(function()
        return exports['forge-housing']:GetShells()
    end)

    return ok and type(registered) == 'table' and shell ~= 'mlo' and registered[shell] ~= nil and ((propertyType=='ipl' and registered[shell].ipl~=nil) or (propertyType=='shell' and registered[shell].ipl==nil))
end

local function notifyPlayer(source, description, notifyType)
    if pr_lib.notify and pr_lib.notify.NotifyPlayer then
        pr_lib.notify.NotifyPlayer(source, {
            title = HousingT('Imobiliaria'),
            description = description,
            type = notifyType or 'error',
        })
    end
end

local function canManageFurniture(source)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player or not Player.PlayerData then return false end
    if RealtorAdminAllowed(source) then return true end
    local job = Player.PlayerData.job
    if not job or not RealtorJobs[job.name] then return false end
    local grade = job.grade
    grade = type(grade) == 'table' and (grade.level or grade.grade) or grade
    return (tonumber(grade) or 0) >= (tonumber(Config.RealtorPerms.manageFurniture) or 2)
end

local furnitureExports = {
    UpsertFurnitureCategory = function(...) return exports['forge-housing']:UpsertFurnitureCategory(...) end,
    DeleteFurnitureCategory = function(...) return exports['forge-housing']:DeleteFurnitureCategory(...) end,
    UpsertFurniture = function(...) return exports['forge-housing']:UpsertFurniture(...) end,
    DeleteFurniture = function(...) return exports['forge-housing']:DeleteFurniture(...) end,
}

local function furnitureMutation(source, exportName, ...)
    if not canManageFurniture(source) then return { success = false, message = HousingT('Sem permissao para gerenciar moveis.') } end
    local handler = furnitureExports[exportName]
    if not handler then return { success = false, message = HousingT('Operacao de catalogo invalida.') } end
    local ok, success, value = pcall(handler, ...)
    if not ok then return { success = false, message = tostring(success) } end
    if not success then return { success = false, message = tostring(value or HousingT('Operacao recusada.')) } end
    return { success = true, catalog = value }
end

pr_lib.callback.register('forge-realtor:server:getFurnitureCatalog', function(source)
    if not canManageFurniture(source) then return { success = false, message = HousingT('Sem permissao.') } end
    return { success = true, catalog = exports['forge-housing']:GetFurnitureCatalog() }
end)

pr_lib.callback.register('forge-realtor:server:saveFurnitureCategory', function(source, data)
    return furnitureMutation(source, 'UpsertFurnitureCategory', data)
end)

pr_lib.callback.register('forge-realtor:server:deleteFurnitureCategory', function(source, id)
    return furnitureMutation(source, 'DeleteFurnitureCategory', id)
end)

pr_lib.callback.register('forge-realtor:server:saveFurniture', function(source, payload)
    if type(payload) ~= 'table' then return { success = false, message = HousingT('Dados invalidos.') } end
    local payment = type(payload.item) == 'table' and tostring(payload.item.payment or ''):lower() or ''
    if payment ~= '' and not isPaymentTypeAllowed(payment) then
        return { success = false, message = HousingT('Forma de pagamento nao permitida no Config.PaymentsType.') }
    end
    return furnitureMutation(source, 'UpsertFurniture', payload.categoryId, payload.item, payload.originalObject)
end)

pr_lib.callback.register('forge-realtor:server:deleteFurniture', function(source, object)
    return furnitureMutation(source, 'DeleteFurniture', object)
end)
RegisterNetEvent('QBCore:Server:UpdateObject', function()
	if source ~= '' then return false end
	QBCore = exports['qb-core']:GetCoreObject() 
end)

RegisterNetEvent("forge-realtor:server:updateProperty", function(updateType, property_id, data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not RealtorJobs[Player.PlayerData.job.name] then return false end
    if type(data) ~= 'table' then return false end
    local permissions={UpdateOwner='sellProperty',UpdateForSale='changePropertyForSale',DeleteProperty='deleteProperty',
        UpdateCategory='manageProperty',UpdateShell='manageProperty',UpdatePrice='manageProperty',UpdateDescription='manageProperty',UpdateImgs='manageProperty',
        UpdateDoor='manageProperty',UpdateGarage='manageProperty',UpdateApartment='setApartments'}
    local permission=permissions[updateType]
    local grade=Player.PlayerData.job.grade
    grade=type(grade)=='table' and grade.level or grade
    if not permission or not RealtorIsBoss(src) then return false end

    if updateType == 'UpdateShell' and not isShellAllowed(data.shell, 'shell') then
        notifyPlayer(src, HousingT('A shell selecionada nao esta registrada no forge-housing.'))
        return false
    end

    if updateType == 'UpdateOwner' then
        data.targetSrc = tonumber(data.targetSrc)

        if not data.targetSrc or not QBCore.Functions.GetPlayer(data.targetSrc) then
            notifyPlayer(src, HousingT('O jogador informado nao esta online.'))
            return false
        end


    end

    if updateType=='UpdateImgs' then
        data.imgs=RealtorValidatePhotos(src,data.imgs,property_id)
        if not data.imgs then return false end
        RealtorLinkPhotos(src,data.imgs,property_id)
    end
    data.realtorSrc = src
    TriggerEvent("forge-housing:server:updateProperty", updateType, property_id, data)
end)
local function sanitizeHouseObject(data)
    local object = type(data) == 'table' and data.house_object or nil
    if object == nil then return nil end
    if data.propertyType == 'mlo' then return nil end

    local allowed = false
    for i = 1, #(Config.HouseObjects or {}) do
        if tostring(Config.HouseObjects[i].model) == tostring(object.model) then
            allowed = true
            break
        end
    end
    if not allowed then return nil end

    local x, y, z = tonumber(object.x), tonumber(object.y), tonumber(object.z)
    if not x or not y or not z then return nil end
    return {
        model = tostring(object.model),
        x = math.floor(x * 100) / 100,
        y = math.floor(y * 100) / 100,
        z = math.floor(z * 100) / 100,
        heading = math.floor((tonumber(object.heading) or 0) * 100) / 100,
    }
end

local function registerRealtorProperty(src, data)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not RealtorJobs[Player.PlayerData.job.name] or type(data) ~= 'table' then return false end
    if not isShellAllowed(data.shell, data.propertyType) then
        notifyPlayer(src, HousingT('A shell selecionada nao esta autorizada ou nao foi configurada.'))
        return false
    end
    if not RealtorAllowed(src,'listNewProperty') then return false end
    data.extra_imgs=RealtorValidatePhotos(src,data.extra_imgs or {})
    if not data.extra_imgs then notifyPlayer(src,HousingT('Galeria inválida (máximo 12 fotos).')); return false end
    local categories={house=true,apartment=true,hotel=true,chalet=true,trailer=true}
    if not categories[data.category or 'house'] then return false end
    data.category=data.category or 'house'
    data.house_object = sanitizeHouseObject(data)
    data.realtorSrc = src
    local id,message=exports['forge-housing']:registerProperty(data, nil, src)
    if id then RealtorLinkPhotos(src,data.extra_imgs,id) end
    return id,message
end

RegisterNetEvent("forge-realtor:server:registerProperty", function(data)
    registerRealtorProperty(source, data)
end)

pr_lib.callback.register('forge-realtor:server:registerProperty', function(source, data)
    local id,message = registerRealtorProperty(source, data)
    return id and { success = true, propertyId = tostring(id) } or { success = false, message=message }
end)

RegisterNetEvent('forge-realtor:server:linkPropertyGarage', function(propertyId, garage)
    local src=source
    local player=QBCore.Functions.GetPlayer(src)
    if not player or not RealtorJobs[player.PlayerData.job.name] then return end
    if not pr_lib.garage.validateLink(propertyId,garage) then return end
    TriggerEvent('forge-housing:server:updateProperty','UpdatePropertyGarage',propertyId,{garage=garage,realtorSrc=src})
end)

RegisterNetEvent("forge-realtor:server:addTenantToApartment", function(data)
    -- Job check
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local PlayerData = Player.PlayerData
    if not RealtorJobs[PlayerData.job.name] then return false end

    data.realtorSrc = src
    -- Add tenant
    TriggerEvent("forge-housing:server:addTenantToApartment", data)
end)

pr_lib.callback.register("forge-realtor:server:getNames", function (source, data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local PlayerData = Player.PlayerData
    if not RealtorJobs[PlayerData.job.name] then return false end
    
    local names = {}
    for i = 1, #data do
        local target = QBCore.Functions.GetPlayerByCitizenId(data[i]) or QBCore.Functions.GetOfflinePlayerByCitizenId(data[i])
        if target then
            names[#names+1] = target.PlayerData.charinfo.firstname .. " " .. target.PlayerData.charinfo.lastname
        else
            names[#names+1] = HousingT("Unknown")
        end
    end
    
    return names
end)

if Config.UseItem then
    QBCore.Functions.CreateUseableItem(Config.ItemName, function(source, item)
        local src = source
        local Player = QBCore.Functions.GetPlayer(src)
        if Player.Functions.GetItemByName(item.name) ~= nil then
            TriggerClientEvent("forge-realtor:client:toggleUI", src)
        end
    end)
end
