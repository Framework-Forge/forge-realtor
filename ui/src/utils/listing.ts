
import { t } from '@utils/i18n'
export const listingLabel=(p:any)=>p.category==='hotel' && p.enterprise_id ? t("Hospedagem") : p.owner ? t("Vendida") : p.for_sale===true || p.for_sale===1 ? t("À venda") : t("Em Breve")
export const listingVisible=(p:any,now:number)=> (p.category==='hotel' && !!p.enterprise_id) || !p.owner || (Number(p.sold_at)>0 && now<Number(p.sold_at)+7*86400)

export const listingPrice=(p:any)=>Number(p.category==='hotel' && p.enterprise_id ? p.hourly_rate : p.price)||0

export function hotelName(property: any): string {
    return property.hotel_name || t("Hotel {0}", [property.enterprise_id ?? property.property_id])
}

export function hotelRoomLabel(property: any): string {
    return t("Andar {0} · Quarto {1}", [property.unit_floor ?? 0, property.unit_number ?? property.property_id])
}
