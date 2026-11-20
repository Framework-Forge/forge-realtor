local ForgeHousing = exports['forge-housing']

local function getAvailableShells()
    local registered = ForgeHousing:GetShells() or {}
    local available = {}

    for name, shell in pairs(registered) do
        if name ~= 'mlo' then
            available[name] = shell
        end
    end

    return available
end

local function initialiseData()
	-- Get properties
	local properties = ForgeHousing:GetProperties()

	PropertiesTable = {}
	for _, property in pairs(properties) do
		PropertiesTable[#PropertiesTable+1] = property.propertyData
	end

	if not UiLoaded then return end

	local apartments = ForgeHousing:GetApartments()

	local ApartmentsTable = {}

	for _, apartment in pairs(apartments) do
		ApartmentsTable[#ApartmentsTable+1] = apartment
	end

	SendNUIMessage({
		action = "setShells",
		data = getAvailableShells()
	})

	SendNUIMessage({
		action = "setProperties",
		data = PropertiesTable
	})

	SendNUIMessage({
		action = "setApartments",
		data = ApartmentsTable
	})
end

CreateThread(function()
	if GetResourceState('forge-housing') ~= 'started' then return end
	initialiseData()
end)

AddEventHandler('forge-housing:client:initialisedProperties', initialiseData)
AddEventHandler('forge-realtor:client:uiReady', initialiseData)

local function removeProperty(propertyId)
    for i=#(PropertiesTable or {}),1,-1 do
        if tostring(PropertiesTable[i].property_id)==tostring(propertyId) then table.remove(PropertiesTable,i) end
    end
    SendNUIMessage({action='removeProperty',data=tostring(propertyId)})
end
RegisterNetEvent('forge-housing:client:removeProperty',removeProperty)
AddEventHandler('forge-housing:client:updatedProperty', function(propertyId)
    local property=ForgeHousing:GetProperty(propertyId)
    if not property then removeProperty(propertyId); return end
    PropertiesTable=PropertiesTable or {}
    local found=false
    for i=1,#PropertiesTable do
        if tostring(PropertiesTable[i].property_id)==tostring(propertyId) then
            PropertiesTable[i]=property.propertyData;found=true;break
        end
    end
    if not found then PropertiesTable[#PropertiesTable+1]=property.propertyData end
    SendNUIMessage({action='updateProperty',data=property.propertyData})
end)

--old is the old player apartment location, new is the new location
-- both have to be updated
AddEventHandler("forge-housing:client:updateApartment", function(old, new)

	local oldApt = ForgeHousing:GetApartment(old)

	SendNUIMessage({
		action = "updateApartment",
		data = oldApt
	})

	local newApt = ForgeHousing:GetApartment(new)

	SendNUIMessage({
		action = "updateApartment",
		data = newApt
	})
end)

RegisterNetEvent('forge-housing:client:addProperty', function(propertyData)
	PropertiesTable[#PropertiesTable+1] = propertyData

	SendNUIMessage({
		action = "updateProperty", -- if it cant find the property it will add it
		data = propertyData
	})
end)
