local _, ns = ...
local L = ns.L

ns.SLASH_ALIASES = { "/biome" }

for _, key in ipairs(ns.BIOME_ORDER) do ns.DEFAULTS.sets[key] = {} end
for _, key in ipairs(ns.CREATURE_ORDER) do ns.DEFAULTS.sets[key] = {} end
for _, key in ipairs(ns.FAMILY_ORDER) do ns.DEFAULTS.sets[key] = {} end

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

local DISPLAY_MODES = {
  SECTIONS = { "WINDOW", "ALL", false },
  DETAILED = { "WINDOW", "ALL", true },
  COMPACT = { "WINDOW", "CHANGES", false },
  HORIZONTAL = { "HORIZONTAL", "CHANGES", false },
  VERTICAL = { "VERTICAL", "CHANGES", false },
}
local LAYOUTS = { WINDOW = true, HORIZONTAL = true, DOUBLE = true, VERTICAL = true }
local ITEM_VIEWS = { CHANGES = true, ALL = true }
local GROWTH = {
  growX = { AUTO = true, RIGHT = true, LEFT = true, CENTER = true },
  growY = { AUTO = true, DOWN = true, UP = true, CENTER = true },
  readingOrder = { AUTO = true, NORMAL = true, REVERSED = true },
  buttonsSide = { AUTO = true, ABOVE = true, BELOW = true },
}

ns.Migrate(function(db)
  if db.displayMode == nil and (db.itemNames ~= nil or db.showBiomeNames ~= nil) then
    db.displayMode = (db.itemNames or db.showBiomeNames) and "DETAILED" or "COMPACT"
  end
  local old = DISPLAY_MODES[db.displayMode]
  if old and db.layout == nil then db.layout, db.itemView, db.showNames = old[1], old[2], old[3] end
  if db.showPlace == nil and db.showZone == false and db.showSubzone == false then db.showPlace = false end
  if not LAYOUTS[db.layout] then db.layout = nil end
  if not ITEM_VIEWS[db.itemView] then db.itemView = nil end
  for key, known in pairs(GROWTH) do
    if not known[db[key]] then db[key] = nil end
  end
  db.displayMode, db.showZone, db.showSubzone = nil, nil, nil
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
    if loc.provisional then ns.Print(L.PROVISIONAL_TIP, (ns.PlaceLines(loc))) end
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

ns.RegisterCommand("swap", function() ns.EquipSuggestions() end, L.HELP_SWAP)

_G["BINDING_HEADER_BIOMEINFO"] = ns.title
_G["BINDING_NAME_BIOMEINFO_SWAP"] = L.BINDING_SWAP
_G["BINDING_NAME_BIOMEINFO_EQUIP"] = L.BINDING_EQUIP
_G["BINDING_NAME_BIOMEINFO_AUTO"] = L.BINDING_AUTO
_G["BINDING_NAME_BIOMEINFO_TOGGLE"] = L.BINDING_TOGGLE

ns.RegisterCommand("auto", function()
  ns.SetAutoEquip(not ns.db.autoEquip)
  ns.Print(ns.db.autoEquip and L.AUTO_NOW_ON or L.AUTO_NOW_OFF)
end, L.HELP_AUTO)

ns.RegisterCommand("lock", function()
  ns.db.locked = not ns.db.locked
  ns.RefreshUI()
  ns.RefreshOptions()
  ns.Print(ns.db.locked and L.WINDOW_LOCKED or L.WINDOW_UNLOCKED)
end, L.HELP_LOCK)

local function ShowWindow(on)
  ns.db.showBiome = on
  ns.RefreshUI()
  ns.RefreshOptions()
  if not on then
    ns.Print(L.WINDOW_HIDDEN)
  elseif ns.WindowConcealed() then
    ns.Print(L.WINDOW_CONCEALED)
  else
    ns.Print(L.WINDOW_SHOWN)
  end
end

ns.RegisterCommand("show", function() ShowWindow(true) end, L.HELP_SHOW)
ns.RegisterCommand("hide", function() ShowWindow(false) end, L.HELP_HIDE)
ns.RegisterCommand("toggle", function() ShowWindow(not ns.db.showBiome) end, L.HELP_TOGGLE)

ns.RegisterCommand("reset", function()
  ns.ResetWindowPosition()
  ns.Print(L.WINDOW_RESET)
end, L.HELP_RESET)
