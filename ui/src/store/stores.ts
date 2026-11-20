import { writable } from "svelte/store";

export const visibility = writable<boolean>(false);
export const browserMode = writable<boolean>(false);
export const resName = writable<string>("");

export const PROPERTIES = writable<any[]>([]);
export const SHELLS = writable<any[]>([]);
export const APARTMENTS = writable<any[]>([]);
export const FURNITURE_CATALOG = writable<any>({ version: 1, categories: [] });

export const REALTOR_BOSS = writable<boolean>(false);
export const REALTOR_GRADE = writable<number>(-1);

export const TEMP_HIDE = writable<boolean>(false);
export const HOTEL_CATALOG = writable<{id:string;name:string}|null>(null);

interface IConfig {
    manageProperty: number; //minimum grade to manage property | default 1
    changePropertyForSale: number; //minimum grade to list property | default 0
    sellProperty: number; //minimum grade to sell property | default 0
    listNewProperty: number; //minimum grade to list property | default 2
    deleteProperty: number; //minimum grade to delete property | default 2
    setApartments: number; //minimum grade to set apartments for players | default 2
    manageFurniture: number;
    paymentsType: string[];
}

export const CONFIG = writable<IConfig>({
    manageProperty: 1,
    changePropertyForSale: 0,
    sellProperty: 0,
    listNewProperty: 2,
    deleteProperty: 2,
    setApartments: 2,
    manageFurniture: 2,
    paymentsType: ["bank"],
});

export const OWNER_PROPERTY = writable<string | false>(false);

export const PROPERTY_DETAILS = writable<any>(null);
