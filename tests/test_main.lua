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

return tests
