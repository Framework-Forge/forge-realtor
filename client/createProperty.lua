function MathFloor(val)
    return math.floor(val * 100) / 100
end

local houseObjectPreview = nil
local shellInteriorPreview = nil

local function deleteShellInteriorPreview()
    if shellInteriorPreview and DoesEntityExist(shellInteriorPreview) then
        SetEntityAsMissionEntity(shellInteriorPreview, true, true)
        DeleteEntity(shellInteriorPreview)
    end
    shellInteriorPreview = nil
end

local function deleteHouseObjectPreview()
    if houseObjectPreview and DoesEntityExist(houseObjectPreview) then
        SetEntityAsMissionEntity(houseObjectPreview, true, true)
        DeleteEntity(houseObjectPreview)
    end
    houseObjectPreview = nil
end

local function spawnHouseObjectPreview(data)
    deleteHouseObjectPreview()
    if type(data) ~= 'table' or not data.model or not data.x or not data.y or not data.z then return end

    local model = type(data.model) == 'number' and data.model or joaat(data.model)
    RequestModel(model)
    local timeout = GetGameTimer() + 5000
    while not HasModelLoaded(model) and GetGameTimer() < timeout do Wait(0) end
    if not HasModelLoaded(model) then return end

    houseObjectPreview = CreateObjectNoOffset(model, data.x + 0.0, data.y + 0.0, data.z + 0.0, false, false, false)
    if houseObjectPreview and houseObjectPreview ~= 0 then
        SetEntityHeading(houseObjectPreview, tonumber(data.heading) or 0.0)
        FreezeEntityPosition(houseObjectPreview, true)
        SetEntityAsMissionEntity(houseObjectPreview, true, true)
    end
    SetModelAsNoLongerNeeded(model)
end

