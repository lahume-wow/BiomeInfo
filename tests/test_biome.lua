local T = ...
local tests = {}

local function Biomes(ns)
  return table.concat(ns.Location().list, ",")
end

tests["lieu: zone"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(Biomes(ns), "FOREST")
  T.eq(ns.Location().name, "Elwynn Forest")
end

tests["lieu: une sous-zone remplace les biomes de sa zone"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Winterspring", "Everlook")
  T.eq(Biomes(ns), "CITY")
  T.eq(ns.Location().name, "Everlook")
  env.WoW.SetPlace("Winterspring", "Frostfire Hot Springs")
  T.eq(Biomes(ns), "FOREST,SNOWY,MOUNTAIN")
end

tests["lieu: sous-zone du même nom dans une autre zone"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Alterac Mountains", "Dalaran")
  T.eq(Biomes(ns), "SNOWY,MOUNTAIN")
  env.WoW.SetPlace("City of Dalaran", "Dalaran")
  T.eq(Biomes(ns), "CITY")
end

tests["lieu: noms du client français"] = function()
  local env, ns = T.load("frFR")
  env.WoW.SetPlace("Berceau-de-l'Hiver", "Long-guet")
  T.eq(Biomes(ns), "CITY")
  T.eq(ns.Location().name, "Long-guet")
  env.WoW.SetPlace("Forêt d'Elwynn", "Comté-de-l'Or")
  T.eq(Biomes(ns), "FOREST")
  T.eq(ns.Location().name, "Forêt d'Elwynn")
end

tests["lieu: instance"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("The Deadmines", nil, "The Deadmines", 36)
  T.eq(Biomes(ns), "UNDERGROUND,CITY")
  env.WoW.SetPlace("Ahn'Qiraj Temple", nil, "Ahn'Qiraj", 531)
  T.eq(Biomes(ns), "DESERT,CITY")
end

tests["lieu: sous-zone du nom d'une instance, dehors"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Tirisfal Glades", "Ruins of Lordaeron")
  T.eq(Biomes(ns), "FOREST,WASTELAND,HAUNTED", "les Ruines dehors : les biomes de Tirisfal")
  T.eq(ns.Location().name, "Tirisfal Glades")
  env.WoW.SetPlace("Undercity", "The Trade Quarter")
  T.eq(Biomes(ns), "WASTELAND,HAUNTED,UNDERGROUND,CITY", "Fossoyeuse ne change pas")
  env.WoW.SetPlace("Ruins of Lordaeron", nil, "Ruins of Lordaeron", 2000)
  T.eq(Biomes(ns), "WASTELAND,HAUNTED,CITY", "dans le donjon : ses biomes")
  env.WoW.SetPlace("Tirisfal Glades", "Scarlet Monastery")
  T.eq(Biomes(ns), "FOREST,WASTELAND,HAUNTED", "les abords du Monastère aussi")
end

tests["lieu: inconnu"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Nowhere", "")
  local loc = ns.Location()
  T.eq(loc.place, nil)
  T.eq(#loc.list, 0)
  T.eq(loc.name, "Nowhere")
end

tests["lieu: texte secret compté comme absent"] = function()
  local env, ns = T.load()
  env.WoW.secrets["Duskwood"] = true
  env.WoW.SetPlace("Duskwood", "")
  T.eq(ns.Location().place, nil)
end

tests["lieu: les écouteurs sont prévenus d'un changement"] = function()
  local env, ns = T.load()
  ns.Location()
  local calls = 0
  ns.OnPlaceChange(function() calls = calls + 1 end)
  env.WoW.SetPlace("Westfall", "Sentinel Hill")
  env.WoW.Fire("ZONE_CHANGED")
  T.eq(calls, 1)
end

tests["objets: actifs selon le biome"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(ns.ActiveFor(19120), true)
  local active, why = ns.ActiveFor(11302)
  T.eq(active, true)
  T.eq(why, "Haunted")
  T.eq(ns.ActiveFor(12930), false)
  T.eq(ns.ActiveFor(6948), nil)
end

tests["objets: actifs selon la zone"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(ns.ActiveFor(2042), false)
  env.WoW.SetPlace("Westfall", "Sentinel Hill")
  local active, why = ns.ActiveFor(2042)
  T.eq(active, true)
  T.eq(why, "Westfall")
  env.WoW.SetPlace("Feralas", "The Maul")
  T.eq(ns.ActiveFor(18706), true)
  env.WoW.SetPlace("The Deadmines", nil, "The Deadmines", 36)
  T.eq(ns.ActiveFor(2042), true)
end

tests["commande: /biome where"] = function()
  local env = T.load()
  env.WoW.SetPlace("Stranglethorn Vale", "Booty Bay")
  env.WoW.ClearChat()
  env.WoW.Slash("/biome where")
  local chat = env.WoW.Chat()
  T.contains(chat, "Zone: Stranglethorn Vale")
  T.contains(chat, "Subzone: Booty Bay")
  T.contains(chat, "Biomes of Booty Bay: Forest and Grassland, Stronghold or City")
  env.WoW.SetPlace("The Deadmines", nil, "The Deadmines", 36)
  env.WoW.ClearChat()
  env.WoW.Slash("/biome where")
  T.contains(env.WoW.Chat(), "Instance: The Deadmines (36)")
  env.WoW.SetPlace("Nowhere", "")
  env.WoW.ClearChat()
  env.WoW.Slash("/biome where")
  T.contains(env.WoW.Chat(), "Unknown biome")
end

return tests
