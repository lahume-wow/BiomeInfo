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
  env.WoW.SetPlace("Stranglethorn Vale", "Booty Bay")
  T.eq(Biomes(ns), "FOREST,CITY")
  T.eq(ns.Location().name, "Booty Bay")
  env.WoW.SetPlace("Stranglethorn Vale", "Grom'gol Base Camp")
  T.eq(Biomes(ns), "FOREST,MOUNTAIN")
end

tests["lieu: Gadgetzan et Long-guet gardent les biomes de leur zone, en plus de Ville"] = function()
  local env, ns = T.load("enUS", { mountList = { 274648 } })
  env.WoW.SetPlace("Winterspring", "Everlook")
  T.eq(Biomes(ns), "FOREST,SNOWY,MOUNTAIN,CITY")
  T.eq(ns.Location().name, "Everlook")
  env.WoW.SetPlace("Tanaris", "Gadgetzan")
  T.eq(Biomes(ns), "WASTELAND,DESERT,CITY")
  T.eq(ns.Location().name, "Gadgetzan")
  env.WoW.mounted = true
  env.WoW.Fire("PLAYER_MOUNT_DISPLAY_CHANGED")
  T.eq(ns.ActiveFor(274648), true, "la Rose du désert marche dans Gadgetzan")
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
  T.eq(Biomes(ns), "FOREST,SNOWY,MOUNTAIN,CITY")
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

tests["lieu: Hyjal Summit, ses pics enneigés et ses noms de zone trompeurs"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Hyjal Summit", "", "Hyjal Summit", 2981)
  T.eq(Biomes(ns), "FOREST,MOUNTAIN")
  env.WoW.SetPlace("Hyjal Summit", "Pics Australs", "Hyjal Summit", 2981)
  T.eq(Biomes(ns), "FOREST,SNOWY,MOUNTAIN", "la partie enneigée")
  T.eq(ns.Location().monsterShares, ns.MONSTERS[16597], "les monstres du raid")
  env.WoW.SetPlace("Mount Hyjal", "Summit of Eternity", "Hyjal Summit", 2981)
  T.eq(ns.Location().place.id, 16597, "dans le raid, le jeu dit Mont Hyjal : c'est quand même le raid")
  T.eq(ns.Location().monsterShares, ns.MONSTERS[16597])
  env.WoW.SetPlace("The Root Spire", "", "Hyjal Summit", 2981)
  T.eq(ns.Location().place.id, 16597)
  env.WoW.SetPlace("Mount Hyjal", "Summit of Eternity")
  T.eq(ns.Location().place.id, 616, "dehors, c'est bien le Mont Hyjal")
end

tests["lieu: données provisoires des nouveaux raids"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Hyjal Summit", "", "Hyjal Summit", 2981)
  T.eq(ns.Location().provisional, true)
  env.WoW.SetPlace("Hyjal Summit", "Pics Australs", "Hyjal Summit", 2981)
  T.eq(ns.Location().place.id, 16587)
  T.eq(ns.Location().provisional, true, "la sous-zone hérite de son raid")
  env.WoW.SetPlace("The Barrow Deeps", "", "The Barrow Deeps", 2980)
  T.eq(ns.Location().provisional, true)
  env.WoW.SetPlace("Onyxia's Lair", nil, "Onyxia's Lair", 249)
  T.eq(ns.Location().provisional, false, "Onyxia garde ses données sans avertissement")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(ns.Location().provisional, false)
  env.WoW.SetPlace("Nowhere", "")
  T.eq(ns.Location().provisional, false, "lieu inconnu")
end

tests["où suis-je: la phrase des données provisoires"] = function()
  local env = T.load()
  env.WoW.SetPlace("Hyjal Summit", "", "Hyjal Summit", 2981)
  env.WoW.ClearChat()
  env.WoW.Slash("/biome where")
  T.contains(env.WoW.Chat(), "The biomes and monster types of Hyjal Summit are not confirmed yet")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  env.WoW.ClearChat()
  env.WoW.Slash("/biome where")
  T.ok(not env.WoW.Chat():find("not confirmed", 1, true), "ailleurs, rien")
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

tests["lieu: apostrophes typographiques"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Un\226\128\153Goro Crater", "")
  T.eq(Biomes(ns), "FOREST,MARSH", "’ et ' sont le même caractère pour la recherche")
  env.WoW.SetPlace("  The Hinterlands ", "")
  T.eq(Biomes(ns), "FOREST,MOUNTAIN", "espaces autour ignorés")
end

tests["lieu: repli sur la carte quand le nom n'est pas reconnu"] = function()
  local env, ns = T.load()
  env.WoW.maps = {
    [1449] = { name = "Un'Goro Crater", parentMapID = 1414 },
    [1414] = { name = "Kalimdor", parentMapID = 947 },
    [3001] = { name = "Northern Crystal Pylon", parentMapID = 1449 },
  }
  env.WoW.mapID = 1449
  env.WoW.SetPlace("The Shaper's Terrace Approach", "")
  T.eq(Biomes(ns), "FOREST,MARSH", "la carte d'Un'Goro")
  T.eq(ns.Location().mapID, 1449)
  env.WoW.mapID = 3001
  env.WoW.SetPlace("Somewhere Else", "")
  T.eq(Biomes(ns), "FOREST,MARSH", "une sous-carte remonte à sa carte parente")
  env.WoW.mapID = 1414
  env.WoW.SetPlace("Nowhere", "")
  T.eq(ns.Location().place, nil, "un continent n'est pas un lieu")
  env.WoW.mapID = 1449
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(Biomes(ns), "FOREST,HAUNTED", "un nom reconnu passe avant la carte")
  env.WoW.ClearChat()
  env.WoW.Slash("/biome where")
  T.contains(env.WoW.Chat(), "Map: Un'Goro Crater (1449)")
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
