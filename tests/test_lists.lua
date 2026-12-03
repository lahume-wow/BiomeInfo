local T = ...
local tests = {}

local BELT, PLAIN_BELT, CARROT, ROSE = 7052, 9993, 11122, 274648
local SEAL, MARK = 13209, 23206

local function Shown(pool)
  local ids = {}
  for _, row in ipairs(pool) do
    if row:IsShown() then ids[#ids + 1] = row.item.id end
  end
  return table.concat(ids, " ")
end

local function Row(pool, id)
  for _, row in ipairs(pool) do
    if row:IsShown() and row.item.id == id then return row end
  end
end

local function Swim(env, on)
  env.WoW.swimming = on
  env.WoW.Tick(2)
end

local function Mount(env, on)
  env.WoW.mounted = on
  env.WoW.Fire("PLAYER_MOUNT_DISPLAY_CHANGED")
end

tests["fenêtre: Eau montre les objets d'eau possédés, sélectionnés ou non"] = function()
  local env, ns = T.load()
  env.WoW.Give(BELT)
  local water = ns.GetItemsFrame().sections.WATER
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  T.eq(Shown(water.rows), "", "hors de l'eau : rien")
  Swim(env, true)
  T.eq(Shown(water.rows), tostring(BELT), "pas dans la liste, mais affiché")
  T.ok(not Row(water.rows, BELT).badge:IsShown(), "pas sélectionné : pas de badge")
  ns.db.waterList = { BELT }
  ns.RefreshUI()
  T.ok(not Row(water.rows, BELT).badge:IsShown(), "sélectionné, mais Eau n'est pas automatique")
  ns.db.autoWater = true
  ns.RefreshUI()
  T.ok(Row(water.rows, BELT).badge:IsShown(), "sélectionné et automatique : badge")
  ns.db.autoEquip = false
  ns.RefreshUI()
  T.ok(not Row(water.rows, BELT).badge:IsShown(), "interrupteur général en pause : pas de badge")
end

tests["fenêtre: Monture montre les objets possédés, la Rose seulement dans le désert"] = function()
  local env, ns = T.load()
  env.WoW.Give(CARROT)
  env.WoW.Give(ROSE)
  Mount(env, true)
  local mount = ns.GetItemsFrame().sections.MOUNT
  T.eq(Shown(mount.rows), tostring(CARROT))
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(Shown(mount.rows), CARROT .. " " .. ROSE)
end

tests["fenêtre: badge sur les objets des listes automatiques"] = function()
  local env, ns = T.load("enUS", { sets = { FOREST = { 19120 } } })
  env.WoW.Give(19120)
  env.WoW.Give(287043)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local terrain = ns.GetItemsFrame().sections.TERRAIN
  T.ok(Row(terrain.rows, 19120).badge:IsShown(), "dans la liste Forêt, Terrains automatique")
  T.ok(not Row(terrain.rows, 287043).badge:IsShown(), "pas dans la liste")
  T.eq(Row(terrain.rows, 19120).badge:GetTexture(), ns.AUTO_EQUIP_ICON)
  ns.db.autoTerrain = false
  ns.RefreshUI()
  T.ok(not Row(terrain.rows, 19120).badge:IsShown(), "Terrains plus automatique")

  local env2, ns2 = T.load("enUS", { autoEnemy = true, sets = { UNDEAD = { SEAL } } })
  env2.WoW.Give(SEAL)
  env2.WoW.Give(MARK)
  env2.WoW.SetPlace("Duskwood", "Darkshire")
  local monsters = ns2.GetItemsFrame().sections.MONSTER
  T.ok(Row(monsters.rows, SEAL).badge:IsShown())
  T.ok(not Row(monsters.rows, MARK).badge:IsShown())
end

tests["fenêtre: une entrée par nom d'une liste de terrain apparaît"] = function()
  local env, ns = T.load("enUS", { autoEquip = false, sets = { FOREST = { "plain trinket" } } })
  env.WoW.Give(9999)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local terrain = ns.GetItemsFrame().sections.TERRAIN
  T.eq(Shown(terrain.rows), "9999")
  T.ok(ns.InList("FOREST", 9999), "reconnue par son nom")
  T.ok(not ns.InList("MARSH", 9999))
end

tests["équipement: case Terrains et interrupteur général"] = function()
  local env, ns = T.load("enUS", { autoTerrain = false, sets = { FOREST = { 19120 } } })
  T.eq(ns.db.autoTerrain, false)
  env.WoW.Give(19120)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[13], nil, "Terrains décoché : rien")
  env.WoW.Slash("/biome equip")
  T.eq(env.WoW.equipped[13], 19120, "/biome equip le fait quand même")

  local env2 = T.load("enUS", { autoEquip = false, autoMount = true, mountList = { CARROT } })
  env2.WoW.Give(CARROT)
  Mount(env2, true)
  T.eq(env2.WoW.equipped[13], nil, "en pause : même la monture ne change rien")
end

tests["dérogation: un objet d'eau mis à la main revient en sortant de l'eau"] = function()
  local env, ns = T.load()
  env.WoW.Give(PLAIN_BELT, 6)
  env.WoW.Give(BELT)
  Swim(env, true)
  env.WoW.Click(Row(ns.GetItemsFrame().sections.WATER.rows, BELT), "LeftButton")
  T.eq(env.WoW.equipped[6], BELT)
  local char = ns.Character()
  T.eq(char.override[6].id, BELT)
  T.eq(char.override[6].kind, "WATER")
  T.eq(char.before[6], PLAIN_BELT)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(env.WoW.equipped[6], BELT, "tient tant qu'on nage")
  Swim(env, false)
  T.eq(env.WoW.equipped[6], PLAIN_BELT, "hors de l'eau : la ceinture d'avant revient")
  T.eq(char.override[6], nil)
  T.eq(char.before[6], nil)
end

tests["dérogation: un objet de monture mis à la main revient en descendant"] = function()
  local env, ns = T.load("enUS", { clickMode = "BUTTONS" })
  env.WoW.Give(9999, 13)
  env.WoW.Give(CARROT)
  Mount(env, true)
  env.WoW.Click(Row(ns.GetItemsFrame().sections.MOUNT.rows, CARROT), "LeftButton")
  T.eq(env.WoW.equipped[13], CARROT)
  T.eq(ns.Character().override[13].kind, "MOUNT")
  Mount(env, false)
  T.eq(env.WoW.equipped[13], 9999, "à pied : le bijou d'avant revient")
  T.eq(ns.Character().override[13], nil)
end

tests["dérogation: l'ancien format enregistré marche toujours"] = function()
  local env, ns = T.load()
  env.WoW.Give(SEAL, 13)
  env.WoW.Give(9999)
  local char = ns.Character()
  char.override = { [13] = SEAL }
  char.before = { [13] = 9999 }
  env.WoW.SetPlace("Duskwood", "Darkshire")
  env.WoW.Slash("/biome equip")
  T.eq(env.WoW.equipped[13], SEAL, "un simple numéro = un objet de monstre")
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.equipped[13], 9999)
  T.eq(char.override[13], nil)
end

return tests
