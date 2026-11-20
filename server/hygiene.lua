pr_lib.callback.register('forge-realtor:hygienePoints',function(source,id,action,input)
    if not RealtorIsBoss(source) then return {success=false,message=HousingT('Sem permissão.')} end
    return exports['forge-housing']:ManageHygienePoints(id,action,input)
end)
