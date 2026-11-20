pr_lib.callback.register('forge-realtor:doorPairs',function(source,id,action,input)
    if not RealtorIsBoss(source) then return {success=false,message=HousingT('Sem permissão.')} end
    return exports['forge-housing']:ManageDoorPairs(id,action,input)
end)
