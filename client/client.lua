QBCore = exports['qb-core']:GetCoreObject()
PropertiesTable = {}
UiLoaded = false

local showBlipsForSale = false
local showBlipsOwned = false

local blipsForSale = {}
local blipsOwned = {}

local UIOpen = false
local UITempHidden = false
local staffTablet = false

local function getUiConfig()
    local uiConfig = {}

    for key, value in pairs(Config.RealtorPerms) do
        uiConfig[key] = value
    end

    local paymentTypes = {}
    if type(Config.PaymentsType) == 'string' then
        paymentTypes[1] = Config.PaymentsType
    elseif type(Config.PaymentsType) == 'table' then
        for key, value in pairs(Config.PaymentsType) do
            if type(key) == 'number' and type(value) == 'string' then
                paymentTypes[#paymentTypes + 1] = value
            elseif type(key) == 'string' and value == true then
                paymentTypes[#paymentTypes + 1] = key
            end
        end
    end

    if #paymentTypes == 0 then
        paymentTypes[1] = 'bank'
    end

    uiConfig.paymentsType = paymentTypes
    return uiConfig
end
local tabletObj, animationGeneration = nil, 0
local tabletDict='amb@code_human_in_bus_passenger_idles@female@tablet@idle_a'
local tabletAnim='idle_a'
local uiGeneration=0
function RealtorUIIsOpen() return UIOpen end
function RealtorUIGeneration() return uiGeneration end
local function stopTablet()
    animationGeneration=animationGeneration+1
    StopAnimTask(PlayerPedId(),tabletDict,tabletAnim,2.0)
    if tabletObj and DoesEntityExist(tabletObj) then DeleteEntity(tabletObj) end
    tabletObj=nil
end
local function doAnimation()
    stopTablet()
    if not UIOpen or UITempHidden then return end
    local generation=animationGeneration
    CreateThread(function()
        local model=joaat('ps-mdt')
        if not IsModelInCdimage(model) then model=joaat('prop_cs_tablet') end
        RequestAnimDict(tabletDict);RequestModel(model)
        local deadline=GetGameTimer()+5000
        while (not HasAnimDictLoaded(tabletDict) or not HasModelLoaded(model)) and GetGameTimer()<deadline do Wait(25) end
        if generation~=animationGeneration or not UIOpen or UITempHidden then SetModelAsNoLongerNeeded(model);return end
        if not HasAnimDictLoaded(tabletDict) or not HasModelLoaded(model) then SetModelAsNoLongerNeeded(model);return end
        local ped=PlayerPedId();local coords=GetEntityCoords(ped)
        tabletObj=CreateObject(model,coords.x,coords.y,coords.z+0.2,true,true,false)
        AttachEntityToEntity(tabletObj,ped,GetPedBoneIndex(ped,28422),-0.05,0.0,0.0,0.0,-90.0,0.0,true,true,false,true,1,true)
        SetModelAsNoLongerNeeded(model)
        while generation==animationGeneration and UIOpen and not UITempHidden do
            if not IsEntityPlayingAnim(ped,tabletDict,tabletAnim,3) then TaskPlayAnim(ped,tabletDict,tabletAnim,3.0,2.0,-1,49,0,false,false,false) end
            Wait(1000)
        end
    end)
end

RegisterNetEvent('QBCore:Server:UpdateObject', function()
	if source ~= '' then return false end
	QBCore = exports['qb-core']:GetCoreObject()
end)

local function loadFurnitureCatalog()
    local response = pr_lib.callback.await('forge-realtor:server:getFurnitureCatalog', 10000)
    if response and response.success then
        SendNUIMessage({ action = 'setFurnitureCatalog', data = response.catalog })
    end
end

RegisterNetEvent('forge-realtor:client:furnitureCatalogUpdated', function(catalog)
    SendNUIMessage({ action = 'setFurnitureCatalog', data = catalog })
end)
local function publishRealtorGrade(jobInfo)
    local level = -1
    if jobInfo and RealtorJobs[jobInfo.name] then
        level = tonumber(type(jobInfo.grade) == 'table' and jobInfo.grade.level or jobInfo.grade) or -1
    end
    if staffTablet then level = math.max(level, tonumber(Config.RealtorPerms.manageFurniture) or 2) end
    SendNUIMessage({action='setRealtorGrade',data=level})
end

local function toggleUI(bool,ownerId,staff)
    if bool and not UiLoaded then
        pr_lib.Notify({description=HousingT('UI not loaded!'),type='error'})
        return
    end
    if not bool then exports['forge-housing']:CancelIPLPreview() end
    if not bool and RealtorInteriorRelease then RealtorInteriorRelease() end
	uiGeneration=uiGeneration+1
	UIOpen = bool
    staffTablet = bool and staff == true
    if bool then
        local generation = uiGeneration
        publishRealtorGrade((QBCore.Functions.GetPlayerData() or {}).job)
        SendNUIMessage({action="setRealtorBoss",data=staffTablet})
        if not staffTablet then
            CreateThread(function()
                local boss=pr_lib.callback.await("forge-realtor:isBoss",10000)==true
                if UIOpen and generation == uiGeneration then SendNUIMessage({action="setRealtorBoss",data=boss}) end
            end)
        end
    end
    SendNUIMessage({action="setOwnerProperty",data=bool and ownerId and tostring(ownerId) or false})
	UITempHidden = false
	SetNuiFocusKeepInput(false)
	SetNuiFocus(bool, bool)
	SendNUIMessage({
		action = "setVisible",
		data = bool
	})
	SendNUIMessage({
		action = "setTempHide",
		data = false
	})

	if bool then doAnimation() else stopTablet() end

	if bool then
		CreateThread(function()
			Wait(100)
			loadFurnitureCatalog()
		end)
	end
end

RegisterNUICallback("uiLoaded", function (_, cb)
    UiLoaded = true
    cb({ready=true})
    SendNUIMessage({action='setConfig',data=getUiConfig()})
    TriggerEvent('forge-realtor:client:uiReady')
end)

RegisterNUICallback("hideUI", function(_, cb)
	toggleUI(false)
    if pr_lib.getOpenContextMenu and pr_lib.getOpenContextMenu()=='forge-realtor:doors' then pr_lib.hideContext(false) end
	cb(1)

end)

local function refreshBoss()
    local generation = uiGeneration
    local boss=pr_lib.callback.await('forge-realtor:isBoss',10000)==true
    if UIOpen and generation == uiGeneration then SendNUIMessage({action='setRealtorBoss',data=boss}) end
end
local function setRealtor(jobInfo)
    if UIOpen then CreateThread(refreshBoss) end
    publishRealtorGrade(jobInfo)
end
RegisterNetEvent("QBCore:Client:OnJobUpdate", setRealtor)
AddEventHandler('forge-realtor:client:uiReady',function()
    setRealtor((QBCore.Functions.GetPlayerData() or {}).job)
end)

AddEventHandler('QBCore:Client:OnPlayerLoaded', function()
	SendNUIMessage({
		action = "setConfig",
		data = getUiConfig()
	})
    local PlayerData = QBCore.Functions.GetPlayerData() or {}
	setRealtor(PlayerData.job)
end)

--this was mainly used for dev
AddEventHandler("onResourceStart", function(resName)
	if (GetCurrentResourceName() == resName) then
		Wait(2000)
		SendNUIMessage({
			action = "setConfig",
			data = getUiConfig()
		})

		local PlayerData = QBCore.Functions.GetPlayerData() or {}
		setRealtor(PlayerData.job)
	end
end)

if Config.UseCommand then
	RegisterCommand("housing", function()
		local PlayerData = QBCore.Functions.GetPlayerData()
		if not PlayerData.metadata["isdead"] and not PlayerData.metadata["inlaststand"] and not PlayerData.metadata["ishandcuffed"] and not IsPauseMenuActive() then
			if UIOpen and UITempHidden then
				SetHide(false)
				print(HousingT('[forge-realtor][ui] /housing recuperou a NUI temporariamente oculta.'))
			else
				toggleUI(not UIOpen)
			end
		end
	end, false)
end

RegisterNetEvent('forge-realtor:client:toggleUI', function()
	local PlayerData = QBCore.Functions.GetPlayerData()
    if not PlayerData.metadata["isdead"] and not PlayerData.metadata["inlaststand"] and not PlayerData.metadata["ishandcuffed"] and not IsPauseMenuActive() then
		toggleUI(not UIOpen)
	end
end)

local function openStaffTablet(isActive)
    local generation = uiGeneration
    local allowed = pr_lib.callback.await('forge-realtor:canOpenStaffTablet', 5000)
    if not isActive() or generation ~= uiGeneration then return false end
    if allowed ~= true then return 'Você não possui o ACE administrativo do Forge Core.' end
    if not UiLoaded then return 'O tablet ainda está carregando. Tente novamente.' end
    local player = QBCore.Functions.GetPlayerData()
    local metadata = player and player.metadata
    if not metadata or not player.citizenid or metadata.isdead or metadata.inlaststand or metadata.ishandcuffed or IsPauseMenuActive() then
        return 'O tablet não está disponível no estado atual do personagem.'
    end
    toggleUI(true, nil, true)
    return UIOpen
end

local function queueStaffTablet(isActive, finish)
    CreateThread(function()
        local ok, result = pcall(openStaffTablet, isActive)
        finish(ok and result or false)
    end)
    return true
end

exports('OpenForgeBossAdminPanel', function(_, isActive, finish)
    if GetInvokingResource() ~= 'forge-boss' then return false end
    return queueStaffTablet(isActive, finish)
end)

exports('OpenHousingAdminTablet', function(isActive, finish)
    if GetInvokingResource() ~= 'forge-housing' then return false end
    return queueStaffTablet(isActive, finish)
end)

RegisterNetEvent('forge-realtor:client:openStaffTablet', function()
    if source ~= 65535 then return end
    queueStaffTablet(function() return true end, function(result)
        if type(result) == 'string' then pr_lib.Notify({description=result,type='error'}) end
    end)
end)

-- Callbacks
RegisterNUICallback('setWaypoint',function(data,cb)
    local coords=pr_lib.callback.await('forge-realtor:waypoint',10000,data.property_id)
    if not coords or not tonumber(coords.x) or not tonumber(coords.y) then
        cb({success=false});pr_lib.Notify({description=HousingT('A entrada deste imóvel não está cadastrada.'),type='error'});return
    end
    SetNewWaypoint(coords.x+0.0,coords.y+0.0)
    pr_lib.Notify({description=HousingT('Entrada do imóvel marcada no GPS.'),type='success'})
    cb({success=true})
end)

RegisterNUICallback("updatePropertyData", function(data, cb)
	local property_id = data.property_id
	local newData = data.data
	local changeType = data.type

	if changeType == 'UpdateShell' then
		local currentShells = exports['forge-housing']:GetShells()
		local shellName = currentShells[newData.shell].hash

		if not IsModelInCdimage(shellName) then
			pr_lib.Notify({ description = HousingT('The Interior ')..newData.shell..HousingT(' does not exist!'), type = 'error'})
			return
		end
	end

	TriggerServerEvent("forge-realtor:server:updateProperty", changeType, property_id, newData)
	cb("ok")
end)

RegisterNUICallback("addTenantToApartment", function(data, cb)
	TriggerServerEvent("forge-realtor:server:addTenantToApartment", data)
	cb("ok")
end)

RegisterNUICallback("getNames", function(data, cb)
	if not data then return end
	local names = pr_lib.callback.await("forge-realtor:server:getNames", 10000, data)
	cb(names)
end)

RegisterNUICallback("startZonePlacement", function (data, cb)
	 cb(1)
	SetHide(true)

	local type = data.type
	local property_id = data.property_id
    if type=='garage' then
        local started=pr_lib.garage.createPropertyGarage({propertyId=property_id,label=HousingT('Garagem do imóvel ')..tostring(property_id),deferSave=true,
            vehicleTypes={'car','motorcycle','cycles'},positionVehicles=true,
            placeCoords=function()
                local pending=promise.new();ZoneThread('garage',pending)
                if not Citizen.Await(pending) then return end
                local c=GetEntityCoords(PlayerPedId())
                return {x=c.x,y=c.y,z=c.z,h=GetEntityHeading(PlayerPedId()),length=3,width=5}
            end},function(result)
                if result and result.success and result.draft then
                    local saved=pr_lib.garage.commitPropertyGarageDraft({propertyId=property_id,draft=result.draft})
                    if saved and saved.success then
                        TriggerServerEvent('forge-realtor:server:linkPropertyGarage',property_id,saved.data)
                        SendNUIMessage({action='garageMade',data=saved.data})
                    else pr_lib.Notify({description=saved and saved.message or HousingT('Não foi possível salvar a garagem.'),type='error'}) end
                end
                SetHide(false)
            end)
        if not started then SetHide(false);pr_lib.Notify({description=HousingT('Nenhum editor de garagem disponível.'),type='error'}) end
        return
    end

	local newDataPromise = promise.new()
	ZoneThread(type, newDataPromise)
	local success = Citizen.Await(newDataPromise)
	if not success then return end
	local ped = pr_lib.cache.ped
	local newData = GetEntityCoords(ped)
	local newData = {x = newData.x, y = newData.y, z = newData.z, h = MathFloor(GetEntityHeading(ped))}
	if type == "door" then
		type = "UpdateDoor"
	elseif type == "garage" then
		type = "UpdateGarage"

		SendNUIMessage({
			action = "garageMade",
			data = {
				x = MathFloor(newData.x),
				y = MathFloor(newData.y),
				z = MathFloor(newData.z),
				h = MathFloor(newData.h),
				length = 3.0,
				width = 5.0,
			}
		})
	end

	local streetHash = GetStreetNameAtCoord(newData.x, newData.y, newData.z)
	local street = GetStreetNameFromHashKey(streetHash)

	local regionHash = GetNameOfZone(newData.x, newData.y, newData.z)
	local region = GetLabelText(regionHash)
	local data
	if type == "UpdateGarage" then
        data = {
            garage = newData,
            street = street,
            region = region,
        }
        TriggerServerEvent("forge-realtor:server:updateProperty", type, property_id, data)
	else
        data = {
            door = newData,
            street = street,
            region = region,
        }
        TriggerServerEvent("forge-realtor:server:updateProperty", type, property_id, data)
	end
end)


function SetHide(bool)
    if not UIOpen then return end
    UITempHidden=bool==true
    SendNUIMessage({action='setTempHide',data=UITempHidden})
    SetNuiFocusKeepInput(false)
    SetNuiFocus(not UITempHidden,not UITempHidden)
    if UITempHidden then stopTablet() else doAnimation() end
end
function RealtorRestoreTablet(generation)
    if generation~=uiGeneration or not UIOpen then return end
    SetHide(false)
end
AddEventHandler('onResourceStop',function(resource)
    if resource~=GetCurrentResourceName() then return end
    UIOpen=false;uiGeneration=uiGeneration+1;stopTablet()
    SetNuiFocusKeepInput(false);SetNuiFocus(false,false)
end)

-- For the zone placement. At some point I will make a proper system but its not a big deal, it works.
function ZoneThread(type, promise)
	local findingZone = true

	-- default for door
	local length = 2.0
    local width = 1.0
    local zoff = 2.0
    local height = 2.5

	if type == "garage" then
		pr_lib.Notify({description=HousingT("Best to get in a vehicle to see how the zone would look."), type="error"})

		length = 3.0
		width = 5.0
	end

	CreateThread(function()
		while findingZone do
			local coords = GetEntityCoords(pr_lib.cache.ped)
			local x = coords.x
			local y = coords.y
			local z = coords.z
			local heading = GetEntityHeading(pr_lib.cache.ped)
			DrawMarker(43, x, y, z + zoff, 0.0, 0.0, 0.0, 0.0, 180.0, -heading, length, width, height, 255, 0, 0, 50, false, false, 2, nil, nil, false)	
			if (IsControlJustPressed(0,191) or IsDisabledControlJustPressed(0,191)) then -- Enter
				findingZone = false
				SetHide(false)
				promise:resolve(true)
			end
			if (IsControlJustPressed(0,177) or IsDisabledControlJustPressed(0,177) or not UIOpen) then -- Backspace / closed tablet
				findingZone = false
				SetHide(false)
				promise:resolve(false)
			end
			Wait(0)
			DisableControlAction(0, 199, true) -- P
			DisableControlAction(0, 200, true) -- ESC
			DisableControlAction(0, 104, true) -- H 
		end
	end)
end

RegisterNUICallback("getBlipBooleans", function (_, cb)
	cb({
		showBlipsForSale = showBlipsForSale,
		showBlipsOwned = showBlipsOwned,
	})
end)

RegisterNUICallback("showBlipsForSale", function (bool, cb)
	if bool then
		showBlipsForSale = true
		CreateBlipsOnMap("forSale")
	else
		showBlipsForSale = false
		RemoveBlipsOnMap("forSale")
	end
	cb(1)
end)

RegisterNUICallback("showBlipsOwned", function (bool, cb)
	if bool then
		showBlipsOwned = true
		CreateBlipsOnMap("owned")
	else
		showBlipsOwned = false
		RemoveBlipsOnMap("owned")
	end
	cb(1)
end)

function CreateBlipsOnMap(type)
	if type ~= "forSale" and type ~= "owned" then return end
	local blipsTable = type == "forSale" and blipsForSale or blipsOwned
	local nameType = type == "forSale" and HousingT("Property For Sale") or HousingT("Owned Property")

	RemoveBlipsOnMap(type)
	for k, data in pairs(PropertiesTable) do
		if not data.apartment then
			local isForSale = data.for_sale
			local owner = data.owner

			local coords = data.door_data
			if type(coords) == 'table' and type(coords[1]) == 'table' then coords = coords[1] end
			if type(coords) == 'table' and coords.x and coords.y and coords.z then
				local blipName = '('..nameType..')' .. ' ' .. data.street .. ' ' .. data.property_id
				if type == "forSale" and isForSale then
					local blip = CreateBlip(coords, blipName)
					blipsTable[#blipsTable + 1] = blip
				elseif type == "owned" and (owner and not isForSale) then
					local blip = CreateBlip(coords, blipName)
					blipsTable[#blipsTable + 1] = blip
				end
			end
		end
	end
end

function CreateBlip(coords, blipName)
	local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
	SetBlipSprite(blip, 375)
	SetBlipDisplay(blip, 4)
	SetBlipScale(blip, 0.7)
	SetBlipColour(blip, 2)
	SetBlipAsShortRange(blip, true)
	BeginTextCommandSetBlipName("STRING")
	AddTextComponentString(blipName)
	EndTextCommandSetBlipName(blip)
	return blip
end

function RemoveBlipsOnMap(type)
	if type == "forSale" then
		for k, v in pairs(blipsForSale) do
			RemoveBlip(v)
		end
	elseif type == "owned" then
		for k, v in pairs(blipsOwned) do
			RemoveBlip(v)
		end
	end
end

local function handleFurnitureMutation(callbackName, data, cb)
    local response = pr_lib.callback.await(callbackName, 15000, data)
    if response and response.success and response.catalog then
        SendNUIMessage({ action = 'setFurnitureCatalog', data = response.catalog })
    end
    cb(response or { success = false, message = HousingT('Sem resposta do servidor.') })
end

RegisterNUICallback('furniture:saveCategory', function(data, cb)
    handleFurnitureMutation('forge-realtor:server:saveFurnitureCategory', data, cb)
end)

RegisterNUICallback('furniture:deleteCategory', function(data, cb)
    handleFurnitureMutation('forge-realtor:server:deleteFurnitureCategory', data.id, cb)
end)

RegisterNUICallback('furniture:saveItem', function(data, cb)
    handleFurnitureMutation('forge-realtor:server:saveFurniture', data, cb)
end)

RegisterNUICallback('furniture:deleteItem', function(data, cb)
    handleFurnitureMutation('forge-realtor:server:deleteFurniture', data.object, cb)
end)
exports('OpenOwnerTablet',function(id)
    if not exports['forge-housing']:CanOpenOwnerTablet(id) then return false end
    toggleUI(true,id)
    return UIOpen
end)
RegisterNUICallback('ownerFurniture',function(data,cb)
    toggleUI(false)
    cb({success=exports['forge-housing']:OpenPropertyFurniture(data.property_id,data.furniture_id)==true})
end)
RegisterNUICallback('ownerData',function(data,cb)
    local management=pr_lib.callback.await('forge-housing:cb:getPropertyManagement',10000,data.property_id)
    local nearby=management and pr_lib.callback.await('forge-housing:cb:getNearbyPlayers',10000) or {}
    local property=exports['forge-housing']:GetProperty(data.property_id)
    local furniture=pr_lib.callback.await('forge-housing:cb:ownerFurnitureList',10000,data.property_id) or {}
    cb({furniture=furniture,management=management,nearby=nearby,street=property and property.propertyData.street,ipl=property and property.shellData and property.shellData.ipl~=nil})
end)
RegisterNUICallback('ownerAction',function(data,cb)
    local actions={giveKey='givePropertyKey',revokeKey='revokePropertyKey',giveAdmin='givePropertyAdmin',revokeAdmin='revokePropertyAdmin',pay='payPropertyTaxes',transfer='transferProperty'}
    local action=actions[data.action]
    if not action then cb({success=false});return end
    local success,message=pr_lib.callback.await('forge-housing:cb:'..action,45000,data.property_id,data.target,data.price,data.revision)
    cb({success=success==true,message=message})
end)

RegisterNUICallback('ownerFurnitureVisibility',function(data,cb)
    cb(pr_lib.callback.await('forge-housing:cb:furnitureVisibility',10000,data.property_id,data.id,data.hidden==true) or {success=false})
end)

exports('OpenPropertyDetails',function(id,reserve,hotelState)
    if not UiLoaded then
        pr_lib.Notify({description=HousingT('UI not loaded!'),type='error'})
        return false
    end
    local ok,response=pcall(pr_lib.callback.await,'forge-realtor:catalog',10000,id)
    if not ok or not response or not response.success then
        pr_lib.Notify({description='Não foi possível consultar o imóvel. Tente novamente.',type='error'})
        return false
    end
    local found=response.properties and response.properties[1]
    if not found then pr_lib.Notify({description='Imóvel não encontrado.',type='error'});return false end
    toggleUI(true)
    SendNUIMessage({action='openPropertyDetails',data={property=found,reserve=reserve==true,hotelState=hotelState}})
    return true
end)

exports('OpenHotelCatalog',function(id,name)
    if not UiLoaded then
        pr_lib.Notify({description=HousingT('UI not loaded!'),type='error'})
        return false
    end
    toggleUI(true)
    SendNUIMessage({action='openHotelCatalog',data={id=tostring(id),name=name}})
    return true
end)
