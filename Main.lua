local _, ns = ...
local L = ns.L

ns.SLASH_ALIASES = { "/biome" }

ns.DEFAULTS.showBiome = true
ns.DEFAULTS.showItems = true
ns.DEFAULTS.showDefaultItems = true
ns.DEFAULTS.showZone = true
ns.DEFAULTS.showSubzone = true
ns.DEFAULTS.displayMode = "SECTIONS"
ns.DEFAULTS.showMonsterTypes = true
ns.DEFAULTS.showPresence = true
ns.DEFAULTS.topMonsterTypes = false
ns.DEFAULTS.showMonsterItems = true
ns.DEFAULTS.showFamilyItems = true
ns.DEFAULTS.minimapButton = true
ns.DEFAULTS.minimapAngle = 225
ns.DEFAULTS.locked = false
ns.DEFAULTS.itemTooltip = false
ns.DEFAULTS.iconSize = 30
ns.DEFAULTS.frameWidth = 220
ns.DEFAULTS.font = "DEFAULT"
ns.DEFAULTS.fontSize = 16
ns.DEFAULTS.scale = 100
ns.DEFAULTS.bgTransparency = 5
ns.DEFAULTS.bgColor = "000000"
ns.DEFAULTS.borderColor = "BF9E59"
ns.DEFAULTS.frameStrata = "MEDIUM"
ns.DEFAULTS.mountNoInstance = true
ns.DEFAULTS.autoEquip = true
ns.DEFAULTS.autoTerrain = true
ns.DEFAULTS.gridShowMissing = true
ns.DEFAULTS.autoMount = true
ns.DEFAULTS.autoWater = false
ns.DEFAULTS.ignoreWater = false
ns.DEFAULTS.waterDelay = 1.5
ns.DEFAULTS.reportUnknown = false
ns.DEFAULTS.unknownPlaces = {}
ns.DEFAULTS.autoZone = false
ns.DEFAULTS.zoneList = {}
ns.DEFAULTS.waterList = {}
ns.DEFAULTS.mountList = {}
ns.DEFAULTS.clickMode = "MENU"
ns.DEFAULTS.characters = {}
ns.DEFAULTS.bannerPos = { "TOPRIGHT", "TOPRIGHT", -230, -12 }
ns.DEFAULTS.sets = {}
for _, key in ipairs(ns.BIOME_ORDER) do ns.DEFAULTS.sets[key] = {} end
for _, key in ipairs(ns.CREATURE_ORDER) do ns.DEFAULTS.sets[key] = {} end
for _, key in ipairs(ns.FAMILY_ORDER) do ns.DEFAULTS.sets[key] = {} end
ns.DEFAULTS.autoEnemy = false

ns.Migrate(function(db)
  db.greetOnLogin = nil
  db.names = nil
  db.itemsPos = nil
  db.frameHeight = nil
  db.defaultAlways = nil
  db.tooltip = nil
  if ns.OLD_FONT_KEYS[db.font] then db.font = ns.OLD_FONT_KEYS[db.font] end
  if type(db.sets) == "table" then db.sets.DEFAULT = nil end
end)

local DISPLAY_MODES = { SECTIONS = true, COMPACT = true, DETAILED = true }

ns.Migrate(function(db)
  if db.displayMode == nil and (db.itemNames ~= nil or db.showBiomeNames ~= nil) then
    db.displayMode = (db.itemNames or db.showBiomeNames) and "DETAILED" or "COMPACT"
  end
  if not DISPLAY_MODES[db.displayMode] then db.displayMode = nil end
  db.itemNames, db.showBiomeNames, db.showFamilies = nil, nil, nil
end)

ns.Migrate(function(db)
  if type(db.sets) ~= "table" then return end
  for field, known in pairs({ mountList = ns.MOUNT_ITEMS, waterList = ns.WATER_ITEMS }) do
    for _, list in pairs(db.sets) do
      for i = #list, 1, -1 do
        local id = list[i]
        if known[id] then
          table.remove(list, i)
          db[field] = db[field] or {}
          local listed = false
          for _, entry in ipairs(db[field]) do listed = listed or entry == id end
          if not listed then table.insert(db[field], id) end
        end
      end
    end
  end
end)

ns.Migrate(function(db)
  if type(db.characters) ~= "table" then return end
  for _, char in pairs(db.characters) do
    for _, spec in pairs(type(char) == "table" and type(char.specs) == "table" and char.specs or {}) do
      if type(spec) == "table" then
        if spec.set == ":saved:" then spec.set = nil end
        spec.saved = nil
      end
    end
  end
end)

function ns.DefaultCommand() ns.ToggleOptions() end

ns.RegisterCommand("where", function()
  local loc = ns.RefreshLocation()
  ns.Print(L.WHERE_ZONE, loc.zone or "-")
  if loc.subzone then ns.Print(L.WHERE_SUBZONE, loc.subzone) end
  if loc.instance then ns.Print(L.WHERE_INSTANCE, loc.instance, loc.instanceID or "?") end
  if loc.mapID then ns.Print(L.WHERE_MAP, (loc.mapName or "?") .. " (" .. loc.mapID .. ")") end
  if loc.place then
    ns.Print(L.WHERE_BIOMES, loc.place.name, ns.BiomeNames(loc.list))
  else
    ns.Print(L.UNKNOWN_BIOME)
  end
  if #loc.monsters > 0 then ns.Print(L.WHERE_MONSTERS, ns.CreatureNames(loc.monsters)) end
  local view = ns.MonsterView(loc)
  if view.nearby then
    local near = {}
    for _, key in ipairs(view.monsters) do
      if view.monsterSet[key] > 0 then near[#near + 1] = key end
    end
    ns.Print(L.WHERE_NEARBY, ns.CreatureNames(near))
  end
end, L.HELP_WHERE)

ns.RegisterCommand("equip", function() ns.EquipSets(true) end, L.HELP_EQUIP)
