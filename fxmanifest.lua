fx_version 'cerulean'
use_experimental_fxv2_oal 'yes'

game "gta5"

name 'forge-realtor'
description 'Forge Realtor'
author "Xirvin & Project Sloth"
version '2.0.4'

lua54 'yes'

dependency 'pr_bridge'
dependency 'forge-housing'


ui_page 'html/index.html'

shared_script {
  '@pr_bridge/bridge/compat/housing/export_registration.lua',
  '@pr_bridge/bridge/compat/housing/events.lua',
  '@pr_bridge/init.lua',
  'shared/locale.lua',
  "shared/config.lua",
}

server_script {
  "server/**",
}

client_scripts {
  'client/zoneCreator.lua',
  'client/client.lua',
  'client/door_pairs.lua',
  'client/interior_selection.lua',
  'client/createProperty.lua',
  'client/enterprises.lua',
  'client/sync.lua',
  'client/housing_management.lua',
    'client/hygiene.lua',
  'client/ipl_decor.lua',
  'client/security.lua',
  'client/economy.lua',
  'client/gallery.lua',
}



files {
  'html/**',
  'locales/*.json',
}
