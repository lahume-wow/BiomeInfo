local T = ...
local tests = {}

tests["fenêtre: anneau de recharge sur les objets à effet Utiliser"] = function()
  local env, ns = T.load("enUS", { displayMode = "DETAILED" })
  env.WoW.cooldowns[270226] = { 100, 300 }
  env.WoW.cooldowns[19120] = { 100, 1 }
  env.WoW.Give(270226, 13)
  env.WoW.Give(19120)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  local rows = ns.GetItemsFrame().rows
  local banana, rune
  for _, row in ipairs(rows) do
    if row.item and row.item.id == 270226 then banana = row end
    if row.item and row.item.id == 19120 then rune = row end
  end
  T.ok(banana.cooldown:IsShown(), "en recharge : l'anneau s'affiche")
  T.eq(banana.cooldown._cooldown[1], 100)
  T.eq(banana.cooldown._cooldown[2], 300)
  T.ok(not rune.cooldown:IsShown(), "recharge globale ignorée")
  env.WoW.cooldowns[270226] = nil
  env.WoW.cooldowns[19120] = { 200, 30 }
  env.WoW.Fire("BAG_UPDATE_COOLDOWN")
  T.ok(not banana.cooldown:IsShown(), "recharge finie")
  T.ok(rune.cooldown:IsShown(), "objet des sacs aussi")
  T.eq(rune.cooldown._cooldown[2], 30)
end

tests["lieux inconnus: désactivé par défaut"] = function()
  local env, ns = T.load()
  T.eq(ns.db.reportUnknown, false)
  env.WoW.SetPlace("Nowhere", "Nothing")
  T.eq(next(ns.db.unknownPlaces), nil)
end

tests["lieux inconnus: notés une fois, puis affichés pour copie"] = function()
  local env, ns = T.load("enUS", { reportUnknown = true })
  env.WoW.ClearChat()
  env.WoW.SetPlace("Nowhere", "Nothing")
  T.contains(env.WoW.Chat(), "Unknown place noted: Nothing")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  env.WoW.SetPlace("Nowhere", "Nothing")
  env.WoW.SetPlace("Lost Isle", nil, "Lost Isle", 4242)
  local count = 0
  for _ in pairs(ns.db.unknownPlaces) do count = count + 1 end
  T.eq(count, 2, "chaque lieu une seule fois ; Elwynn est connu")
  env.WoW.Slash("/biome unknown")
  local copy = ns.GetCopyFrame()
  T.ok(copy:IsShown())
  T.eq(copy.title:GetText(), "Unknown places")
  local text = copy.edit:GetText()
  T.contains(text, "Zone: Nowhere | Subzone: Nothing")
  T.contains(text, "Instance: Lost Isle (4242)")
  T.ok(copy.edit:HasFocus(), "prêt à copier")
  env.WoW.ClearChat()
  env.WoW.Slash("/biome unknown clear")
  T.contains(env.WoW.Chat(), "Unknown places cleared.")
  T.eq(next(ns.db.unknownPlaces), nil)
  env.WoW.ClearChat()
  env.WoW.Slash("/biome unknown")
  T.contains(env.WoW.Chat(), "No unknown place noted.")
end

tests["lieux inconnus: la case des options note le lieu actuel"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Nowhere", "Nothing")
  ns.ToggleOptions()
  local box
  for _, cb in ipairs(ns.GetOptionsFrame().checks) do
    if cb.key == "reportUnknown" then box = cb end
  end
  T.ok(box, "case dans l'onglet Fenêtre")
  T.eq(box:GetParent(), ns.GetOptionsFrame().tabs[1].page)
  env.WoW.Click(box)
  T.eq(ns.db.reportUnknown, true)
  T.ok(next(ns.db.unknownPlaces), "le lieu où l'on est est noté tout de suite")
end

return tests
