local function registrationStatus(door)
    if not door then return false, HousingT('A tranca não foi encontrada no servidor.') end
    -- Animated/custom doors deliberately do not use the native door system.
    if door.doorType == 'rotate' or door.doorType == 'slide' then return true end
    for _, leaf in ipairs(door.doors or {door}) do
        if not leaf.hash or not IsDoorRegisteredWithSystem(leaf.hash) then
            return false, HousingT('O registro físico da tranca não chegou a este cliente.')
        end
        if not DoorSystemGetIsPhysicsLoaded(leaf.hash) then
            return false, HousingT('A física da tranca ainda não carregou neste cliente.')
        end
    end
    return true
end

local function verifyDoorRegistration(propertyId, id)
    -- Let the provider consume the creation event before checking the native registration.
    Wait(250)
    local snapshot = pr_lib.callback.await('ox_doorlock:getDoors',15000)
    local door = type(snapshot)=='table' and (snapshot[id] or snapshot[tostring(id)])
    local valid, reason = registrationStatus(door)
    if valid then return true end
    if not door then return false, reason end
    local refreshed = pr_lib.callback.await('forge-realtor:doors',15000,propertyId,'refresh',nil,{id=id})
    if not refreshed or not refreshed.success then return false, (refreshed and refreshed.message) or HousingT('Sem resposta ao reaplicar a tranca.') end
    -- The housing handoff uses the authoritative provider hash on every client, once.
    local deadline = GetGameTimer()+5000
    repeat
        Wait(100)
        valid, reason = registrationStatus(door)
        if valid then return true end
    until GetGameTimer()>=deadline
    return false, reason
end

local function notify(result)
    pr_lib.Notify({title=HousingT('Imobiliária'),description=result.message or (result.success and HousingT('Tranca atualizada.') or HousingT('Operação recusada.')),type=result.success and 'success' or 'error'})
end
local doorPicking=false
RegisterNUICallback('propertyDoors',function(data,cb)
    cb(pr_lib.callback.await('forge-realtor:doors',15000,data.property_id,data.action or 'list',data.index,data.input) or {success=false,message=HousingT('Sem resposta.')})
end)
RegisterNUICallback('createPropertyDoor',function(data,cb)
    if doorPicking then cb({success=false,message=HousingT('Seleção em andamento.')});return end
    doorPicking=true
    local generation=RealtorUIGeneration();SetHide(true)
    local ok,result=xpcall(function()
        local door=RealtorZoneCreator.mloDoor()
        if not door then return {cancelled=true} end
        local added = pr_lib.callback.await('forge-realtor:doors',15000,data.property_id,'add',nil,door)
        if added and added.success and added.doorId then
            local checked, ready, reason = pcall(verifyDoorRegistration,data.property_id,added.doorId)
            if not checked then reason=ready;ready=false end
            if not ready then
                -- The saved door remains editable; don't report a failed creation and create duplicates.
                pr_lib.Notify({description=HousingT('Tranca salva, mas não confirmada no jogo: ')..tostring(reason)..' Use /realtor_doorsdiag '..tostring(data.property_id),type='error'})
                added.registrationPending=true
            end
        end
        return added
    end,debug.traceback)
    doorPicking=false;RealtorRestoreTablet(generation)
    cb(ok and result or {success=false,message=HousingT('Não foi possível criar a tranca.')})
end)
RegisterNUICallback('removePropertyOwner',function(data,cb)
    cb('ok'); local generation=RealtorUIGeneration(); SetHide(true)
    local confirmed=pr_lib.alertDialog({header=HousingT('Remover proprietário'),content=HousingT('Remover o proprietário e revogar todas as chaves do imóvel #')..tostring(data.property_id)..HousingT('? O imóvel continuará cadastrado, disponível para venda.'),cancel=true,labels={confirm=HousingT('Remover proprietário'),cancel=HousingT('Cancelar')}})
    if confirmed=='confirm' then
        local ok,message=pr_lib.callback.await('forge-realtor:removeOwner',10000,data.property_id)
        notify({success=ok,message=message})
    end
    RealtorRestoreTablet(generation)
end)

RegisterNUICallback('propertyManagementList',function(_,cb)
    cb(pr_lib.callback.await('forge-realtor:managementList',15000) or {success=false})
end)

RegisterNUICallback('deleteProperty',function(data,cb)
    cb(pr_lib.callback.await('forge-realtor:deleteProperty',15000,data.property_id) or {success=false})
end)

RegisterNUICallback('catalogTime',function(_,cb) cb(pr_lib.callback.await('forge-realtor:catalogTime',10000) or {}) end)

RegisterNUICallback('propertyResidents',function(data,cb)
    cb(pr_lib.callback.await('forge-realtor:residents',15000,data.action,data.property_id,data.citizenid,data.stay_id) or {success=false})
end)

