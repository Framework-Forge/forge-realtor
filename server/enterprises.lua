pr_lib.callback.register('forge-realtor:enterprises',function(source,action,data)
    local allowed=action=='list' or (action=='save' and type(data)=='table' and not data.id)
    if not (allowed and RealtorAllowed(source,'listNewProperty') or not allowed and RealtorIsBoss(source)) then
        return {success=false,message=HousingT('Sem permissão para gerenciar empreendimentos.')}
    end
    local ok,result=pcall(function()
        if action=='list' then return exports['forge-housing']:ListEnterprises() end
        if action=='save' or action=='delete' then return exports['forge-housing']:SaveEnterprise(data,action=='delete') end
        return {success=false,message=HousingT('Operação inválida.')}
    end)
    if not ok then print('[forge-realtor:enterprises] '..tostring(result));return {success=false,message=HousingT('Falha ao salvar empreendimento.')} end
    return result
end)
