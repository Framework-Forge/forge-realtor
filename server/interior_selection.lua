pr_lib.callback.register('forge-realtor:interiorSelection',function(src,action,name,pos)
    if action=='photo' and pos~=nil then
        local id=tonumber(pos)
        if not id or id%1~=0 or id<1 or id>2147483647 or not RealtorIsBoss(src) then return nil end
        return exports['forge-housing']:InteriorSelection(src,action,nil,id)
    end
    if not RealtorAllowed(src,'listNewProperty') then return nil end
    return exports['forge-housing']:InteriorSelection(src,action,name,pos)
end)
