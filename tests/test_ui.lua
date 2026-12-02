local T = ...
local tests = {}

tests["bandeau: lieu et biomes"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local b = ns.GetBanner()
  T.eq(b.title:GetText(), "Duskwood")
  T.eq(b.biomes:GetText(), "Forest and Grassland · Haunted")
  T.eq(b.icons[1]:GetTexture(), ns.BIOMES.FOREST.icon)
  T.eq(b.icons[2]:GetTexture(), ns.BIOMES.HAUNTED.icon)
  T.ok(not b.icons[3]:IsShown())
end

tests["bandeau: lieu inconnu"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Nowhere", "")
  local b = ns.GetBanner()
  T.eq(b.title:GetText(), "Nowhere")
  T.eq(b.biomes:GetText(), "Unknown biome")
  T.eq(b.icons[1]:GetTexture(), ns.UNKNOWN_ICON)
  T.ok(not b.icons[2]:IsShown())
end

tests["bandeau: client français"] = function()
  local env, ns = T.load("frFR")
  env.WoW.SetPlace("Berceau-de-l'Hiver", "Long-guet")
  local b = ns.GetBanner()
  T.eq(b.title:GetText(), "Long-guet")
  T.eq(b.biomes:GetText(), "Place forte ou ville")
end

tests["bandeau: infobulle"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Stranglethorn Vale", "Booty Bay")
  local b = ns.GetBanner()
  b:GetScript("OnEnter")(b)
  local text = env.WoW.TooltipText()
  T.contains(text, "Booty Bay")
  T.contains(text, "Stranglethorn Vale")
  T.contains(text, "Stronghold or City")
end

tests["bandeau: clic sur la liste, rouage sur les options"] = function()
  local env, ns = T.load()
  local items = ns.GetItemsFrame()
  T.ok(items:IsShown())
  env.WoW.Click(ns.GetBanner())
  T.ok(not items:IsShown())
  T.eq(ns.db.showItems, false)
  env.WoW.Click(ns.GetBanner())
  T.ok(items:IsShown())
  env.WoW.Click(ns.GetBanner().gear)
  T.ok(ns.GetOptionsFrame():IsShown())
end

tests["fenêtre: masquée par l'option"] = function()
  local env, ns = T.load()
  ns.ToggleOptions()
  env.WoW.Click(ns.GetOptionsFrame().checks[2])
  T.eq(ns.db.showBiome, false)
  T.ok(not ns.GetFrame():IsShown())
  local _, ns2 = T.load("enUS", { showBiome = false })
  T.ok(not ns2.GetFrame():IsShown())
end

tests["fenêtre: une seule, la liste se replie sous le bandeau"] = function()
  local env, ns = T.load()
  env.WoW.Give(19120)
  env.WoW.Give(287043)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f = ns.GetFrame()
  T.eq(ns.GetBanner():GetParent(), f)
  T.eq(ns.GetItemsFrame():GetParent(), f)
  local _, open = f:GetSize()
  T.ok(open > 40 + 2 * 20, "bandeau + deux lignes")
  env.WoW.Click(ns.GetBanner())
  local _, closed = f:GetSize()
  T.eq(closed, 40, "repliée : le bandeau seul")
  T.ok(f:IsShown())
end

tests["fenêtre: ancienne position de la liste retirée"] = function()
  local _, ns = T.load("enUS", { itemsPos = { "TOPRIGHT", "TOPRIGHT", -230, -58 } })
  T.eq(ns.db.itemsPos, nil)
end

tests["liste: objets actifs des sacs et équipés"] = function()
  local env, ns = T.load()
  env.WoW.Give(19120)
  env.WoW.Give(12930)
  env.WoW.Give(11302)
  env.WoW.Give(287043, 11)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f = ns.GetItemsFrame()
  T.eq(f.rows[1].item.id, 287043)
  T.ok(f.rows[1].border:IsShown(), "objet équipé : liseré doré")
  T.eq(f.rows[2].item.id, 19120)
  T.ok(not f.rows[2].border:IsShown())
  T.ok(not f.rows[3] or not f.rows[3]:IsShown())
  local text = env.WoW.Texts(f)
  T.contains(text, "Predaceous Band")
  T.contains(text, "Rune of the Guard Captain")
  T.ok(not text:find("Briarwood Reed", 1, true))
end

tests["liste: suit le changement de lieu"] = function()
  local env, ns = T.load()
  env.WoW.Give(19120)
  env.WoW.Give(11302)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.contains(env.WoW.Texts(ns.GetItemsFrame()), "Uther's Strength")
  T.ok(not env.WoW.Texts(ns.GetItemsFrame()):find("Rune of the Guard Captain", 1, true))
end

tests["liste: vide"] = function()
  local env, ns = T.load()
  local f = ns.GetItemsFrame()
  T.eq(f.rows[1].item, nil)
  T.contains(env.WoW.Texts(f), "No active items here")
end

tests["liste: clic équipe, sauf en combat"] = function()
  local env, ns = T.load()
  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local f = ns.GetItemsFrame()
  env.WoW.inCombat = true
  env.WoW.ClearChat()
  env.WoW.Click(f.rows[1])
  T.eq(#env.WoW.equipCalls, 0)
  T.contains(env.WoW.Chat(), "Not possible in combat.")
  env.WoW.inCombat = false
  env.WoW.Click(f.rows[1])
  T.eq(env.WoW.equipped[13], 19120)
  T.ok(f.rows[1].border:IsShown(), "équipé après le clic")
end

return tests
