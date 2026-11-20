local selecting=false
RegisterNUICallback('ownerSecurity',function(data,cb)
    local ok,result=pcall(pr_lib.callback.await,'forge-housing:security',15000,data.property_id,data.action or 'list',data.input)
    cb(ok and result or {success=false,message=HousingT('Falha de comunicação.')})
end)
RegisterNUICallback('viewSecurityCamera',function(data,cb)
    if selecting then cb({success=false});return end
    selecting=true;local generation=RealtorUIGeneration();SetHide(true)
    local running=true
    CreateThread(function()
        while running do
            Wait(100)
            if running and (not RealtorUIIsOpen() or generation~=RealtorUIGeneration())then
                pcall(function()exports['forge-housing']:CloseSecurityCamera()end);break
            end
        end
    end)
    local ok,result=pcall(function()return exports['forge-housing']:ViewSecurityCamera(data.property_id,data.id,data.filter)end)
    running=false;selecting=false;RealtorRestoreTablet(generation);cb(ok and result or {success=false})
end)
RegisterNUICallback('placeSecurityPanel',function(data,cb)
    if selecting then cb({success=false});return end
    selecting=true
    local generation=RealtorUIGeneration()
    local entity,editor
    local ok,result=pcall(function()
        local record=pr_lib.callback.await('forge-housing:security',10000,data.property_id,'list')
        if not record or not record.success then return record or {success=false}end
        local hash=joaat('ba_prop_battle_secpanel')
        if not IsModelInCdimage(hash) or not IsModelValid(hash)then return {success=false,message=HousingT('O modelo do painel de alarme não está disponível nesta versão do jogo.')}end
        pr_lib.requestModel(hash)
        SetHide(true)
        exports['forge-housing']:HideSecurityPanel(data.property_id,true)
        local at=record.panel or GetOffsetFromEntityInWorldCoords(PlayerPedId(),0.0,1.0,0.0)
        local rot=record.panel and record.panel.rotation or {x=0,y=0,z=GetEntityHeading(PlayerPedId())}
        entity=CreateObjectNoOffset(hash,at.x,at.y,at.z,false,false,false)
        SetModelAsNoLongerNeeded(hash)
        if entity==0 then return {success=false}end
        SetEntityAsMissionEntity(entity,true,true);SetEntityCollision(entity,false,false);FreezeEntityPosition(entity,true)
        SetEntityRotation(entity,rot.x,rot.y,rot.z,2,true)
        editor=pr_lib.gizmo or (pr_lib.fivem and pr_lib.fivem.gizmo)
        local confirmed=editor.await(entity,{title=HousingT('Posicionar painel de alarme'),restoreOnCancel=true,autoStop=false})
        if not confirmed or not RealtorUIIsOpen() or generation~=RealtorUIGeneration() then return {success=false}end
        local pos,rotation=GetEntityCoords(entity),GetEntityRotation(entity,2)
        return pr_lib.callback.await('forge-housing:security',10000,data.property_id,'panel',{revision=record.revision,coords={x=pos.x,y=pos.y,z=pos.z},rotation={x=rotation.x,y=rotation.y,z=rotation.z}})
    end)
    if editor and editor.stop then pcall(editor.stop)end
    if entity and entity~=0 and DoesEntityExist(entity)then DeleteEntity(entity)end
    pcall(function()exports['forge-housing']:HideSecurityPanel(data.property_id,false)end)
    selecting=false;RealtorRestoreTablet(generation)
    cb(ok and result or {success=false,message=HousingT('Não foi possível posicionar o painel de alarme.')})
end)
