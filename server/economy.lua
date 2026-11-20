pr_lib.callback.register('forge-realtor:servicePrices',function(source,action,input)
    if not RealtorIsBoss(source)then return {success=false,message=HousingT('Sem permissão.')}end
    return exports['forge-housing']:HousingServicePrices(action,input)
end)
pr_lib.callback.register('forge-realtor:catalog',function(_,propertyId)
    local housing=exports['forge-housing']
    local properties=housing:GetProperties() or {}
    if propertyId~=nil then
        if type(propertyId)~='number' and type(propertyId)~='string' then return {success=false} end
        properties={properties[tostring(propertyId)]}
    end
    local names=housing:GetHotelNames()
    local list={}
    for _,property in pairs(properties) do
        local d=property.propertyData
        if d then list[#list+1]={property_id=d.property_id,owner=d.owner,category=d.category,street=d.street,
            region=d.region,description=d.description,price=d.price,for_sale=d.for_sale,sold_at=d.sold_at,
            enterprise_id=d.enterprise_id,hotel_name=d.category=='hotel' and names[tostring(d.enterprise_id)] or nil,
            unit_number=d.unit_number,unit_floor=d.unit_floor,hourly_rate=d.hourly_rate,daily_rate=d.daily_rate,
            shell=d.shell,apartment=d.apartment,extra_imgs=d.extra_imgs,garage_data=d.garage_data}end
    end
    return {success=true,properties=list,now=os.time()}
end)
