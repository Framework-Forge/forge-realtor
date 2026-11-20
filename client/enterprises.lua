RegisterNUICallback('enterprises',function(data,cb)
    cb(pr_lib.callback.await('forge-realtor:enterprises',15000,data.action or 'list',data.input) or {success=false,message=HousingT('Sem resposta do servidor.')})
end)
RegisterNUICallback('enterprisePosition',function(data,cb)
    if data and data.laser==true then
        local laser=pr_lib.devlaser
        if not RealtorUIIsOpen() or not laser or laser.isActive() then
            cb({error=HousingT('O laser está indisponível ou já está em uso.')})
            return
        end
        local generation=RealtorUIGeneration()
        local point
        local mutedControls={38,47,74,244}
        SetHide(true)
        local ok,err=xpcall(function()
            for _,key in ipairs(mutedControls) do DisableControlAction(0,key,true) end
            if not laser.start({distance=50.0}) then return end
            pr_lib.showTextUI(HousingT('Mire no ponto da recepção. Enter confirma e Backspace cancela.'))
            local deadline=GetGameTimer()+120000
            while RealtorUIIsOpen() and generation==RealtorUIGeneration() and laser.isActive() and GetGameTimer()<deadline do
                Wait(0)
                DisablePlayerFiring(PlayerId(),true)
                for _,key in ipairs(mutedControls) do DisableControlAction(0,key,true) end
                if IsControlJustReleased(0,201) or IsDisabledControlJustReleased(0,201) then
                    local hit=laser.getTarget()
                    if hit and hit.hit and hit.coords then
                        local c=hit.coords
                        point={x=c.x,y=c.y,z=c.z,heading=GetEntityHeading(PlayerPedId())}
                        break
                    end
                end
            end
        end,debug.traceback)
        if laser.isActive() then laser.stop(true) end
        pr_lib.hideTextUI()
        RealtorRestoreTablet(generation)
        if not ok then print('[forge-realtor:enterprise-position] '..tostring(err)) end
        cb(point or (ok and {cancelled=true} or {error=HousingT('Não foi possível capturar a posição.')}))
        return
    end
    local ped=PlayerPedId()
    local coords=GetEntityCoords(ped)
    cb({x=coords.x,y=coords.y,z=coords.z,heading=GetEntityHeading(ped)})
end)
