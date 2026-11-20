pr_lib.callback.register('forge-realtor:iplPrices',function(source,action,input)
    if not RealtorIsBoss(source) then return {success=false,message=HousingT('Sem permissão.')} end
    return exports['forge-housing']:ManageIPLPrices(action or 'list',input)
end)
