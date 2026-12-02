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
  local icons = { ns.UNKNOWN_ICON, ns.AUTO_EQUIP_ICON, ns.LOGO_ICON }
  for _, key in ipairs(ns.BIOME_ORDER) do icons[#icons + 1] = ns.BIOMES[key].icon end
  for _, icon in ipairs(icons) do
    local file = icon:match("\\Media\\(.+)$")
    T.ok(file, icon .. " : pas dans Media")
    local f = io.open("Media/" .. file .. ".tga", "rb")
    T.ok(f, "Media/" .. file .. ".tga introuvable")
    f:close()
  end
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
  T.eq(count, 45)
end

return tests
