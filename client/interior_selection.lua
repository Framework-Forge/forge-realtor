local busy=false
local entity,camera,original,heading
local leased=false
local cameraApi
local function request(action,name,pos)
    return pr_lib.callback.await('forge-realtor:interiorSelection',15000,action,name,pos)
end
function RealtorInteriorRelease()
    leased=false
    pcall(request,'release')
end
local function cleanup()
    if camera and cameraApi then cameraApi.stopFreecam(camera);camera=nil end
    local ped=PlayerPedId()
    if original then
        SetEntityCoordsNoOffset(ped,original.x,original.y,original.z,false,false,true)
        SetEntityHeading(ped,heading);FreezeEntityPosition(ped,false);original=nil
    end
    if entity and DoesEntityExist(entity) then DeleteEntity(entity) end
    entity=nil
    pr_lib.hideTextUI();DoScreenFadeIn(200)
end
local function catalogue()
    local list=request('list') or {}
    for _,item in ipairs(list) do
        local d=exports['forge-housing']:GetShellData(item.name)
        if d and d.ipl and (GetResourceState('bob74_ipl')~='started' or GetGameBuildNumber()<(d.ipl.minBuild or 0)) then item.status='unavailable' end
    end
    return list
end
RegisterNUICallback('create:interiors',function(_,cb) cb(catalogue()) end)
CreateThread(function()
    while true do
        Wait(30000)
        if leased then
            local ok,r=pcall(request,'renew')
            if not ok or not r or not r.success then leased=false end
        end
    end
end)
function RealtorSelectInterior(kind,selected)
    if busy then return {success=false} end
    busy=true
    local generation=RealtorUIGeneration()
    SetHide(true)
    local ok,result=xpcall(function()
        local list=catalogue()
        local models={}
        for _,item in ipairs(list) do if item.type==kind and item.status=='available' then models[#models+1]=item.name end end
        if #models==0 then return {success=false,message=HousingT('Nenhum interior disponível.')} end
        local index=1
        for i,name in ipairs(models) do if name==selected then index=i end end
        local ped=PlayerPedId();original=GetEntityCoords(ped);heading=GetEntityHeading(ped)
        local origin,definition,name
        local function show()
            FreezeEntityPosition(ped,true);DoScreenFadeOut(150);Wait(180)
            SetEntityCoordsNoOffset(ped,original.x,original.y,original.z,false,false,true)
            if entity then DeleteEntity(entity);entity=nil end
            name=models[index];definition=exports['forge-housing']:GetShellData(name)
            local destination
            if kind=='ipl' then
                local reserved=request('reserve',name)
                if not reserved or not reserved.success then return false end
                leased=true
                local loaded,message=exports['forge-housing']:LoadHousingIPL(name)
                if not loaded then pr_lib.Notify({description=message,type='error'});return false end
                destination=loaded.coords
                local seed=vec3(destination.x,destination.y,destination.z)
                RequestCollisionAtCoord(seed.x,seed.y,seed.z);Wait(300)
                local floor,z=GetGroundZFor_3dCoord(seed.x,seed.y,seed.z+1.0,false)
                if floor and math.abs(z-seed.z)<3 then destination={x=seed.x,y=seed.y,z=z+0.1} end
            else
                local hash=type(definition.hash)=='number' and definition.hash or joaat(definition.hash)
                pr_lib.requestModel(hash)
                local lo,hi=GetModelDimensions(hash)
                local radius=math.max(5,math.sqrt(math.max(math.abs(lo.x),math.abs(hi.x))^2+math.max(math.abs(lo.y),math.abs(hi.y))^2+math.max(math.abs(lo.z),math.abs(hi.z))^2)+1)
                local reserved
                for n=1,20 do
                    origin={x=original.x,y=original.y,z=original.z-n*150,h=0,radius=radius}
                    reserved=request('reserve',name,origin)
                    if reserved and reserved.success then origin=reserved.origin;break end
                end
                if not reserved or not reserved.success then return false end
                leased=true
                entity=CreateObjectNoOffset(hash,origin.x,origin.y,origin.z,false,false,false)
                SetModelAsNoLongerNeeded(hash)
                if not entity or entity==0 then return false end
                SetEntityAsMissionEntity(entity,true,true);FreezeEntityPosition(entity,true)
                local d=definition.doorOffset
                local c=GetOffsetFromEntityInWorldCoords(entity,d.x,d.y,d.z)
                destination={x=c.x,y=c.y,z=c.z,h=d.h}
            end
            RequestCollisionAtCoord(destination.x,destination.y,destination.z)
            SetEntityCoordsNoOffset(ped,destination.x,destination.y,destination.z,false,false,true)
            SetEntityHeading(ped,destination.h or 0);Wait(400);FreezeEntityPosition(ped,false);DoScreenFadeIn(200)
            pr_lib.showTextUI(name..' · '..HousingT('PGUP/PGDN modelo | WASD andar | Mouse olhar | ENTER confirmar | BACKSPACE cancelar'))
            return true
        end
        if not show() then return {success=false} end
        while RealtorUIIsOpen() and generation==RealtorUIGeneration() and leased do
            Wait(0)
            DisableControlAction(0,24,true);DisableControlAction(0,25,true)
            if IsEntityDead(ped) or IsControlJustPressed(0,177) then return {success=false,cancelled=true} end
            local delta=IsControlJustPressed(0,10) and 1 or IsControlJustPressed(0,11) and -1 or 0
            if delta~=0 then index=(index-1+delta)%#models+1;if not show() then return {success=false} end end
            if IsControlJustPressed(0,191) then break end
        end
        if not leased or not RealtorUIIsOpen() then return {success=false} end
        if kind=='shell' then
            FreezeEntityPosition(ped,true)
            SetEntityCoordsNoOffset(ped,original.x,original.y,original.z,false,false,true)
            SetEntityCollision(entity,false,false);SetEntityAlpha(entity,180,false)
            cameraApi=pr_lib.editorCamera or (pr_lib.fivem and pr_lib.fivem.editorCamera)
            if not cameraApi then error('PRBridge editorCamera unavailable') end
            -- Move the shell back near the creator before starting free positioning.
            local _,_,_,p=GetEntityMatrix(ped)
            origin.x,origin.y,origin.z=p.x,p.y,p.z-30
            SetEntityCoordsNoOffset(entity,origin.x,origin.y,origin.z,false,false,true)
            local viewDistance=math.max(12,(origin.radius or 15)*2.2)
            local pitch=math.rad(-20)
            camera=cameraApi.startFreecam({coords=vec3(origin.x,origin.y-math.cos(pitch)*viewDistance,origin.z-math.sin(pitch)*viewDistance),heading=0,cameraHeight=0,cameraPitch=-20,moveSpeed=0.15})
            pr_lib.showTextUI(HousingT('WASD mover | Q/E altura | Z/X girar shell | Mouse olhar | ENTER confirmar | BACKSPACE cancelar'))
            while RealtorUIIsOpen() and generation==RealtorUIGeneration() and leased do
                Wait(0)
                cameraApi.updateFreecam(camera,GetFrameTime()*8)
                local after=GetCamCoord(camera.camera)
                local rotation=GetCamRot(camera.camera,2)
                local pitch,yaw=math.rad(rotation.x),math.rad(rotation.z)
                -- Keep the shell in front of the camera when looking or moving.
                origin.x=after.x-math.sin(yaw)*math.cos(pitch)*viewDistance
                origin.y=after.y+math.cos(yaw)*math.cos(pitch)*viewDistance
                origin.z=after.z+math.sin(pitch)*viewDistance
                if IsDisabledControlPressed(0,20) then origin.h=(origin.h+GetFrameTime()*45)%360 end
                if IsDisabledControlPressed(0,73) then origin.h=(origin.h-GetFrameTime()*45)%360 end
                SetEntityCoordsNoOffset(entity,origin.x,origin.y,origin.z,false,false,true);SetEntityHeading(entity,origin.h)
                if IsEntityDead(ped) or IsDisabledControlJustPressed(0,177) then return {success=false,cancelled=true} end
                if IsDisabledControlJustPressed(0,191) then
                    local reserved=request('reserve',name,origin)
                    if reserved and reserved.success then return {success=true,shell=name,origin=reserved.origin} end
                    pr_lib.Notify({description=HousingT('Este espaço já está ocupado ou reservado. Escolha outro local.'),type='error'})
                end
            end
            return {success=false}
        end
        return {success=true,shell=name}
    end,debug.traceback)
    cleanup();busy=false;RealtorRestoreTablet(generation)
    if not ok then print('[forge-realtor:interior-preview] '..tostring(result)) end
    if not ok or not result or not result.success then RealtorInteriorRelease() end
    return ok and result or {success=false}
end
AddEventHandler('onResourceStop',function(resource)
    if resource==GetCurrentResourceName() then cleanup() end
end)
