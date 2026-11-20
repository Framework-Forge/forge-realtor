function RealtorIsBoss(source)
    local core=exports['qb-core']:GetCoreObject()
    local player=core.Functions.GetPlayer(source)
    local job=player and player.PlayerData.job
    if not job or not RealtorJobs[job.name] then return false end
    if job.isboss==true or (type(job.grade)=='table' and job.grade.isboss==true) then return true end
    local level=type(job.grade)=='table' and job.grade.level or job.grade
    local definition=core.Shared and core.Shared.Jobs and core.Shared.Jobs[job.name]
    local grade=definition and definition.grades and (definition.grades[tostring(level)] or definition.grades[tonumber(level)])
    return grade and grade.isboss==true or false
end
pr_lib.callback.register('forge-realtor:isBoss',function(source) return RealtorIsBoss(source) end)
function RealtorAllowed(source, permission)
    if RealtorIsBoss(source) then return true end
    if pr_lib.ace and pr_lib.ace.isPlayerAceAllowed and pr_lib.ace.isPlayerAceAllowed(source,'forge-core.admin') then return true end
    local player=exports['qb-core']:GetCoreObject().Functions.GetPlayer(source)
    local job=player and player.PlayerData.job
    if not job or not RealtorJobs[job.name] or job.onduty==false then return false end
    local grade=type(job.grade)=='table' and job.grade.level or job.grade
    return (tonumber(grade) or 0)>=(tonumber(Config.RealtorPerms[permission]) or 2)
end
local editingDoors={}
pr_lib.callback.register('forge-realtor:doors',function(source,id,action,index,data)
    if not RealtorIsBoss(source) then return {success=false,message=HousingT('Sem permissão.')} end
    if (action=='save' or action=='delete' or action=='refresh') and (type(data)~='table' or not tonumber(data.id)) then return {success=false,message=HousingT('Atualize o tablet antes de editar esta tranca.')} end
    if action=='save' and type(data.base)~='table' then return {success=false,message=HousingT('Versão da edição ausente.')} end
    local key=tostring(id)
    if action~='list' and editingDoors[key] then return {success=false,message=HousingT('Uma alteração está em andamento.')} end
    if action~='list' then editingDoors[key]=true end
    local ok,result=pcall(function() return exports['forge-housing']:ManagePropertyDoors(id,action,index,data) end)
    if action~='list' then editingDoors[key]=nil end
    if not ok then print('[forge-realtor:doors] '..tostring(result));return {success=false,message=HousingT('Falha ao atualizar as trancas.')} end
    return result
end)
pr_lib.callback.register('forge-realtor:removeOwner',function(source,id)
    if not RealtorIsBoss(source) then return false,HousingT('Sem permissão.') end
    return exports['forge-housing']:RemovePropertyOwner(id)
end)

pr_lib.callback.register('forge-realtor:managementList',function(source)
    if not RealtorIsBoss(source) then return {success=false} end
    return {success=true,properties=exports['forge-housing']:GetRealtorPropertySummaries()}
end)

pr_lib.callback.register('forge-realtor:residents',function(source,action,id,citizenid,stayId)
    local boss=RealtorIsBoss(source)
    local readOnly=action=='list' or action=='details'
    if not (boss or (readOnly and RealtorAllowed(source,'setApartments'))) then
        return {success=false,message=HousingT('Sem permissão.')}
    end
    local housing=exports['forge-housing']
    local ok,result=pcall(function()
        if action=='list' then return {success=true,properties=housing:GetRealtorPropertySummaries()} end
        if type(id)~='string' and type(id)~='number' then return nil end
        if action=='details' then return housing:GetRealtorResidents(id) end
        if action=='eject' or action=='revoke' then return housing:ManageRealtorResident(id,action,citizenid,stayId) end
    end)
    if not ok then print('[forge-realtor:residents] '..tostring(result)) end
    return ok and result or {success=false,message=HousingT('Não foi possível concluir a operação.')}
end)

pr_lib.callback.register('forge-realtor:waypoint',function(_,id)
    return exports['forge-housing']:GetPropertyWaypoint(id)
end)
pr_lib.callback.register('forge-realtor:deleteProperty',function(source,id)
    if not RealtorIsBoss(source) then return {success=false,message=HousingT('Sem permissão.')} end
    return exports['forge-housing']:DeleteRealtorProperty(id,source)
end)

pr_lib.callback.register('forge-realtor:catalogTime',function() return {now=os.time()} end)

local savingProperties={}
pr_lib.callback.register('forge-realtor:saveProperty',function(source,id,data)
    if not RealtorIsBoss(source) then return {success=false,message=HousingT('Apenas o boss pode editar imóveis.')} end
    if type(data)~='table' or type(data.base)~='table' then return {success=false,message=HousingT('Atualize o formulário antes de salvar.')} end
    local key=tostring(id)
    if savingProperties[key] then return {success=false,message=HousingT('Aguarde o salvamento anterior.')} end
    savingProperties[key]=true
    local ok,result=pcall(function()
        local shells=exports['forge-housing']:GetShells()
        if data.shell~='mlo' and not (shells and shells[data.shell]) then return {success=false,message=HousingT('Interior não cadastrado.')} end
        data.imgs=RealtorValidatePhotos(source,data.imgs,id)
        if not data.imgs then return {success=false,message=HousingT('Galeria inválida.')} end
        local saved=exports['forge-housing']:SaveRealtorProperty(id,data)
        if saved.success then RealtorLinkPhotos(source,data.imgs,id) end
        return saved
    end)
    savingProperties[key]=nil
    if not ok then print('[forge-realtor:save] '..tostring(result));return {success=false,message=HousingT('Erro ao salvar o imóvel.')} end
    return result
end)
