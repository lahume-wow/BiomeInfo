local T = ...
local tests = {}

local function CheckEntry(ns, label, entry)
  T.ok(type(entry[1]) == "string" and entry[1] ~= "", label .. " : nom manquant")
  for i = 2, #entry do
    T.ok(ns.BIOMES[entry[i]], label .. " : biome inconnu " .. tostring(entry[i]))
  end
end

tests["données: les dix biomes ont un nom traduit et une icône"] = function()
  local _, ns = T.load("frFR")
  T.eq(#ns.BIOME_ORDER, 10)
  for _, key in ipairs(ns.BIOME_ORDER) do
    local biome = ns.BIOMES[key]
    T.ok(biome and biome.icon, key .. " : icône manquante")
    T.ok(biome.name and biome.name ~= "BIOME_" .. key, key .. " : nom manquant")
  end
  T.eq(ns.BIOMES.CITY.name, "Place forte ou ville")
end

tests["données: chaque icône existe dans Media"] = function()
  local _, ns = T.load()
  local icons = { ns.UNKNOWN_ICON, ns.AUTO_EQUIP_ICON, ns.LOGO_ICON, ns.DOT_ICON }
  for _, key in ipairs(ns.BIOME_ORDER) do icons[#icons + 1] = ns.BIOMES[key].icon end
  for _, key in ipairs(ns.CREATURE_ORDER) do icons[#icons + 1] = ns.CREATURES[key].icon end
  for _, icon in ipairs(icons) do
    local file = icon:match("\\Media\\(.+)$")
    T.ok(file, icon .. " : pas dans Media")
    local f = io.open("Media/" .. file .. ".tga", "rb")
    T.ok(f, "Media/" .. file .. ".tga introuvable")
    f:close()
  end
end

tests["données: icône de la liste des addons"] = function()
  local env = T.load()
  local file = env.WoW.metadata.IconTexture:match("^Interface\\AddOns\\BiomeInfo\\(.+)$")
  T.ok(file, "icône dans le dossier de l'addon")
  local f = io.open((file:gsub("\\", "/")) .. ".tga", "rb")
  T.ok(f, file .. ".tga introuvable")
  if f then f:close() end
end

tests["données: zones"] = function()
  local _, ns = T.load()
  local seen = {}
  for id, entry in pairs(ns.ZONES) do
    T.ok(type(id) == "number", tostring(id) .. " : ID numérique attendu")
    CheckEntry(ns, tostring(id), entry)
    T.ok(#entry >= 2, entry[1] .. " : aucun biome")
    T.ok(not seen[entry[1]], entry[1] .. " : en double")
    seen[entry[1]] = true
  end
end

tests["données: sous-zones"] = function()
  local _, ns = T.load()
  for id, entry in pairs(ns.SUBZONES) do
    CheckEntry(ns, tostring(id), entry)
    T.ok(#entry >= 2, entry[1] .. " : aucun biome")
    T.ok(type(id) == "number" or id == entry[1], entry[1] .. " : clé = ID ou nom anglais")
    T.ok(entry.zone == nil or ns.ZONES[entry.zone], entry[1] .. " : zone parente inconnue")
    T.ok(not ns.ZONES[id], entry[1] .. " : déjà dans les zones")
  end
end

tests["données: objets"] = function()
  local _, ns = T.load()
  local count = 0
  for id, entry in pairs(ns.ITEMS) do
    count = count + 1
    T.ok(type(id) == "number", tostring(id) .. " : ID numérique attendu")
    CheckEntry(ns, entry[1] or tostring(id), entry)
    if entry.zones then
      T.eq(#entry, 1, entry[1] .. " : biomes et zones à la fois")
      T.ok(#entry.zones > 0, entry[1] .. " : liste de zones vide")
      for _, ref in ipairs(entry.zones) do
        T.ok(type(ref) == "string" or ns.ZONES[ref] or ns.SUBZONES[ref], entry[1] .. " : zone inconnue " .. tostring(ref))
      end
    else
      T.ok(#entry >= 2, entry[1] .. " : aucun biome")
    end
  end
  T.eq(count, 68)
  for _, id in ipairs({ 286978, 286980, 271207, 271214, 286979 }) do
    local entry = ns.ITEMS[id]
    T.ok(entry and entry.set == 4, tostring(id) .. " : pièce de Rotmender's Raiment, effet à 4 pièces")
    T.eq(table.concat(ns.Item(id).list, ","), "WASTELAND,HAUNTED")
  end
  T.eq(ns.ITEMS[286982][2], "MARSH", "Unearthed Barrier : marais")
  T.eq(ns.ITEMS[13966][2], "CITY", "Mark of Tyranny : ville")
  T.eq(ns.ITEMS[274648], nil, "la Rose du désert ne sert qu'en monture")
end

tests["données: objets d'eau et de monture"] = function()
  local _, ns = T.load()
  local seen = {}
  for kind, tbl in pairs({ WATER = ns.WATER_ITEMS, MOUNT = ns.MOUNT_ITEMS }) do
    for id, entry in pairs(tbl) do
      T.ok(type(id) == "number", tostring(id) .. " : ID numérique attendu")
      T.ok(type(entry[1]) == "string", tostring(id) .. " : nom manquant")
      T.ok(not seen[id] and not ns.ITEMS[id], entry[1] .. " : déjà listé ailleurs")
      seen[id] = true
      CheckEntry(ns, entry[1], entry)
      for _, ref in ipairs(entry.zones or {}) do
        T.ok(ns.ZONES[ref] or ns.SUBZONES[ref], entry[1] .. " : zone inconnue " .. tostring(ref))
      end
      T.eq(ns.StateItem(id).kind, kind)
    end
  end
  T.ok(ns.WATER_ITEMS[7052] and ns.MOUNT_ITEMS[11122])
  T.eq(ns.StateItem(274648).list[1], "DESERT")
end

tests["données: types de monstres"] = function()
  local _, ns = T.load("frFR")
  T.eq(#ns.CREATURE_ORDER, 8)
  local ids = {}
  for _, key in ipairs(ns.CREATURE_ORDER) do
    local creature = ns.CREATURES[key]
    T.ok(creature and creature.icon, key .. " : icône manquante")
    T.ok(creature.name and creature.name ~= "CREATURE_" .. key, key .. " : nom manquant")
    T.ok(not ids[creature.typeID], key .. " : typeID en double")
    ids[creature.typeID] = true
  end
  T.eq(ns.CREATURES.UNDEAD.name, "Mort-vivant")
  local count = 0
  for id, shares in pairs(ns.MONSTERS) do
    count = count + 1
    T.ok(ns.ZONES[id] or ns.SUBZONES[id], tostring(id) .. " : lieu inconnu")
    local total, types = 0, 0
    for key, share in pairs(shares) do
      types = types + 1
      T.ok(ns.CREATURES[key], tostring(id) .. " : type inconnu " .. tostring(key))
      T.ok(type(share) == "number" and share >= 0 and share <= 100, tostring(id) .. " : part invalide pour " .. key)
      total = total + share
    end
    T.ok(types > 0, tostring(id) .. " : aucun type")
    T.ok(total >= 97 and total <= 103, tostring(id) .. " : les parts font " .. total .. " %")
  end
  T.eq(count, 84)
  T.eq(ns.MONSTERS[1519], nil, "pas de types dans les capitales")
end

tests["données: raids de Forever"] = function()
  local _, ns = T.load()
  T.eq(ns.ZONES[16871][1], "The Barrow Deeps")
  T.eq(ns.ZONES[16597][1], "Hyjal Summit")
  T.eq(ns.MONSTERS[16871].HUMANOID, 25)
  T.eq(ns.MONSTERS[16597].HUMANOID, 45)
  -- T.eq(ns.MONSTERS[16597].MECHANICAL, nil, "le poulet de combat ne compte pas")
end

tests["données: objets des raids de Forever"] = function()
  local _, ns = T.load()
  local function Biomes(id) return table.concat(ns.Item(id).list, ",") end
  T.eq(Biomes(278656), "SNOWY", "Snowrunners")
  T.eq(Biomes(278920), "MOUNTAIN", "Talusguard Legplates")
  T.eq(Biomes(278450), "HAUNTED", "Phantomspeaker Mask")
  T.eq(Biomes(278250), "MARSH", "Sporebloom Bracers")
  T.eq(Biomes(278253), "WASTELAND", "Fallen Grove Sabatons")
  T.eq(Biomes(278211), "FOREST", "Grovewalker Treads")
  T.ok(ns.WATER_ITEMS[278930], "Stillwater Striders")
  T.ok(ns.WATER_ITEMS[19141], "Luffa")
  T.ok(ns.WATER_ITEMS[276274], "Surfer Shoes")
  T.ok(ns.WATER_ITEMS[259890], "Deep-Sea Waders")
  T.eq(ns.FAMILY_ITEMS[278217][2], "PLANT", "Wyr'raendor")
end

tests["données: lieux aux données provisoires"] = function()
  local _, ns = T.load()
  T.eq(ns.ZONES[16597].provisional, true, "Hyjal Summit")
  T.eq(ns.ZONES[16871].provisional, true, "The Barrow Deeps")
  T.eq(ns.ZONES[2159].provisional, nil, "Onyxia's Lair")
  T.eq(ns.SUBZONES[16587].provisional, nil, "Pics Australs hérite de son raid, sans champ à lui")
end

tests["données: grille des monstres par zone"] = function()
  local _, ns = T.load()
  local count = 0
  for id, grid in pairs(ns.MONSTER_GRID) do
    count = count + 1
    local shares = ns.MONSTERS[id]
    T.ok(shares, tostring(id) .. " : pas de parts pour cette zone")
    for key, data in pairs(grid) do
      T.ok(shares and (shares[key] or 0) > 0, tostring(id) .. " : " .. key .. " absent des parts de la zone")
      T.ok(#data > 0 and #data % 4 == 0, tostring(id) .. " : " .. key .. " mal formé")
      for i = 1, #data - 3, 4 do
        local cell, n = tonumber(data:sub(i, i + 1), 36), tonumber(data:sub(i + 2, i + 3), 36)
        T.ok(cell and cell < 100 and n and n > 0, tostring(id) .. " : " .. key .. " case invalide")
      end
    end
  end
  T.eq(count, 46)
end

tests["données: objets contre les types de monstres"] = function()
  local _, ns = T.load()
  local count = 0
  for id, entry in pairs(ns.MONSTER_ITEMS) do
    count = count + 1
    T.ok(type(id) == "number", tostring(id) .. " : ID numérique attendu")
    T.ok(type(entry[1]) == "string" and entry[1] ~= "", tostring(id) .. " : nom manquant")
    T.ok(#entry >= 2, entry[1] .. " : aucun type")
    for i = 2, #entry do
      T.ok(ns.CREATURES[entry[i]], entry[1] .. " : type inconnu " .. tostring(entry[i]))
    end
    T.ok(not ns.WATER_ITEMS[id] and not ns.MOUNT_ITEMS[id], entry[1] .. " : objet d'eau ou de monture")
  end
  T.eq(count, 184)
  T.eq(table.concat(ns.MonsterTypesOf(23206), ","), "DEMON,UNDEAD", "Mark of the Champion")
  T.eq(table.concat(ns.MonsterTypesOf(280206), ","), "UNDEAD,DEMON", "Abysswalker Greathammer")
  T.eq(ns.MonsterTypesOf(278614)[1], "GIANT", "Strataspike")
  T.eq(ns.MonsterTypesOf(228165)[1], "DRAGONKIN", "Dragonslayer's Javelin")
  T.eq(ns.MonsterTypesOf(17064)[1], "DRAGONKIN", "Shard of the Scale")
  T.eq(ns.MonsterTypesOf(19120), nil)
end

return tests
