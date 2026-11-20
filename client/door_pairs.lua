local picking=false
local previewEntity
local returnPosition,returnHeading
local function restore()
    if previewEntity and DoesEntityExist(previewEntity) then DeleteEntity(previewEntity) end
    previewEntity=nil
    if returnPosition then
        local ped=PlayerPedId()
        SetEntityCoordsNoOffset(ped,returnPosition.x,returnPosition.y,returnPosition.z,false,false,true)
        SetEntityHeading(ped,returnHeading)
        FreezeEntityPosition(ped,false)
        returnPosition=nil
    end
    pr_lib.hideTextUI()
    DoScreenFadeIn(200)
end
function RealtorPickDoorEndpoint(name,exterior,initial,inside)
    if picking then return nil end
    picking=true
    local generation=RealtorUIGeneration()
    SetHide(true)
    local ok,result=xpcall(function()
        local ped=PlayerPedId()
        local definition=exports['forge-housing']:GetShellData(name)
        if inside and (not definition or not exterior) then return nil end
        local origin,expectedInterior
        if inside then
            returnPosition=GetEntityCoords(ped);returnHeading=GetEntityHeading(ped)
            DoScreenFadeOut(200);Wait(220);FreezeEntityPosition(ped,true)
            local destination
            if definition.ipl then
                local loaded,message=exports['forge-housing']:LoadHousingIPL(name)
                if not loaded then pr_lib.Notify({description=message,type='error'});return nil end
                expectedInterior=loaded.id
                destination=initial or loaded.coords
            else
                origin=exterior.origin or {x=exterior.x,y=exterior.y,z=exterior.z-25.0}
                local hash=type(definition.hash)=='number' and definition.hash or joaat(definition.hash)
                pr_lib.requestModel(hash)
                previewEntity=CreateObjectNoOffset(hash,origin.x,origin.y,origin.z,false,false,false)
                if not previewEntity or previewEntity==0 then return nil end
                SetEntityAsMissionEntity(previewEntity,true,true)
                SetEntityCollision(previewEntity,true,true)
                FreezeEntityPosition(previewEntity,true)
                SetModelAsNoLongerNeeded(hash)
                SetEntityHeading(previewEntity,origin.h or 0)
                local offset=initial or definition.doorOffset
                local c=GetOffsetFromEntityInWorldCoords(previewEntity,offset.x,offset.y,offset.z)
                destination={x=c.x,y=c.y,z=c.z,h=(offset.h or 0)+(origin.h or 0)}
            end
            RequestCollisionAtCoord(destination.x,destination.y,destination.z)
            SetEntityCoordsNoOffset(ped,destination.x,destination.y,destination.z,false,false,true)
            SetEntityHeading(ped,destination.h or 0)
            Wait(500);FreezeEntityPosition(ped,false);DoScreenFadeIn(200)
        end
        pr_lib.showTextUI(HousingT('[ENTER] Confirmar posição da porta | [BACKSPACE] Cancelar'))
        while true do
            Wait(0)
            if IsControlJustPressed(0,177) or IsEntityDead(ped) then return nil end
            if IsControlJustPressed(0,191) then
                local c=GetEntityCoords(ped)
                if inside and definition.ipl and GetInteriorFromEntity(ped)~=expectedInterior then
                    pr_lib.Notify({description=HousingT('Posicione a saída dentro do interior.'),type='error'})
                else
                    if origin then c=GetOffsetFromEntityGivenWorldCoords(previewEntity,c.x,c.y,c.z) end
                    return {x=c.x,y=c.y,z=c.z,h=GetEntityHeading(ped)-(origin and origin.h or 0),shell=inside and name or nil,width=1.5,length=1.5,locked=true}
                end
            end
        end
    end,debug.traceback)
    restore();picking=false;RealtorRestoreTablet(generation)
    if not ok then print('[forge-realtor:door-pairs] '..tostring(result));return nil end
    return result
end
RegisterNUICallback('propertyDoorPairs',function(data,cb)
    cb(pr_lib.callback.await('forge-realtor:doorPairs',15000,data.property_id,data.action or 'list',data.input) or {success=false})
end)
RegisterNUICallback('pickDoorEndpoint',function(data,cb)
    cb({point=RealtorPickDoorEndpoint(data.shell,data.exterior,data.initial,data.inside==true)})
end)
AddEventHandler('onResourceStop',function(name) if name==GetCurrentResourceName() and picking then restore() end end)
