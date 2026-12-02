local T = ...
local tests = {}
local SLASH = "/" .. T.ADDON:lower()

tests["core: version 'dev' depuis le dépôt"] = function()
  local env, ns = T.load()
  T.eq(ns.VERSION, "dev")
  env.WoW.ClearChat()
  env.WoW.Slash(SLASH .. " version")
  T.contains(env.WoW.Chat(), "Version: dev")
end

tests["core: aide et commande inconnue"] = function()
  local env = T.load()
  env.WoW.ClearChat()
  env.WoW.Slash(SLASH .. " nimportequoi")
  local chat = env.WoW.Chat()
  T.contains(chat, "Unknown command: nimportequoi")
  T.contains(chat, SLASH .. " options")
end

tests["core: réglages par défaut et réglages existants conservés"] = function()
  local _, ns = T.load()
  T.eq(ns.db.chatMessages, true)
  local _, ns2 = T.load("enUS", { chatMessages = false })
  T.eq(ns2.db.chatMessages, false, "un réglage du joueur ne doit pas être écrasé")
end

tests["core: Log masqué si l'option est décochée, Print toujours affiché"] = function()
  local env, ns = T.load()
  ns.db.chatMessages = false
  env.WoW.ClearChat()
  ns.Log("courant")
  ns.Print("important")
  local chat = env.WoW.Chat()
  T.ok(not chat:find("courant", 1, true), "Log aurait dû être masqué")
  T.contains(chat, "important")
end

tests["core: une erreur dans un événement est signalée sans tout casser"] = function()
  local env, ns = T.load()
  ns.On("TEST_EVENT", function() error("boum") end)
  local called = false
  ns.On("TEST_EVENT", function() called = true end)
  env.WoW.ClearChat()
  env.WoW.Fire("TEST_EVENT")
  T.contains(env.WoW.Chat(), "boum")
  T.ok(called, "le gestionnaire suivant doit quand même être appelé")
end

tests["options: ouverture, case liée au réglage"] = function()
  local env, ns = T.load()
  env.WoW.Slash(SLASH .. " options")
  local f = ns.GetOptionsFrame()
  T.ok(f and f:IsShown(), "la fenêtre doit être ouverte")
  T.contains(f.title:GetText(), "dev")
  local cb = f.checks[1]
  T.eq(cb:GetChecked(), true)
  env.WoW.Click(cb)
  T.eq(ns.db.chatMessages, false)
  T.ok(f:GetHeight() > 30 + 24 * #f.checks, "la hauteur doit suivre le contenu")
end

tests["options: élément libre et liste choisie par get"] = function()
  local env, ns = T.load()
  local lists, current, refreshed = { a = {}, b = {} }, "a", 0
  ns.DefineOptions(function(o)
    o:Custom(30, function(parent, y)
      parent.customY = y
      return function() refreshed = refreshed + 1 end
    end)
    o:List("pick", nil, { get = function() return lists[current] end })
  end)
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  T.ok(refreshed > 0, "l'élément libre est rafraîchi à l'ouverture")
  T.eq(f.customY, -30)
  local list = f.lists.pick
  env.WoW.Type(list.input, "x")
  current = "b"
  list.ResetScroll()
  list.Refresh()
  T.ok(not list.lines[1]:IsShown(), "la liste b est vide")
  env.WoW.Type(list.input, "y")
  T.eq(lists.a[1], "x")
  T.eq(lists.b[1], "y")
  T.eq(#lists.a, 1)
end

return tests
