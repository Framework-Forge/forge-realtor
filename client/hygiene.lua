RegisterNUICallback('hygienePoints',function(data,cb)
    cb(pr_lib.callback.await('forge-realtor:hygienePoints',15000,data.property_id,data.action or 'list',data.input) or {success=false})
end)
local placing=false
local previewPed,editor,water,particleAnchor
local effectEditing=false
local function cleanupPreview()
    effectEditing=false
    if particleAnchor and DoesEntityExist(particleAnchor) then DeleteEntity(particleAnchor) end
    particleAnchor=nil
    if water then exports['forge-housing']:StopHygieneWater(water);water=nil end
    if editor then editor.stop();editor=nil end
    if previewPed and DoesEntityExist(previewPed) then DeleteEntity(previewPed) end
    previewPed=nil
end
local sprinklers={'ent_amb_sprinkler_golf','ent_amb_sprinkler_crop','ent_amb_sprinkler_city','ent_amb_sprinkler_city_sml'}
local function editUrine(data,ped)
    local effect=data.urineEffect or {type=sprinklers[4],coords={x=0,y=0.15,z=0},rotation={x=0,y=0,z=0},scale=0.05}
    local index=4
    for i,name in ipairs(sprinklers) do if name==effect.type then index=i end end
    local offset=effect.coords
    local start=GetPedBoneCoords(ped,11816,offset.x,offset.y,offset.z)
    local hash=joaat('prop_cs_rub_box_01');pr_lib.requestModel(hash)
    particleAnchor=CreateObjectNoOffset(hash,start.x,start.y,start.z,false,false,false)
    SetModelAsNoLongerNeeded(hash)
    if not particleAnchor or particleAnchor==0 then error('Preview anchor unavailable') end
    SetEntityCollision(particleAnchor,false,false);SetEntityAlpha(particleAnchor,0,false);FreezeEntityPosition(particleAnchor,true)
    local rot=effect.rotation or {x=0,y=0,z=0}
    SetEntityRotation(particleAnchor,rot.x,rot.y,rot.z,2,true)
    local scale=math.max(.01,math.min(.5,tonumber(effect.scale) or .05))
    local function localOffset(world)
        local origin=GetPedBoneCoords(ped,11816,0.0,0.0,0.0)
        local dx,dy,dz=world.x-origin.x,world.y-origin.y,world.z-origin.z
        local result={}
        for _,axis in ipairs({'x','y','z'}) do
            local v=GetPedBoneCoords(ped,11816,axis=='x' and 1.0 or 0.0,axis=='y' and 1.0 or 0.0,axis=='z' and 1.0 or 0.0)
            result[axis]=math.max(-1,math.min(1,dx*(v.x-origin.x)+dy*(v.y-origin.y)+dz*(v.z-origin.z)))
        end
        return result
    end
    local function restart()
        if water then exports['forge-housing']:StopHygieneWater(water);water=nil end
        local c=localOffset(GetEntityCoords(particleAnchor));local rotation=GetEntityRotation(particleAnchor,2)
        local message
        water,message=exports['forge-housing']:StartHygieneWater({attachment='ped',type=sprinklers[index],coords=c,rotation=rotation,scale=scale},ped)
        if not water then error(message or 'Particle unavailable') end
    end
    restart()
    effectEditing=true
    CreateThread(function()
        while effectEditing do
            Wait(0)
            if not effectEditing then break end
            local changed=false
            for _,key in ipairs({172,173,174,175}) do DisableControlAction(0,key,true) end
            if IsDisabledControlJustPressed(0,174) then index=(index-2)%#sprinklers+1;changed=true end
            if IsDisabledControlJustPressed(0,175) then index=index%#sprinklers+1;changed=true end
            if IsDisabledControlJustPressed(0,172) then scale=math.min(.5,scale+.01) end
            if IsDisabledControlJustPressed(0,173) then scale=math.max(.01,scale-.01) end
            if changed then
                if water then exports['forge-housing']:StopHygieneWater(water);water=nil end
                local c=localOffset(GetEntityCoords(particleAnchor))
                water=exports['forge-housing']:StartHygieneWater({attachment='ped',type=sprinklers[index],coords=c,rotation=GetEntityRotation(particleAnchor,2),scale=scale},ped)
            end
            if water then
                exports['forge-housing']:MoveHygieneWater(water,localOffset(GetEntityCoords(particleAnchor)),GetEntityRotation(particleAnchor,2))
                exports['forge-housing']:ScaleHygieneWater(water,scale)
            end
        end
    end)
    local confirmed=editor.await(particleAnchor,{title=HousingT('Partícula: ←/→ tipo · ↑/↓ escala · ENTER confirmar'),handlePrecisionToggle=false,managedPrecision=false,restoreOnCancel=true,autoStop=false,onUpdate=function()return true end})
    effectEditing=false
    if not confirmed then return nil end
    local rotation=GetEntityRotation(particleAnchor,2)
    return {attachment='ped',type=sprinklers[index],coords=localOffset(GetEntityCoords(particleAnchor)),rotation={x=rotation.x,y=rotation.y,z=rotation.z},scale=scale}
