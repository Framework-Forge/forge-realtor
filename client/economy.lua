RegisterNUICallback('servicePrices',function(data,cb)
    cb(pr_lib.callback.await('forge-realtor:servicePrices',15000,data.action or 'list',data.input)or {success=false})
end)
RegisterNUICallback('catalog',function(_,cb)
    cb(pr_lib.callback.await('forge-realtor:catalog',15000)or {success=false})
end)
RegisterNUICallback('taxSettings',function(data,cb)
    cb(pr_lib.callback.await('forge-realtor:taxSettings',15000,data.property_id,data.action,data.input)or {success=false})
end)

RegisterNUICallback('hotelStay',function(data,cb)
    local action=data.action or 'state'
    if action~='state' and action~='quote' and action~='confirm' then
        cb({success=false,message='Ação indisponível no tablet.'})
        return
    end
    local ok,result=pcall(function()
        return pr_lib.callback.await('forge-housing:cb:hotel',15000,action,data.property_id,data.input or {})
    end)
    cb(ok and result or {success=false,message='Não foi possível consultar a hospedagem. Tente novamente.'})
end)
