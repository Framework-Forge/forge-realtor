VersionCheck = true

Config = Config or {}

-- Set your Real Estate jobs here
Config.RealtorJobNames = { -- add multiple realestate jobs that are allowed to sell properties!
    "realestate",
    -- "realestate2",
    -- "realestate3",
}

Config.PaymentsType = {
    "bank",
    "money",
    "crypto",
    "coin",
}


Config.HouseObjects = {
    { model = 'lf_house_04_' },
    { model = 'lf_house_05_' },
    { model = 'lf_house_07_' },
    { model = 'lf_house_08_' },
    { model = 'lf_house_09_' },
    { model = 'lf_house_10_' },
    { model = 'lf_house_11_' },
    { model = 'lf_house_13_' },
    { model = 'lf_house_15_' },
    { model = 'lf_house_16_' },
    { model = 'lf_house_17_' },
    { model = 'lf_house_18_' },
    { model = 'lf_house_19_' },
    { model = 'lf_house_20_' },
}
-- Set this value to true if you want to use the command to open the Housing Menu(Realtor Menu)
Config.UseCommand = true

-- Set this value to TRUE if you want to use the Config.ItemName as a usable Item to open the Housing Menu(Realtor Menu)
Config.UseItem = false

--Set this value to FALSE if u DON'T want to play the tablet animation when using /housing or the usable item
Config.PlayAnimation = true

--Change this to whatever prop u want to use for the animation
Config.AnimationProp = 'prop_cs_tablet'

Config.ItemName = "tablet"  -- Item name to make it usable. 
-- Change the uniqueness and the usability inside qb-core -> items.lua to TRUE
-- add this item to a shop or anything else!

--Commisions is handled in forge-housing config.

Config.RealtorPerms = {
    manageProperty = 1, --minimum grade to manage property | default 1
    changePropertyForSale = 0, --minimum grade to list property | default 0
    sellProperty = 0, --minimum grade to sell property | default 0
    listNewProperty = 2, --minimum grade to list property | default 2
    deleteProperty = 2, --minimum grade to delete property | default 2
    setApartments = 2, --minimum grade to set apartments for players | default 2
    manageFurniture = 2, --minimum grade to manage furniture catalog
}

RealtorJobs = {}

-- Convert config table to usable keys
for i = 1, #Config.RealtorJobNames do
    RealtorJobs[Config.RealtorJobNames[i]] = true
end