end
RegisterNUICallback('captureHygienePoint',function(data,cb)
    if placing then cb({success=false});return end
    local initial=exports['forge-housing']:CaptureHygienePoint(data.property_id)
    if not initial.success then cb(initial);return end
    placing=true
    local generation=RealtorUIGeneration()
    SetHide(true)
    local ok,result=xpcall(function()
        if data.stage=='particle' then
            editor=pr_lib.gizmo or (pr_lib.fivem and pr_lib.fivem.gizmo)
            if not editor or not editor.await then error('PRBridge gizmo unavailable') end
            local pose=exports['forge-housing']:ResolveHygienePose(data.property_id,data.pose or initial)
            if not pose then return {success=false} end
            local hash=joaat('prop_cs_rub_box_01')
            pr_lib.requestModel(hash)
            previewPed=CreateObjectNoOffset(hash,pose.coords.x,pose.coords.y,pose.coords.z,false,false,false)
            SetModelAsNoLongerNeeded(hash)
            if not previewPed or previewPed==0 then error('Preview anchor unavailable') end
            SetEntityAsMissionEntity(previewPed,true,true);SetEntityCollision(previewPed,false,false)
            FreezeEntityPosition(previewPed,true);SetEntityAlpha(previewPed,0,false)
            local r=data.pose and data.pose.rotation or {x=180,y=0,z=0}
            local baseHeading=pose.heading-(data.pose and data.pose.heading or 0)
            SetEntityRotation(previewPed,r.x,r.y,r.z+baseHeading,2,true)
            local scale=tonumber(data.scale) or 0.15
            local waterMessage
            water,waterMessage=exports['forge-housing']:StartHygieneWater({coords=pose.coords,rotation={x=r.x,y=r.y,z=r.z+baseHeading},scale=scale,type=data.effectType or 'tap',steam=data.steam==true})
            if not water or water==0 then return {success=false,message=waterMessage or HousingT('Não foi possível criar o efeito de água.')} end
            effectEditing=true
            CreateThread(function()
                while effectEditing do
                    Wait(0)
                    if not effectEditing then break end
                    DisableControlAction(0,172,true);DisableControlAction(0,173,true)
                    if IsDisabledControlJustPressed(0,172) then scale=math.min(2,scale+.01) end
                    if IsDisabledControlJustPressed(0,173) then scale=math.max(.01,scale-.01) end
                    if water then exports['forge-housing']:ScaleHygieneWater(water,scale) end
                end
            end)
            local confirmed=editor.await(previewPed,{title=HousingT('Posicionar água: ↑/↓ escala · ENTER confirmar'),handlePrecisionToggle=false,managedPrecision=false,restoreOnCancel=true,autoStop=false,onUpdate=function(newCoords)
                if water and previewPed and DoesEntityExist(previewPed) then
                    local c,rot=newCoords or GetEntityCoords(previewPed),GetEntityRotation(previewPed,2)
                    exports['forge-housing']:MoveHygieneWater(water,{x=c.x,y=c.y,z=c.z},{x=rot.x,y=rot.y,z=rot.z})
                end
                return true
            end})
            effectEditing=false
            if not confirmed then return {success=false,cancelled=true} end
            local result=exports['forge-housing']:CaptureHygienePoint(data.property_id,previewPed)
            local rot=GetEntityRotation(previewPed,2)
            result.rotation={x=rot.x,y=rot.y,z=rot.z-baseHeading};result.scale=scale
            return result
        end
        if data.action then
            editor=pr_lib.gizmo or (pr_lib.fivem and pr_lib.fivem.gizmo)
            if not editor or not editor.await then error('PRBridge gizmo unavailable') end
            local ped=PlayerPedId()
            local anim=exports['forge-housing']:GetHygieneAnimation(data.action,ped)
            if not anim then return {success=false} end
            local pose=exports['forge-housing']:ResolveHygienePose(data.property_id,data.pose or initial)
            if not pose then return {success=false} end
            previewPed=ClonePed(ped,pose.heading,false,false)
            if not previewPed or previewPed==0 then error('Preview ped unavailable') end
            SetEntityAsMissionEntity(previewPed,true,true)
            SetEntityCollision(previewPed,false,false)
            SetEntityInvincible(previewPed,true)
            SetBlockingOfNonTemporaryEvents(previewPed,true)
            FreezeEntityPosition(previewPed,true)
            SetEntityCoordsNoOffset(previewPed,pose.coords.x,pose.coords.y,pose.coords.z,false,false,true)
            SetEntityHeading(previewPed,pose.heading)
            pr_lib.requestAnimDict(anim.dict)
            TaskPlayAnim(previewPed,anim.dict,anim.clip,8.0,-8.0,-1,1,0,false,false,false)
            local confirmed=editor.await(previewPed,{title=HousingT('Posicionar animação'),restoreOnCancel=true,autoStop=false})
            if not confirmed then return {success=false,cancelled=true} end
            local captured=exports['forge-housing']:CaptureHygienePoint(data.property_id,previewPed)
            if data.action=='pee' then
                editor.stop()
                local answer=pr_lib.alertDialog({header=HousingT('Efeito de urina'),content=HousingT('Deseja posicionar a partícula no personagem?'),cancel=true,labels={confirm=HousingT('Sim'),cancel=HousingT('Não')}})
                if answer=='confirm' then
                    -- Let the confirmation key release before opening another gizmo.
                    Wait(250)
                    captured.urineEffect=editUrine(data,previewPed)
                    captured.urineEffectChanged=captured.urineEffect~=nil
                end
            end
            return captured
        end
        pr_lib.showTextUI(HousingT('[E] Confirmar ponto de higiene | [BACKSPACE] Cancelar'))
        while true do
            Wait(0)
            if IsControlJustPressed(0,177) or IsEntityDead(PlayerPedId()) then return {success=false,cancelled=true} end
            local hit,_,coords,normal=pr_lib.raycast.cam(511,4,10.0)
            if hit and coords then
                local origin=GetGameplayCamCoord()
                DrawLine(origin.x,origin.y,origin.z,coords.x,coords.y,coords.z,255,122,26,255)
                DrawMarker(28,coords.x,coords.y,coords.z,0.0,0.0,0.0,0.0,0.0,0.0,0.06,0.06,0.06,255,122,26,220,false,false,2,false,nil,nil,false)
                if IsControlJustPressed(0,38) then
                    local n=normal or vec3(0,0,0)
                    local point=vec3(coords.x+n.x*0.03,coords.y+n.y*0.03,coords.z+n.z*0.03)
                    return exports['forge-housing']:CaptureHygienePoint(data.property_id,nil,point)
                end
            end
        end
    end,debug.traceback)
    if not ok then print('[forge-realtor:hygiene-editor] '..tostring(result)) end
    cleanupPreview()
    pr_lib.hideTextUI();placing=false;RealtorRestoreTablet(generation)
    cb(ok and result or {success=false,message=HousingT('Não foi possível iniciar a interação de higiene.')})
end)
AddEventHandler('onResourceStop',function(resource)
    if resource==GetCurrentResourceName() and placing then cleanupPreview();pr_lib.hideTextUI() end
end)
