local T = ...
local tests = {}

local function Load(saved)
  return T.load("enUS", saved)
end

tests["équipement: liste du biome, emplacements libres pris par la liste hors biome"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120 }, DEFAULT = { 9999, 9998 } } })
  env.WoW.Give(19120)
  env.WoW.Give(9999)
  env.WoW.Give(9998)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.equipped[13], 9999)
  T.eq(env.WoW.equipped[11], 9998)
  env.WoW.ClearChat()
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[13], 19120)
  T.eq(env.WoW.equipped[14], 9999)
  T.eq(env.WoW.equipped[11], 9998)
  T.contains(env.WoW.Chat(), "Equipped: ")
  T.contains(env.WoW.Chat(), "Rune of the Guard Captain")
end

tests["équipement: rien si le biome ne change pas"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120 } } })
  env.WoW.Give(19120)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local calls = #env.WoW.equipCalls
  env.WoW.SetPlace("Duskwood", "Raven Hill")
  T.eq(#env.WoW.equipCalls, calls)
end

tests["équipement: désactivé par défaut, commande et Maj + clic"] = function()
  local env, ns = Load({ sets = { FOREST = { 19120 } } })
  env.WoW.Give(19120)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(#env.WoW.equipCalls, 0)
  env.WoW.Slash("/biome equip")
  T.eq(env.WoW.equipped[13], 19120)

  local env2, ns2 = Load({ sets = { FOREST = { 19120 } } })
  env2.WoW.Give(19120)
  env2.WoW.shift = true
  env2.WoW.Click(ns2.GetBanner())
  T.eq(env2.WoW.equipped[13], 19120)
  T.ok(ns2.GetItemsFrame():IsShown(), "Maj + clic ne masque pas la liste")
  T.ok(ns.db.autoEquip == false)
end

tests["équipement: attend la fin du combat"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120 } } })
  env.WoW.Give(19120)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.inCombat = true
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(#env.WoW.equipCalls, 0)
  env.WoW.ClearChat()
  env.WoW.Slash("/biome equip")
  T.contains(env.WoW.Chat(), "Gear will be swapped after combat.")
  env.WoW.inCombat = false
  env.WoW.Fire("PLAYER_REGEN_ENABLED")
  T.eq(env.WoW.equipped[13], 19120)
end

tests["équipement: par nom, arme à deux mains"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { "staff of westfall" }, DEFAULT = { 9997 } } })
  env.WoW.Give(2042)
  env.WoW.Give(9997)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.equipped[17], 9997)
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[16], 2042)
  T.eq(env.WoW.equipped[17], nil)
end

tests["équipement: deux bijoux de la même liste"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120, 270226 } } })
  env.WoW.Give(19120)
  env.WoW.Give(270226)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(env.WoW.equipped[13], 19120)
  T.eq(env.WoW.equipped[14], 270226)
end

tests["options: une liste par biome"] = function()
  local env, ns = Load()
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  local list = f.lists.sets
  T.contains(f.setLabel:GetText(), "Outside biomes")
  env.WoW.Type(list.input, "9999")
  T.eq(ns.db.sets.DEFAULT[1], 9999)
  env.WoW.Click(f.setButtons[2])
  T.contains(f.setLabel:GetText(), "Forest and Grassland")
  T.ok(f.setButtons[2].border:IsShown())
  T.ok(not f.setButtons[1].border:IsShown())
  env.WoW.Type(list.input, "|cff0070dd|Hitem:19120::::::::60:::::|h[Rune of the Guard Captain]|h|r")
  env.WoW.Type(list.input, "  Golden Banana ")
  T.eq(ns.db.sets.FOREST[1], 19120)
  T.eq(ns.db.sets.FOREST[2], "Golden Banana")
  T.eq(#ns.db.sets.DEFAULT, 1)
  T.contains(list.lines[1].text:GetText(), "Rune of the Guard Captain")
  env.WoW.Click(f.setButtons[1])
  T.contains(list.lines[1].text:GetText(), "Plain Trinket")
  T.ok(not list.lines[2]:IsShown())
  env.WoW.Click(list.lines[1].remove)
  T.eq(#ns.db.sets.DEFAULT, 0)
end

return tests
