local capturing=false
local camera, frozenPed, wasFrozen
local photoObjects={}
local focusActive=false
local function cleanup()
    if camera then RenderScriptCams(false,false,0,true,true);DestroyCam(camera,false);camera=nil end
    for i=#photoObjects,1,-1 do
        if DoesEntityExist(photoObjects[i]) then DeleteEntity(photoObjects[i]) end
        photoObjects[i]=nil
    end
    if frozenPed and DoesEntityExist(frozenPed) then FreezeEntityPosition(frozenPed,wasFrozen==true) end
    frozenPed=nil
    if focusActive then ClearFocus();focusActive=false end
    pr_lib.hideTextUI()
end
AddEventHandler('onResourceStop',function(resource) if resource==GetCurrentResourceName() and capturing then cleanup() end end)

local function createPhotoObject(model,position)
    local hash=type(model)=='string' and joaat(model) or model
    if type(hash)~='number' then return nil end
    local ok,loaded=pcall(pr_lib.requestModel,hash,1500)
    if not ok or loaded==false then SetModelAsNoLongerNeeded(hash);return nil end
    local object=CreateObjectNoOffset(hash,position.x,position.y,position.z,false,false,false)
    SetModelAsNoLongerNeeded(hash)
    if not object or object==0 then return nil end
    photoObjects[#photoObjects+1]=object
    SetEntityAsMissionEntity(object,true,true)
    FreezeEntityPosition(object,true)
    return object
end

local function focusPhoto(position)
    focusActive=true
    SetFocusPosAndVel(position.x,position.y,position.z,0.0,0.0,0.0)
end

local function interiorCamera(request, isCurrent)
    local scene=pr_lib.callback.await('forge-realtor:interiorSelection',15000,'photo',request.shell,request.property_id)
    if not isCurrent() then return nil end
    local housing=exports['forge-housing']
    local definition=scene and housing:GetShellData(scene.shell)
    if not definition then return nil,HousingT('Interior indisponível ou sem permissão.') end
    local property=request.property_id and housing:GetProperty(request.property_id)
    if property and property.inProperty then return GetGameplayCamCoord(),GetGameplayCamRot(2) end

    local position,heading,shell
    if definition.ipl then
        local seed=scene.exit or definition.ipl.coords
        if seed then focusPhoto(seed) end
        local loaded,message=housing:LoadHousingIPL(scene.shell)
        if not loaded then return nil,message end
        position=scene.exit or loaded.coords
        if scene.decor then
            housing:ApplyHousingPhotoDecor(request.property_id,scene.shell,loaded.id,scene.decor)
        end
        heading=position.h or loaded.heading or 0
    else
        local current=GetEntityCoords(frozenPed)
        local origin=scene.origin or {x=current.x,y=current.y,z=current.z-150,h=0}
        focusPhoto(origin)
        shell=createPhotoObject(definition.hash,origin)
        if not shell then return nil,HousingT('Não foi possível carregar o modelo do interior.') end
        SetEntityHeading(shell,origin.h or 0)
        local door=scene.exit or definition.doorOffset
        position=GetOffsetFromEntityInWorldCoords(shell,door.x,door.y,door.z)
        heading=(door.h or 0)+(origin.h or 0)
    end

    for _,item in ipairs(scene.furniture or {}) do
        if not isCurrent() then return nil end
        local coords,rotation=item.position,item.rotation
        if type(coords)=='table' and type(rotation)=='table' then
            if shell and item.relative then
                coords=GetOffsetFromEntityInWorldCoords(shell,coords.x,coords.y,coords.z)
            end
            local object=createPhotoObject(item.object,coords)
            if object then SetEntityRotation(object,rotation.x,rotation.y,rotation.z,2,true) end
        end
    end

    RequestCollisionAtCoord(position.x,position.y,position.z)
    local angle=math.rad(heading)
    return vec3(position.x-math.sin(angle)*0.4,position.y+math.cos(angle)*0.4,position.z+0.8),vec3(0,0,heading)
end

RegisterNUICallback('capturePropertyPhoto',function(data,cb)
    if capturing then cb({error=HousingT('Captura em andamento.')});return end
    if not RealtorUIIsOpen() then cb({cancelled=true});return end
    capturing=true
    local generation=RealtorUIGeneration()
    local function isCurrent()
        return RealtorUIIsOpen() and generation==RealtorUIGeneration() and frozenPed
            and PlayerPedId()==frozenPed and not IsEntityDead(frozenPed)
    end
    local ok,result=xpcall(function()
        SetHide(true)
        frozenPed=PlayerPedId();wasFrozen=IsEntityPositionFrozen(frozenPed)
        FreezeEntityPosition(frozenPed,true)
        local inside=data and type(data.interior)=='table' and data.interior
        local origin,rotation
        if inside then
            origin,rotation=interiorCamera(inside,isCurrent)
            if not isCurrent() then return {cancelled=true} end
            if not origin then return {error=rotation or HousingT('Não foi possível carregar o interior.')} end
            focusPhoto(origin)
        else
            origin,rotation=GetGameplayCamCoord(),GetGameplayCamRot(2)
        end
        camera=CreateCam('DEFAULT_SCRIPTED_CAMERA',true)
        SetCamCoord(camera,origin.x,origin.y,origin.z);SetCamRot(camera,rotation.x,0.0,rotation.z,2)
        SetCamFov(camera,60.0);RenderScriptCams(true,false,0,true,true)
        pr_lib.showTextUI(HousingT('WASD mover | Q/E altura | Mouse mirar | SHIFT rápido | ENTER fotografar | BACKSPACE cancelar'))
        local deadline=GetGameTimer()+120000
        local readyAt=GetGameTimer()+(inside and 500 or 0)
        local confirmed=false
        while isCurrent() and GetGameTimer()<deadline do
            Wait(0);DisableAllControlActions(0)
            if not isCurrent() then break end
            local speed=GetFrameTime()*(IsDisabledControlPressed(0,21) and 12.0 or 3.0)
            rotation=vec3(math.max(-85.0,math.min(85.0,rotation.x-GetDisabledControlNormal(0,2)*8.0)),0.0,rotation.z-GetDisabledControlNormal(0,1)*8.0)
            local yaw,pitch=math.rad(rotation.z),math.rad(rotation.x)
            local forward=vec3(-math.sin(yaw)*math.cos(pitch),math.cos(yaw)*math.cos(pitch),math.sin(pitch))
            local right=vec3(math.cos(yaw),math.sin(yaw),0.0)
            local current=GetCamCoord(camera)
            local coords=current
            if IsDisabledControlPressed(0,32) then coords=coords+forward*speed end
            if IsDisabledControlPressed(0,33) then coords=coords-forward*speed end
            if IsDisabledControlPressed(0,34) then coords=coords-right*speed end
            if IsDisabledControlPressed(0,35) then coords=coords+right*speed end
            if IsDisabledControlPressed(0,38) then coords=coords+vec3(0,0,speed) end
            if IsDisabledControlPressed(0,44) then coords=coords-vec3(0,0,speed) end
            if coords~=current and #(coords-origin)<100.0 then
                SetCamCoord(camera,coords.x,coords.y,coords.z)
                if inside then focusPhoto(coords) end
            end
            SetCamRot(camera,rotation.x,0.0,rotation.z,2)
            if GetGameTimer()>=readyAt and IsDisabledControlJustReleased(0,191) then confirmed=true;break end
            if IsDisabledControlJustReleased(0,177) then break end
        end
        pr_lib.hideTextUI()
        if not confirmed then return {cancelled=true} end
        Wait(250)
        if not isCurrent() then return {cancelled=true} end
        return pr_lib.callback.await('forge-realtor:capturePhoto',45000) or {error=HousingT('Sem resposta do servidor.')}
    end,debug.traceback)
    cleanup();capturing=false;RealtorRestoreTablet(generation)
    if not ok then print('[forge-realtor:photo] '..tostring(result)) end
    cb(ok and result or {error=HousingT('Falha ao capturar a foto.')})
end)
RegisterNUICallback('readPropertyPhoto',function(data,cb)
    local ok,result=pcall(function() return pr_lib.callback.await('forge-realtor:readPhoto',20000,data.id) end)
    cb(ok and result or false)
end)
