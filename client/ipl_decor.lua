RegisterNUICallback('iplPrices',function(data,cb)
    cb(pr_lib.callback.await('forge-realtor:iplPrices',15000,data.action or 'list',data.input) or {success=false})
end)
RegisterNUICallback('ownerIPL',function(data,cb)
    cb(pr_lib.callback.await('forge-housing:decorOwner',10000,data.property_id) or {success=false})
end)
RegisterNUICallback('previewIPL',function(data,cb)
    local ok,response=pcall(function()return exports['forge-housing']:PreviewIPLDecor(data.property_id,data.selection)end)
    cb(ok and response or {success=false})
end)
RegisterNUICallback('cancelIPL',function(_,cb)
    exports['forge-housing']:CancelIPLPreview();cb({success=true})
end)
RegisterNUICallback('quoteIPL',function(data,cb)
    cb(pr_lib.callback.await('forge-housing:decorQuote',10000,data.property_id,data.selection,data.revision) or {success=false})
end)
RegisterNUICallback('buyIPL',function(data,cb)
    local ok,result=pcall(pr_lib.callback.await,'forge-housing:decorBuy',15000,data.property_id,data.token,data.account)
    if not ok or type(result)~='table' then result={success=false,message=HousingT('Falha de comunicação.')} end
    if result.success and result.record then
        -- A rendering error must never discard the server's purchase receipt.
        pcall(function()exports['forge-housing']:ReceiveIPLDecor(data.property_id,result.record.shell,result.record)end)
    end
    cb(result)
    if result.message then pr_lib.Notify({description=result.message,type=result.success and 'success' or 'error'}) end
end)
AddEventHandler('forge-housing:decorPreviewInvalidated',function(id)
    SendNUIMessage({action='iplDecorChanged',data={id=id}})
end)
RegisterNUICallback('ownerPropertyShop',function(_,cb)
    exports['forge-housing']:CancelIPLPreview()
    SendNUIMessage({action='setOwnerProperty',data=false})
    cb({success=true})
end)

local inspecting=false
RegisterNUICallback('inspectIPL',function(_,cb)
    if inspecting then cb({success=false});return end
    inspecting=true
    local generation=RealtorUIGeneration()
    SetHide(true)
    pr_lib.showTextUI(HousingT('Observe o ambiente · ENTER ou BACKSPACE para voltar ao tablet'))
    Wait(250)
    while RealtorUIIsOpen() and generation==RealtorUIGeneration() do
        Wait(0)
        DisableControlAction(0,24,true);DisableControlAction(0,25,true)
        if IsControlJustPressed(0,191) or IsControlJustPressed(0,177) or IsEntityDead(PlayerPedId()) then break end
    end
    pr_lib.hideTextUI();inspecting=false;RealtorRestoreTablet(generation)
    cb({success=true})
end)
