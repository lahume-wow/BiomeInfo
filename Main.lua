local _, ns = ...
local L = ns.L

ns.SLASH_ALIASES = { "/biome" }

ns.Migrate(function(db)
  db.greetOnLogin = nil
  db.names = nil
end)

function ns.DefaultCommand() ns.ToggleOptions() end

ns.RegisterCommand("where", function()
  local loc = ns.RefreshLocation()
  ns.Print(L.WHERE_ZONE, loc.zone or "-")
  if loc.subzone then ns.Print(L.WHERE_SUBZONE, loc.subzone) end
  if loc.instance then ns.Print(L.WHERE_INSTANCE, loc.instance, loc.instanceID or "?") end
  if loc.place then
    ns.Print(L.WHERE_BIOMES, loc.place.name, ns.BiomeNames(loc.list))
  else
    ns.Print(L.UNKNOWN_BIOME)
  end
end, L.HELP_WHERE)

ns.DefineOptions(function(o)
  o:Header(L.SECTION_GENERAL)
  o:Checkbox("chatMessages", L.CHAT_MESSAGES, L.CHAT_MESSAGES_TIP)
end)