RegisterNUICallback('saveProperty',function(data,cb)
    cb(pr_lib.callback.await('forge-realtor:saveProperty',20000,data.property_id,data.input) or {success=false,message=HousingT('Sem resposta do servidor.')})
end)
RegisterNUICallback('removeOwnerConfirmed',function(data,cb)
    local success,message=pr_lib.callback.await('forge-realtor:removeOwner',15000,data.property_id)
    cb({success=success==true,message=message})
end)

-- Read-only diagnostic: no state changes and no recurring output.
local function diagnoseDoors(id)
    local propertyId = tonumber(id)
    if not propertyId then
        pr_lib.Notify({description=HousingT('Use /realtor_doorsdiag ID_DO_IMOVEL'),type='inform'})
        return
    end
    local allowed = pr_lib.callback.await('forge-realtor:doors',15000,propertyId,'list')
    if not allowed or not allowed.success then
        pr_lib.Notify({description=(allowed and allowed.message) or HousingT('Sem resposta.'),type='error'})
        return
    end
    local versionOk,version=pcall(function()return exports['forge-housing']:DoorRegistrationVersion() end)
    print(('[forge-realtor:door] serverVersion=%s clientVersion=%s'):format(tostring(allowed.registrationVersion or 'old'),versionOk and tostring(version) or 'old'))
    local provider = pr_lib.callback.await('ox_doorlock:getDoors',15000)
    if type(provider) ~= 'table' then return end
    for _, entry in ipairs(allowed.doors or {}) do
        local door = provider[entry.id] or provider[tostring(entry.id)]
        if door then
            for index, leaf in ipairs(door.doors or {door}) do
                local c = leaf.coords
                local registered = leaf.hash and IsDoorRegisteredWithSystem(leaf.hash)
                local physical = registered and DoorSystemGetIsPhysicsLoaded(leaf.hash)
                local entity = GetClosestObjectOfType(c.x,c.y,c.z,1.0,leaf.model,false,false,false)
                local existing, existingHash = DoorSystemFindExistingDoor(c.x,c.y,c.z,leaf.model)
                print(('[forge-realtor:door] property=%s id=%s leaf=%s type=%s model=%s coords=%.4f,%.4f,%.4f serverState=%s hash=%s registered=%s physics=%s nativeState=%s ratio=%s entity=%s frozen=%s conflictingHash=%s'):format(
                    propertyId,entry.id,index,door.doorType or 'native',leaf.model,c.x,c.y,c.z,door.state,leaf.hash,
                    tostring(registered),tostring(physical),registered and DoorSystemGetDoorState(leaf.hash) or 'n/a',
                    physical and DoorSystemGetOpenRatio(leaf.hash) or 'n/a',entity,
                    entity~=0 and tostring(IsEntityPositionFrozen(entity)) or 'n/a',
                    existing and existingHash~=leaf.hash and tostring(existingHash) or 'none'))
            end
        else
            print(('[forge-realtor:door] property=%s id=%s missing=true'):format(propertyId,tostring(entry.id)))
        end
    end
    pr_lib.Notify({description=HousingT('Diagnóstico das trancas exibido no F8.'),type='inform'})
end

local function refreshDoors(id)
    local propertyId=tonumber(id)
    if not propertyId then pr_lib.Notify({description=HousingT('Use /realtor_doorsrefresh ID_DO_IMOVEL'),type='inform'});return end
    local result=pr_lib.callback.await('forge-realtor:doors',15000,propertyId,'list')
    if not result or not result.success then
        pr_lib.Notify({description=(result and result.message) or HousingT('Sem resposta.'),type='error'});return
    end
    local failed=0
    for _,door in ipairs(result.doors or {}) do
        if not door.id then failed=failed+1
        else
            local checked,ok,reason=pcall(verifyDoorRegistration,propertyId,door.id)
            if not checked then reason=ok;ok=false end
            if not ok then failed=failed+1;print(('[forge-realtor:door] id=%s recoveryFailed=%s'):format(door.id,tostring(reason))) end
        end
    end
    pr_lib.Notify({description=failed==0 and HousingT('Registros físicos das trancas conferidos. Teste trancar e destrancar.') or (HousingT('%s tranca(s) sem confirmação física. Veja o F8.')):format(failed),type=failed==0 and 'success' or 'error'})
end

RegisterNetEvent('forge-realtor:client:doorsAdmin', function(action, id)
    if source ~= 65535 then return end
    if action == 'diagnose' then diagnoseDoors(id)
    elseif action == 'refresh' then refreshDoors(id) end
end)

RegisterNUICallback('propertyZoneDebug',function(data,cb)
    if not pr_lib.callback.await('forge-realtor:isBoss',10000) then cb({success=false,message=HousingT('Apenas o boss pode visualizar a zona.')});return end
    local ok,result=pcall(function()
        return exports['forge-housing']:SetPropertyZoneDebug(data.property_id,data.enabled)
    end)
    cb(ok and result or {success=false,message=HousingT('Não foi possível visualizar a zona.')})
end)
