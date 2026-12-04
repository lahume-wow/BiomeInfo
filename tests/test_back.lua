local T = ...
local tests = {}

local PENDANT, AMULET, DEMON_NECK = 9992, 6695, 287035
local SWORD, SHIELD, DEMONSLAYER = 9994, 9997, 13044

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

tests["par défaut: le collier d'avant revient en un clic"] = function()
  local env, ns = T.load("enUS", { displayMode = "SECTIONS" })
  env.WoW.Give(PENDANT, 2)
  env.WoW.Give(AMULET)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local f = ns.GetItemsFrame()
  T.eq(Shown(f.defaultRows), tostring(PENDANT), "la fenêtre propose un collier : le sien est affiché")
  T.ok(Row(f.defaultRows, PENDANT).border:IsShown(), "porté : liseré doré")
  env.WoW.Click(Row(f.defaultRows, PENDANT), "LeftButton")
  T.eq(#env.WoW.equipCalls, 0, "déjà porté : rien à faire")
  env.WoW.Click(Row(f.sections.MONSTER.rows, AMULET), "LeftButton")
  T.eq(env.WoW.equipped[2], AMULET)
  T.ok(f.defaultLabel:IsShown())
  local back = Row(f.defaultRows, PENDANT)
  T.ok(back, "le collier d'avant est proposé")
  T.eq(back.item.backSlot, 2)
  env.WoW.Click(back, "LeftButton")
  T.eq(env.WoW.equipped[2], PENDANT, "remis à son emplacement")
  local char = ns.Character()
  T.eq(char.override[2], nil, "plus de dérogation")
  T.eq(char.before[2], nil)
  T.eq((char.previous or {})[2], nil)
  T.eq(Shown(f.defaultRows), tostring(PENDANT), "il reste affiché tant que l'amulette est proposée")
  T.ok(Row(f.defaultRows, PENDANT).border:IsShown())

  env.WoW.SetPlace("Mulgore", "")
  T.eq(Shown(f.defaultRows), "", "plus de collier proposé : plus de collier par défaut")
  T.ok(not f.defaultLabel:IsShown(), "section vide : cachée")
end

tests["par défaut: un bijou de biome cliqué à la main, sans ensemble"] = function()
  local env, ns = T.load("enUS", { clickMode = "BUTTONS", autoEquip = false })
  env.WoW.Give(9999, 13)
  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f = ns.GetItemsFrame()
  env.WoW.Click(Row(f.sections.TERRAIN.rows, 19120), "LeftButton")
  T.eq(env.WoW.equipped[13], 19120)
  local back = Row(f.defaultRows, 9999)
  T.ok(back, "l'ancien bijou est proposé sans ensemble par défaut")
  T.eq(back.item.backSlot, 13)
  env.WoW.Click(back, "LeftButton")
  T.eq(env.WoW.equipped[13], 9999)
end

tests["par défaut: la pièce remplacée par l'équipement automatique"] = function()
  local env, ns = T.load("enUS", { sets = { FOREST = { 19120 } } })
  env.WoW.Give(9999, 13)
  env.WoW.Give(19120)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[13], 19120)
  local back = Row(ns.GetItemsFrame().defaultRows, 9999)
  T.ok(back, "l'ancien bijou est proposé")
  T.eq(back.item.backSlot, 13)
end

tests["par défaut: sinon, l'objet de l'ensemble pour cet emplacement"] = function()
  local env, ns = T.load("enUS", {
    autoEquip = false,
    characters = { ["Testchar-Testrealm"] = { specs = { { set = "Daily" }, {} } } },
  })
  env.WoW.equipmentSets = { { id = 4, name = "Daily", items = { [2] = PENDANT } } }
  env.WoW.Give(AMULET, 2)
  env.WoW.Give(PENDANT)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local back = Row(ns.GetItemsFrame().defaultRows, PENDANT)
  T.ok(back, "le collier de l'ensemble est proposé")
  T.eq(back.item.backSlot, 2)
end

tests["par défaut: deux objets de suite, on revient à la pièce normale"] = function()
  local env, ns = T.load()
  env.WoW.Give(PENDANT, 2)
  env.WoW.Give(AMULET)
  env.WoW.Give(DEMON_NECK)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local f = ns.GetItemsFrame()
  env.WoW.Click(Row(f.sections.MONSTER.rows, AMULET), "LeftButton")
  env.WoW.Click(Row(f.sections.MONSTER.rows, DEMON_NECK), "LeftButton")
  T.eq(env.WoW.equipped[2], DEMON_NECK)
  T.eq(Shown(f.defaultRows), tostring(PENDANT), "pas l'amulette : le collier normal")
end

tests["par défaut: une arme à deux mains, l'épée et le bouclier reviennent"] = function()
  local env, ns = T.load()
  env.WoW.Give(SWORD, 16)
  env.WoW.Give(SHIELD, 17)
  env.WoW.Give(DEMONSLAYER)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local f = ns.GetItemsFrame()
  env.WoW.Click(Row(f.sections.MONSTER.rows, DEMONSLAYER), "LeftButton")
  T.eq(env.WoW.equipped[16], DEMONSLAYER)
  T.eq(env.WoW.equipped[17], nil)
  local back = Row(f.defaultRows, SWORD)
  T.ok(back, "l'épée est proposée")
  T.eq(Row(f.defaultRows, SHIELD), nil, "le bouclier revient avec l'épée")
  env.WoW.Click(back, "LeftButton")
  T.eq(env.WoW.equipped[16], SWORD)
  T.eq(env.WoW.equipped[17], SHIELD)
end

tests["par défaut: en combat, rien ne change et rien n'est retenu"] = function()
  local env, ns = T.load()
  env.WoW.Give(PENDANT, 2)
  env.WoW.Give(AMULET)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  env.WoW.inCombat = true
  env.WoW.Click(Row(ns.GetItemsFrame().sections.MONSTER.rows, AMULET), "LeftButton")
  T.eq(env.WoW.equipped[2], PENDANT)
  T.eq((ns.Character().previous or {})[2], nil)
  T.eq((ns.Character().override or {})[2], nil)
end

tests["par défaut: remettre soi-même sa pièce efface la mémoire"] = function()
  local env, ns = T.load()
  env.WoW.Give(PENDANT, 2)
  env.WoW.Give(AMULET)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local f = ns.GetItemsFrame()
  env.WoW.Click(Row(f.sections.MONSTER.rows, AMULET), "LeftButton")
  T.eq(ns.Character().previous[2], PENDANT)
  env.WoW.Equip(PENDANT, 2)
  T.eq(ns.Character().previous[2], nil)
  T.eq(Shown(f.defaultRows), tostring(PENDANT), "le collier porté reste affiché")
  T.ok(Row(f.defaultRows, PENDANT).border:IsShown())
end

return tests
