import {SendNUI} from './SendNUI'
const requests=new Map<string,Promise<string>>()
export function resolvePhoto(url:string):Promise<string> {
 if(!url?.startsWith('realtor-photo:')) return Promise.resolve(url)
 let request=requests.get(url)
 if(!request) {
   request=SendNUI('readPropertyPhoto',{id:url.slice(14)}).then(data=>{
     if(typeof data==='string') return data
     requests.delete(url); return 'images/property-card-img.png'
   }).catch(()=>{requests.delete(url);return 'images/property-card-img.png'})
   if(requests.size>=48) requests.delete(requests.keys().next().value)
   requests.set(url,request)
 }
 return request
}
