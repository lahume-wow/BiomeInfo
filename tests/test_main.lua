local T = ...
local tests = {}

tests["main: /biome ouvre les options"] = function()
  local env, ns = T.load()
  env.WoW.Slash("/biome")
  T.ok(ns.GetOptionsFrame():IsShown())
end

tests["main: anciens réglages de l'exemple retirés"] = function()
  local _, ns = T.load("enUS", { greetOnLogin = true, names = { "x" } })
  T.eq(ns.db.greetOnLogin, nil)
  T.eq(ns.db.names, nil)
end

tests["commandes: lock, show, hide, toggle, reset et auto"] = function()
  local env, ns = T.load("enUS", { locked = true, autoEquip = true,
    bannerPos = { "BOTTOMLEFT", "BOTTOMLEFT", 40, 30 } })
  local f = ns.GetFrame()
  ns.ToggleOptions()
  local lockBox
  for _, cb in ipairs(ns.GetOptionsFrame().checks) do
    if cb.key == "locked" then lockBox = cb end
  end
  env.WoW.Slash("/biome lock")
  T.eq(ns.db.locked, false)
  T.contains(env.WoW.Chat(), "Window unlocked")
  T.eq(lockBox:GetChecked(), false, "les options suivent")
  env.WoW.Slash("/biome lock")
  T.eq(ns.db.locked, true)
  T.contains(env.WoW.Chat(), "Window locked.")

  env.WoW.Slash("/biome hide")
  T.ok(not f:IsShown() and ns.db.showBiome == false)
  T.contains(env.WoW.Chat(), "/biome show brings it back")
  env.WoW.Slash("/biome show")
  T.ok(f:IsShown() and ns.db.showBiome == true)
  T.contains(env.WoW.Chat(), "Window shown.")
  env.WoW.Slash("/biome toggle")
  T.ok(not f:IsShown())
  env.WoW.Slash("/biome toggle")
  T.ok(f:IsShown())

  ns.db.hideInCombat = true
  env.WoW.inCombat = true
  env.WoW.Fire("PLAYER_REGEN_DISABLED")
  env.WoW.ClearChat()
  env.WoW.Slash("/biome show")
  T.contains(env.WoW.Chat(), "the options hide it in combat or in dungeons")
  env.WoW.inCombat = false
  env.WoW.Fire("PLAYER_REGEN_ENABLED")

  T.eq(f:GetLeft(), 40)
  env.WoW.Slash("/biome reset")
  T.contains(env.WoW.Chat(), "Window back in its default place.")
  T.eq(f:GetLeft() + f:GetWidth(), 1920 - 230, "à sa place par défaut, en haut à droite")
  T.eq(f:GetTop(), 1080 - 12)
  T.eq(ns.db.bannerPos[2], "BOTTOMLEFT", "puis rangée comme après un déplacement")

  env.WoW.Slash("/biome auto")
  T.eq(ns.db.autoEquip, false)
  T.contains(env.WoW.Chat(), "Automatic equipment paused.")
  env.WoW.Slash("/biome auto")
  T.eq(ns.db.autoEquip, true)
  T.contains(env.WoW.Chat(), "Automatic equipment on.")

  env.WoW.ClearChat()
  env.WoW.Slash("/biome help")
  for _, name in ipairs({ "lock", "show", "hide", "toggle", "reset", "auto" }) do
    T.contains(env.WoW.Chat(), "/biomeinfo " .. name .. " - ")
  end
end

tests["menu des addons: une entrée qui ouvre les options"] = function()
  local env, ns = T.load()
  local entries = env.AddonCompartmentFrame.registered
  T.eq(#entries, 1)
  local entry = entries[1]
  T.eq(entry.text, ns.title)
  T.eq(entry.icon, ns.LOGO_ICON)
  entry.func()
  T.ok(ns.GetOptionsFrame():IsShown())
  entry.funcOnEnter(env.AddonCompartmentFrame)
  T.contains(env.WoW.TooltipText(), ns.title)
  entry.funcOnEnter(nil)
  entry.funcOnLeave()
end

return tests
