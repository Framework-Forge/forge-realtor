local DEFAULT_HEIGHT = 5.0

local function polyCreator()
    local resultPromise = promise.new()

    SetHide(true)
    local started = pr_lib.devtools.drawPolyzone3D({
        minPoints = 3,
        wallHeight = DEFAULT_HEIGHT,
        heightStep = 0.25,
        minimumHeight = 0.5,
        selectionRadius = 0.65,
        freezePlayer = true,
    }, function(points, bounds)
        if not points or not bounds then
            resultPromise:resolve(nil)
            return
        end

        resultPromise:resolve({
            points = points,
            thickness = bounds.thickness,
            minZ = bounds.minZ,
            maxZ = bounds.maxZ,
        })
    end)

    if not started then
        SetHide(false)
        pr_lib.Notify({
            title = 'PolyZone',
            description = HousingT('Já existe uma ferramenta de criação ativa.'),
            type = 'error',
        })
        return nil
    end

    local result = Citizen.Await(resultPromise)
    SetHide(false)
    return result
end
-- Selection only: the permanent registration remains owned by the doorlock provider.
local previewSequence = 0
local activeDoorPreview
local function releaseDoorPreview()
    if not activeDoorPreview then return end
    local hash = activeDoorPreview
    activeDoorPreview = nil
    DoorSystemSetDoorState(hash, 0, false, true)
    RemoveDoorFromSystem(hash)
end
AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then releaseDoorPreview() end
end)

local function captureMloDoor(entity)
    if not DoesEntityExist(entity) or GetEntityType(entity) ~= 3 then
        return nil, HousingT('A porta selecionada não está mais disponível.')
    end
    local model = GetEntityModel(entity)
    local position = GetEntityCoords(entity)
    previewSequence = previewSequence + 1
    local hash = joaat(('forge_realtor_preview_%s_%s'):format(entity, previewSequence))
    local ok, result = xpcall(function()
        activeDoorPreview = hash
        AddDoorToSystem(hash, model, position.x, position.y, position.z, false, false, false)
        local deadline = GetGameTimer() + 3000
        -- Lock changes before physics loads can be ignored by GTA.
        while not DoorSystemGetIsPhysicsLoaded(hash) do
            if not DoesEntityExist(entity) or not RealtorUIIsOpen() then return nil end
            if GetGameTimer() >= deadline then
                error(HousingT('A física desta porta não respondeu. Confirme o modelo e se já existe outra tranca neste local.'), 0)
            end
            Wait(0)
        end
        DoorSystemSetDoorState(hash, 1, false, true)
        DoorSystemSetOpenRatio(hash, 0.0, false, true)
        local stable = 0
        while stable < 3 do
            if not DoesEntityExist(entity) or not RealtorUIIsOpen() then return nil end
            if GetGameTimer() >= deadline then error(HousingT('Não foi possível confirmar a posição fechada da porta.'), 0) end
            DoorSystemSetDoorState(hash, 6, false, true)
            Wait(0)
            if math.abs(DoorSystemGetOpenRatio(hash)) < 0.001 then stable = stable + 1 else stable = 0 end
        end
        position = GetEntityCoords(entity)
        local rotation = GetEntityRotation(entity, 2)
        return {
            maxDistance = 2.5, model = model,
            coords = position, rotation = {x=rotation.x,y=rotation.y,z=rotation.z},
            heading = GetEntityHeading(entity),
            name = GetStreetNameFromHashKey(GetStreetNameAtCoord(position.x, position.y, position.z)),
        }
    end, function(err) return tostring(err) end)
    releaseDoorPreview()
    -- Finish removing the preview before a permanent registration can be created.
    Wait(0)
    if not ok then return nil, result end
    return result
end

local function mloDoor()
	local lastEntity = 0
    local doubleDoors = false
    local data

    pr_lib.showTextUI(HousingT('[E] - to add door | [h] cancel'))

    while true do
        local hit, entity, coords = pr_lib.raycast.cam(1|16)
        local changedEntity = lastEntity ~= entity

        if lastEntity ~= 0 and changedEntity then
            SetEntityDrawOutline(lastEntity, false)
        end

        lastEntity = entity

        if hit then
            DrawMarker(28, coords.x, coords.y, coords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.2, 0.2, 0.2, 255, 42, 24, 100, false, false, 0, true, false, false, false)

            if changedEntity then
				SetEntityDrawOutline(entity, true)
			end

            if IsDisabledControlJustPressed(0, 38) and entity > 0 and GetEntityType(entity) == 3 then
                if GetResourceState('ox_doorlock') == 'started' then
                    if not pr_lib.checkDependency('ox_doorlock', '1.16.0') then
                        pr_lib.Notify({ description = HousingT('Need ox_doorlock v1.16.0>'), type = 'error' })
                        return
                    end

                    if exports.ox_doorlock:getDoorIdFromEntity(entity) then
                        pr_lib.Notify({ description = HousingT('Esta porta já possui uma tranca. Use Editar trancas.'), type = 'error' })
                        SetEntityDrawOutline(entity,false)
                        pr_lib.hideTextUI()
                        SetHide(false)
                        return nil
                    end
                end

                if lastEntity then
                    SetEntityDrawOutline(lastEntity, false)
                end

                local alert = not doubleDoors and pr_lib.alertDialog({
                    header = HousingT('Double Doors?'),
                    content = HousingT('Confirm if MLO has 2 doors'),
                    centered = true,
                    cancel = true
                })

                local door, captureError = captureMloDoor(entity)
                if not door then
                    if captureError then pr_lib.Notify({description=captureError,type='error'}) end
                    data = nil
                    break
                end

                if doubleDoors and #(door.coords - data.coords) <= 0 then
                    pr_lib.Notify({ description = HousingT('Select another door, you already selected this as first door!'), type = 'error' })
                else
                    data = doubleDoors and {
                        data,
                        door
                    } or door

                    if not alert or alert == 'cancel' then
                        SetHide(false)
                        break
                    else
                        doubleDoors = true
                    end
                end
			end


			if IsDisabledControlJustPressed(0, 104) then -- H
                if lastEntity then
                    SetEntityDrawOutline(lastEntity, false)
                end
                data = nil
                SetHide(false)
				break
            end
        end

        if IsDisabledControlJustPressed(0,104) or IsControlJustPressed(0,104) or not RealtorUIIsOpen() then
            if lastEntity~=0 then SetEntityDrawOutline(lastEntity,false) end
            data = nil
            break
        end
        Wait(0)
    end
    pr_lib.hideTextUI()
    return data
end
RealtorZoneCreator = {
    mloDoor = mloDoor,
    polyCreator = polyCreator,
}