import {t} from './i18n'
const names:Record<string,string>={Style:'Acabamento',Lighting:'Iluminação',Lights:'Iluminação',Numbering:'Numeração',Floor:'Piso',Walls:'Paredes',Wall:'Parede',Color:'Cor',Colors:'Cores',Interior:'Interior',ModShop:'Oficina',Pattern:'Padrão',Furnitures:'Móveis',Furniture:'Móveis',Decoration:'Decoração',Decorations:'Decoração',Theme:'Tema',Details:'Detalhes',Entities:'Detalhes',none:'Nenhum',off:'Desativado',on:'Ativado',modern:'Moderno',moody:'Sóbrio',vibrant:'Vibrante',sharp:'Elegante',monochrome:'Monocromático',seductive:'Sedutor',regal:'Clássico',aqua:'Aquático',concrete:'Concreto',plain:'Simples',marble:'Mármore',wooden:'Madeira'}
export function iplLabel(value:string):string {
 return value.split('.').map(part=>names[part]?t(names[part]):part.replace(/([a-z])([A-Z])/g,'$1 $2').replace(/_/g,' ')).join(' · ')
}
