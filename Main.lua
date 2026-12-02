local ADDON_NAME, ns = ...
local L = ns.L

ns.SLASH_ALIASES = { "/biome" }

ns.Migrate(function(db)
  db.greetOnLogin = nil
  db.names = nil
end)

function ns.DefaultCommand() ns.ToggleOptions() end

ns.DefineOptions(function(o)
  o:Header(L.SECTION_GENERAL)
  o:Checkbox("chatMessages", L.CHAT_MESSAGES, L.CHAT_MESSAGES_TIP)
end)
