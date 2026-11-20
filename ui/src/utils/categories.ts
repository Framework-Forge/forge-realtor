
import { t } from '@utils/i18n'
export const categories=[
 {id:'house',label:t("Casas"),icon:'fa-house'},
 {id:'apartment',label:t("Apartamentos"),icon:'fa-building'},
 {id:'hotel',label:t("Hotel"),icon:'fa-hotel'},
 {id:'chalet',label:t("Chalé"),icon:'fa-mountain-sun'},
 {id:'trailer',label:t("Trailer"),icon:'fa-caravan'},
]
export function propertyCategory(p:any):string {return categories.some(c=>c.id===p?.category) ? p.category : p?.apartment ? 'apartment' : 'house'}
export function categoryLabel(p:any):string {return categories.find(c=>c.id===propertyCategory(p))?.label || t("Casas")}