local createProperty = {
    creating = false,
    street = "",
    region = "",
    description = "",
    for_sale = 1,
    price = 0,
    shell = "",
    door_data = nil,
    garage_data = nil,
    garage_draft = nil,
    zone_data = nil,
    tax_data = {},
    house_object = nil,

    startCreating = function(self)
        self.creating = true
    end,

    cancelCreating = function(self)
        if RealtorInteriorRelease then RealtorInteriorRelease() end
        self.interiorReady=false;self.shellOrigin=nil
        self.creating = false
        for _,key in ipairs({'enterprise_id','unit_number','unit_floor','hourly_rate','daily_rate','hotel_entry'}) do self[key]=nil end
        self.description = ""
        self.for_sale = false
        self.price = 0
        self.shell = ""
        self.door_data = nil
        self.garage_data = nil
        self.garage_draft = nil
        self.zone_data = nil
        self.tax_data = {}
        self.extra_imgs = {}
        self.house_object = nil
        deleteHouseObjectPreview()
        self.propertyType = nil
        self.street = ''
        self.region = ''
        self.creating = false
        for _,key in ipairs({'enterprise_id','unit_number','unit_floor','hourly_rate','daily_rate','hotel_entry'}) do self[key]=nil end
    end,

    setTextFields = function(self, data)
        if data.propertyType and self.propertyType and data.propertyType~=self.propertyType then
            self.door_data=nil;self.zone_data=nil;self.interiorReady=false;self.shellOrigin=nil
            RealtorInteriorRelease()
        end
        if data.propertyType then self.propertyType=data.propertyType end
        if self.shell~='' and self.shell~=data.shell then
            self.interiorReady=false
            for _,door in ipairs(self.door_data or {}) do door.exit=nil end
        end
        self.category = data.category or 'house'
        for _,key in ipairs({'enterprise_id','unit_number','unit_floor','hourly_rate','daily_rate','hotel_entry'}) do self[key]=data[key] end
        self.description = data.description
        self.for_sale = data.for_sale==true or data.for_sale==1
        self.price = data.price
        self.shell = data.shell
        self.extra_imgs = type(data.extra_imgs)=='table' and data.extra_imgs or {}
        for i,meta in ipairs(data.doors or {}) do
            if self.door_data and self.door_data[i] then
                self.door_data[i].description=meta.description
                self.door_data[i].maxDistance=meta.maxDistance
            end
        end
        self.tax_data = type(data.tax_data) == 'table' and data.tax_data or {}
    end,

    placingZone = function(self, type, propertyType, index)
        if propertyType~='mlo' and type=='door' and not self.interiorReady then return false end
        local ped = pr_lib.cache.ped
        local function createZone()
            local zoneDataPromise = promise.new()
            pr_lib.showTextUI(HousingT('[ENTER] Confirmar posição da porta | [BACKSPACE] Cancelar'))
            ZoneThread(type, zoneDataPromise)

            local success = Citizen.Await(zoneDataPromise)
            if not success then return false end

            pr_lib.hideTextUI()
            local coords = GetEntityCoords(ped)
            return {
                x = MathFloor(coords.x),
                y = MathFloor(coords.y),
                z = MathFloor(coords.z),
                h = MathFloor(GetEntityHeading(ped))
            }
        end

        local function setZoneData(zoneData, length, width, notifyMessage)
            zoneData.length = length
            zoneData.width = width
            if notifyMessage then
                pr_lib.Notify({ description = notifyMessage, type = 'success' })
            end
        end

        if propertyType == 'mlo' then
            if type == 'zone' then
                local zoneData = RealtorZoneCreator.polyCreator()
                if not zoneData then return false end

                self.zone_data = zoneData
            elseif type == "door" then
                local data = RealtorZoneCreator.mloDoor()
                if not data then return false end

                self.door_data = self.door_data or {}
                local doorIndex = (tonumber(index) or #self.door_data) + 1
                self.door_data[doorIndex] = data
            elseif type == "garage" then
                local zoneData = createZone()
                if not zoneData then return false end
                setZoneData(zoneData, 3.0, 5.0, HousingT('Garage was set!'))
                self.garage_data = zoneData
            end
        else
            if type == "garden" then
                self.zone_data = RealtorZoneCreator.polyCreator()
                goto skip
            end

            local zoneData = createZone()
            if not zoneData then return false end

            if type == "door" then
                zoneData.locked = true
                setZoneData(zoneData, 1.5, 2.2, HousingT('Door was set!'))
                self.door_data = self.door_data or {}
                local doorIndex = (tonumber(index) or #self.door_data) + 1
                zoneData.exit=self.door_data[doorIndex] and self.door_data[doorIndex].exit
                self.door_data[doorIndex] = zoneData
                if self.door_data[1] then self.door_data[1].origin=self.shellOrigin end
            elseif type == "garage" then
                setZoneData(zoneData, 3.0, 5.0, HousingT('Garage was set!'))
                self.garage_data = zoneData
            end
        end

        ::skip::
        local coords = GetEntityCoords(ped)
        self.street = GetStreetNameFromHashKey(GetStreetNameAtCoord(coords.x, coords.y, coords.z)) or HousingT('Unknown')
        self.region = GetLabelText(GetNameOfZone(coords.x, coords.y, coords.z)) or HousingT('Unknown')
        self.propertyType = propertyType
        return true
    end,

    previewShell = function(self,selectedShell,kind)
        local result=RealtorSelectInterior(kind,selectedShell)
        self.interiorReady=result.success==true
        if result.success then
            self.shell=result.shell;self.shellOrigin=result.origin;self.propertyType=kind
            for _,door in ipairs(self.door_data or {}) do door.exit=nil end
            if self.door_data and self.door_data[1] then self.door_data[1].origin=self.shellOrigin end
        end
        return result
    end,

    placeHouseObject = function(self)
        local models = {}
        for i = 1, #(Config.HouseObjects or {}) do
            local model = Config.HouseObjects[i] and Config.HouseObjects[i].model
            if model then models[#models + 1] = model end
        end
        if #models == 0 then
            pr_lib.Notify({ description = HousingT('Nenhum modelo configurado em Config.HouseObjects.'), type = 'error' })
            return false
        end

        SetHide(true)
        pr_lib.showTextUI(HousingT('[SETA CIMA/BAIXO] Modelo | [SCROLL] Altura | [SETA ESQ./DIR.] Girar | [MOUSE 1] Posicionar | [BACKSPACE] Cancelar'))
        local placementPromise = promise.new()
        local started = pr_lib.devtools.placeObject(models[1], 1, function(result)
            placementPromise:resolve(result)
        end, {
            models = models,
            freezePlayer = true,
            scrollAdjustsHeight = true,
            modelCycleWithArrows = true,
            confirmOnPlace = true,
            heightStep = 0.05,
            previewAlpha = 170,
        })

        if not started then
            pr_lib.hideTextUI()
            SetHide(false)
            pr_lib.Notify({ description = HousingT('Ja existe uma ferramenta de posicionamento ativa.'), type = 'error' })
            return false
        end

        local result = Citizen.Await(placementPromise)
        pr_lib.hideTextUI()
        SetHide(false)
        if not result then return false end

        self.house_object = {
            model = result.model,
            x = tonumber(result.x),
            y = tonumber(result.y),
            z = tonumber(result.z),
            heading = tonumber(result.heading) or 0.0,
        }
        spawnHouseObjectPreview(self.house_object)
        pr_lib.Notify({ description = HousingT('Casa externa posicionada. Finalize o cadastro para salva-la.'), type = 'success' })
        return true
    end,

    removeHouseObject = function(self)
        self.house_object = nil
        deleteHouseObjectPreview()
        pr_lib.Notify({ description = HousingT('Casa externa removida do cadastro.'), type = 'success' })
        return true
    end,

    removeDoor = function(self, index)
        if type(self.door_data) ~= 'table' then return end
        table.remove(self.door_data, index)
        if self.door_data[1] then self.door_data[1].origin=self.shellOrigin end
        pr_lib.Notify({ description = HousingT('Door was removed!'), type = 'error'})
    end,

    removeGarage = function(self)
        self.garage_data = nil
        self.garage_draft = nil
        pr_lib.Notify({ description = HousingT('Garage was removed!'), type = 'error'})
        return true
    end,

    removeGarden = function(self)
        self.zone_data = nil
        pr_lib.Notify({ description = HousingT('Garden was removed!'), type = 'error'})
        return true
    end,

    prepareGarage = function(self)
        if not pr_lib.garage.getProvider() then
            pr_lib.Notify({ description = HousingT('Nenhum sistema de garagem está iniciado.'), type = 'error' })
            SetHide(false)
            return false
        end

        local coords = GetEntityCoords(pr_lib.cache.ped)
        self.street = GetStreetNameFromHashKey(GetStreetNameAtCoord(coords.x, coords.y, coords.z)) or self.street or HousingT('Imovel')
        self.region = GetLabelText(GetNameOfZone(coords.x, coords.y, coords.z)) or self.region or HousingT('Unknown')

        local draftId = ('draft:%s:%s'):format(GetPlayerServerId(PlayerId()), GetGameTimer())
        local completed = false
        local function finishGarageDraft(result, source)
            if completed then return end

            local success = result and result.success == true and type(result.draft) == 'table'
            local ok, finishError = pcall(function()
                if success then
                    self.garage_draft = result.draft
                    pr_lib.Notify({ description = HousingT('Garagem configurada. Finalize o cadastro para salva-la.'), type = 'success' })
                elseif result and result.message and not result.cancelled then
                    pr_lib.Notify({ description = result.message, type = 'error' })
                end

                SendNUIMessage({
                    action = 'garageDraftPrepared',
                    data = {
                        success = success,
                        cancelled = result and result.cancelled == true or false,
                    }
                })
            end)

            if not ok then
                print((HousingT('[forge-realtor][garage] erro ao processar retorno: %s')):format(tostring(finishError)))
            end

            completed = true
            SetHide(false)
            print((HousingT('[forge-realtor][garage] editor finalizado via %s (success=%s).')):format(source or 'unknown', tostring(success)))
        end


        local started = pr_lib.garage.createPropertyGarage({
            placeCoords = function()
                if self:placingZone('garage', self.propertyType) then return self.garage_data end
            end,
            propertyId = draftId,
            label = ('Garagem %s'):format(self.street ~= '' and self.street or HousingT('Imovel')),
            vehicleTypes = { 'car', 'motorcycle', 'cycles' },
            positionVehicles = true,
            deferSave = true,
        }, function(result)
            finishGarageDraft(result, 'callback')
        end)

        if not started and not completed then
            finishGarageDraft({
                success = false,
                message = HousingT('Nao foi possivel iniciar o editor da garagem.'),
            }, 'start_failed')
        end

        return started == true
    end,

    createProperty = function(self)
        if self.propertyType~='mlo' and not self.interiorReady then return false end
        self.shell = self.propertyType == 'mlo' and 'mlo' or self.shell
        local garageDraft = self.garage_draft
        local data = {
            street = self.street,
            region = self.region,
            description = self.description,
            category = self.category,
            enterprise_id=self.enterprise_id,unit_number=self.unit_number,unit_floor=self.unit_floor,hourly_rate=self.hourly_rate,daily_rate=self.daily_rate,hotel_entry=self.hotel_entry,
            for_sale = self.for_sale,
            price = self.price,
            shell = self.shell,
            door_data = self.door_data,
            garage_data = {},
            zone_data = self.zone_data,
            tax_data = self.tax_data,
            extra_imgs = self.extra_imgs,
            house_object = self.house_object,
            propertyType = self.propertyType
        }

        local response = pr_lib.callback.await('forge-realtor:server:registerProperty', 15000, data)
        if not response or not response.success or not response.propertyId then
            pr_lib.Notify({ description = response and response.message or HousingT('Nao foi possivel registrar a propriedade.'), type = 'error' })
            return {success=false,message=response and response.message or HousingT('Não foi possível registrar a propriedade.')}
        end

        local propertyId = response.propertyId
        if garageDraft then
            if not pr_lib.garage.getProvider() then
                pr_lib.Notify({ description = HousingT('Nenhum sistema de garagem está iniciado; a casa foi criada sem garagem.'), type = 'error' })
            else
                local garageResult = pr_lib.garage.commitPropertyGarageDraft({
                    propertyId = propertyId,
                    draft = garageDraft,
                })
                if garageResult and garageResult.success then
                    TriggerServerEvent('forge-realtor:server:linkPropertyGarage', propertyId, garageResult.data)
                else
                    local reason = garageResult and garageResult.message or HousingT('Falha desconhecida.')
                    pr_lib.Notify({ description = (HousingT('A casa foi criada, mas a garagem nao foi salva: %s')):format(reason), type = 'error' })
                end
            end
        end

        pr_lib.Notify({ description = HousingT('Propriedade criada com sucesso!'), type = 'success' })
        deleteHouseObjectPreview()
        self:cancelCreating()
        return true
    end,
}

RegisterNUICallback("create:startCreating", function(data, cb)
    createProperty:startCreating()
    cb("ok")
end)

RegisterNUICallback("create:cancelCreating", function(data, cb)
    createProperty:cancelCreating()
    cb("ok")
end)

RegisterNUICallback("create:setTextFields", function(data, cb)
    createProperty:setTextFields(data)
    cb("ok")
end)

RegisterNUICallback("create:confirmListing", function(data, cb)
    cb(createProperty:createProperty())
end)

RegisterNUICallback("create:createZone", function(data, cb)
    SetHide(true)
    local type, propertyType, index = data.type, data.propertyType, data.index
    if type == 'garage' then
        cb(createProperty:prepareGarage())
        return
    end

    local result=createProperty:placingZone(type, propertyType, index)
    SetHide(false)
    cb(result)
end)

RegisterNUICallback("create:previewShell", function(data, cb)
    cb(createProperty:previewShell(data and data.shell,data and data.propertyType))
end)

RegisterNUICallback("create:createHouseObject", function(data, cb)
    cb(createProperty:placeHouseObject())
end)

RegisterNUICallback("create:removeHouseObject", function(data, cb)
    cb(createProperty:removeHouseObject())
end)

RegisterNUICallback("create:removeGarage", function(data, cb)
    cb(createProperty:removeGarage())
end)

RegisterNUICallback("create:removeGarden", function(data, cb)
    cb(createProperty:removeGarden())
end)

RegisterNUICallback("create:removeDoor", function(index, cb)
    createProperty:removeDoor(index+1)
    cb("ok")
end)

RegisterNUICallback('create:exitDoor',function(data,cb)
    local index=(tonumber(data.index) or 0)+1
    local door=createProperty.door_data and createProperty.door_data[index]
    local first=createProperty.door_data and createProperty.door_data[1]
    if not door or not first or not createProperty.interiorReady then cb({success=false});return end
    local point=RealtorPickDoorEndpoint(data.shell,first,door.exit,true)
    if point then door.exit=point end
    cb({success=point~=nil})
end)
