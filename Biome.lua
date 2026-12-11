local _, ns = ...

local function Text(v)
  if issecretvalue and issecretvalue(v) then return nil end
  if type(v) == "string" and v ~= "" then return v end
end

local function Key(name)
  if not name then return nil end
  local key = name:lower():gsub("\226\128\153", "'"):gsub("\226\128\152", "'"):gsub("^%s+", ""):gsub("%s+$", "")
  return key
end

local function AreaName(id)
  local get = type(id) == "number" and C_Map and C_Map.GetAreaInfo
  if not get then return nil end
  local ok, name = pcall(get, id)
  if ok then return Text(name) end
end

local function Biomes(entry)
  local set, list = {}, {}
  for i = 2, #entry do set[entry[i]] = true end
  for _, key in ipairs(ns.BIOME_ORDER) do
    if set[key] then list[#list + 1] = key end
  end
  return set, list
end

local zones, subzones, refNames

local function NamesOf(ref, english)
  local names = {}
  local localized = AreaName(ref)
  if localized then names[#names + 1] = localized end
  if english and english ~= localized then names[#names + 1] = english end
  return names
end

local function Index()
  if zones then return end
  zones, subzones, refNames = {}, {}, {}
  for id, entry in pairs(ns.ZONES) do
    local set, list = Biomes(entry)
    refNames[id] = NamesOf(id, entry[1])
    local place = { id = id, name = refNames[id][1], biomes = set, list = list, provisional = entry.provisional == true }
    for _, name in ipairs(refNames[id]) do zones[Key(name)] = place end
  end
  for id, entry in pairs(ns.SUBZONES) do
    local set, list = Biomes(entry)
    refNames[id] = NamesOf(id, entry[1])
    local zone = ns.ZONES[entry.zone]
    local provisional = entry.provisional == true or (zone ~= nil and zone.provisional == true)
    local place = { id = id, name = refNames[id][1], biomes = set, list = list, parent = entry.zone, provisional = provisional }
    for _, name in ipairs(refNames[id]) do
      local key = Key(name)
      subzones[key] = subzones[key] or {}
      table.insert(subzones[key], place)
    end
  end
end

local function RefNames(ref)
  Index()
  if not refNames[ref] then
    refNames[ref] = type(ref) == "string" and { ref } or NamesOf(ref)
  end
  return refNames[ref]
end

local function InParent(place, here)
  if not place.parent then return true end
  for _, name in ipairs(RefNames(place.parent)) do
    local key = Key(name)
    if key == here.zone or key == here.instance then return true end
  end
  return false
end

local function MapInfo(mapID)
  if type(mapID) ~= "number" or (issecretvalue and issecretvalue(mapID)) then return nil end
  local ok, info = pcall(C_Map.GetMapInfo, mapID)
  if ok and type(info) == "table" then return info end
end

local function BestMap()
  if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetMapInfo) then return nil end
  local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
  if ok and type(mapID) == "number" and not (issecretvalue and issecretvalue(mapID)) then return mapID end
end

local function CurrentMap()
  local mapID = BestMap()
  local info = MapInfo(mapID)
  if info then return mapID, Text(info.name) end
end

local function MapPlace(mapID)
  for _ = 1, 6 do
    local info = MapInfo(mapID)
    if not info then return nil end
    local name = Text(info.name)
    local place = name and zones[Key(name)]
    if place then return place end
    mapID = info.parentMapID
  end
end

local zoneMap = {}

function ns.ZoneMapID(zoneID)
  Index()
  local from = BestMap()
  if zoneMap.from == from and zoneMap.zone == zoneID then return zoneMap.result end
  local mapID, result = from, nil
  for _ = 1, 6 do
    local info = MapInfo(mapID)
    if not info then break end
    local name = Text(info.name)
    local place = name and zones[Key(name)]
    if place and place.id == zoneID then
      result = mapID
      break
    end
    mapID = info.parentMapID
  end
  zoneMap.from, zoneMap.zone, zoneMap.result = from, zoneID, result
  return result
end

function ns.PresenceLevel(share)
  if share >= 25 then return 3 end
  if share >= 10 then return 2 end
  return 1
end

local function Compute()
  Index()
  local zone = Text(GetRealZoneText and GetRealZoneText())
  local subzone = Text(GetSubZoneText and GetSubZoneText())
  local instance, instanceID
  if IsInInstance and IsInInstance() and GetInstanceInfo then
    local ok, name, _, _, _, _, _, _, id = pcall(GetInstanceInfo)
    if ok then
      instance = Text(name)
      if not (issecretvalue and issecretvalue(id)) then instanceID = id end
    end
  end

  local here = { zone = Key(zone), subzone = Key(subzone), instance = Key(instance) }
  local place
  for _, candidate in ipairs(here.subzone and subzones[here.subzone] or {}) do
    if InParent(candidate, here) then
      place = candidate
      break
    end
  end
  place = place
    or (instance and here.subzone and zones[here.subzone])
    or (here.instance and zones[here.instance])
    or (here.zone and zones[here.zone])
  local mapID, mapName = CurrentMap()
  place = place or MapPlace(mapID)

  local shares = place and (ns.MONSTERS[place.id] or ns.MONSTERS[place.parent]) or {}
  local monsters, monsterSet, rank = {}, {}, {}
  for i, key in ipairs(ns.CREATURE_ORDER) do
    rank[key] = i
    if shares[key] then
      monsters[#monsters + 1] = key
      monsterSet[key] = ns.PresenceLevel(shares[key])
    end
  end
  table.sort(monsters, function(a, b)
    if shares[a] ~= shares[b] then return shares[a] > shares[b] end
    return rank[a] < rank[b]
  end)

  return {
    zone = zone,
    subzone = subzone,
    instance = instance,
    instanceID = instanceID,
    mapID = mapID,
    mapName = mapName,
    here = here,
    place = place,
    name = place and place.name or subzone or zone or instance,
    biomes = place and place.biomes or {},
    list = place and place.list or {},
    provisional = place ~= nil and place.provisional == true,
    monsters = monsters,
    monsterSet = monsterSet,
    monsterShares = shares,
  }
end

local current
local listeners = {}

function ns.OnPlaceChange(fn)
  listeners[#listeners + 1] = fn
end

function ns.RefreshLocation()
  local previous = current
  current = Compute()
  local changed = not previous
    or previous.place ~= current.place
    or previous.zone ~= current.zone
    or previous.subzone ~= current.subzone
    or previous.instance ~= current.instance
  if changed then
    for _, fn in ipairs(listeners) do fn(current, previous) end
  end
  return current
end

function ns.Location()
  return current or ns.RefreshLocation()
end

for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do
  ns.On(event, function() ns.RefreshLocation() end)
end

function ns.MonsterTypesOf(itemID)
  local entry = ns.MONSTER_ITEMS[itemID]
  if not entry then return nil end
  local types = {}
  for i = 2, #entry do types[#types + 1] = entry[i] end
  return types
end

function ns.StrongHere(itemID, loc)
  local here = {}
  loc = loc or ns.Location()
  for _, key in ipairs(ns.MonsterTypesOf(itemID) or {}) do
    if loc.monsterSet[key] then here[#here + 1] = key end
  end
  return here
end

function ns.FamiliesOf(itemID)
  local entry = ns.FAMILY_ITEMS[itemID]
  if not entry then return nil end
  local families = {}
  for i = 2, #entry do families[#families + 1] = entry[i] end
  return families
end

local familyZones

function ns.FamilyHere(key, loc)
  if not familyZones then
    familyZones = {}
    for family, ids in pairs(ns.FAMILY_ZONES) do
      familyZones[family] = {}
      for _, id in ipairs(ids) do familyZones[family][id] = true end
    end
  end
  loc = loc or ns.Location()
  local place = loc.place
  return place ~= nil and familyZones[key] ~= nil and familyZones[key][place.parent or place.id] == true
end

function ns.FamiliesOfType(typeKey)
  local list = {}
  for _, key in ipairs(ns.FAMILY_ORDER) do
    for _, kind in ipairs(ns.FAMILIES[key].types) do
      if kind == typeKey then list[#list + 1] = key end
    end
  end
  return list
end

function ns.FamiliesAt(loc, typeKey)
  local list = {}
  for _, key in ipairs(typeKey and ns.FamiliesOfType(typeKey) or ns.FAMILY_ORDER) do
    if ns.FamilyHere(key, loc) then list[#list + 1] = key end
  end
  return list
end

function ns.FamiliesHere(itemID, loc)
  local here = {}
  loc = loc or ns.Location()
  for _, key in ipairs(ns.FamiliesOf(itemID) or {}) do
    if ns.FamilyHere(key, loc) then here[#here + 1] = key end
  end
  return here
end

function ns.MonsterShare(itemID, loc, only)
  loc = loc or ns.Location()
  local best
  for _, key in ipairs(ns.StrongHere(itemID, loc)) do
    local share = loc.monsterShares[key]
    local allowed = not only or key == only or (type(only) == "table" and only[key])
    if allowed and (not best or share > best) then best = share end
  end
  return best
end

function ns.CreatureNames(list)
  local names = {}
  for _, key in ipairs(list) do names[#names + 1] = (ns.CREATURES[key] or ns.FAMILIES[key]).name end
  return table.concat(names, ", ")
end

function ns.BiomeNames(list, separator)
  local names = {}
  for _, key in ipairs(list) do names[#names + 1] = ns.BIOMES[key].name end
  return table.concat(names, separator or ", ")
end

local items, stateItems

local function Build(id, entry)
  local set, list = Biomes(entry)
  return { id = id, name = entry[1], biomes = set, list = list, zones = entry.zones, set = entry.set }
end

function ns.Item(itemID)
  if not items then
    items = {}
    for id, entry in pairs(ns.ITEMS) do items[id] = Build(id, entry) end
  end
  return items[itemID]
end

function ns.StateItem(itemID)
  if not stateItems then
    stateItems = {}
    for kind, tbl in pairs({ WATER = ns.WATER_ITEMS, MOUNT = ns.MOUNT_ITEMS, DAY = ns.DAY_ITEMS, NIGHT = ns.NIGHT_ITEMS }) do
      for id, entry in pairs(tbl) do
        local item = Build(id, entry)
        item.kind = kind
        stateItems[id] = item
      end
    end
  end
  return stateItems[itemID]
end

local function Matches(item, loc)
  if item.zones then
    local here = loc.here
    for _, ref in ipairs(item.zones) do
      for _, name in ipairs(RefNames(ref)) do
        local key = Key(name)
        if key == here.zone or key == here.subzone or key == here.instance then return true, name end
      end
    end
    return false
  end
  for _, key in ipairs(item.list) do
    if loc.biomes[key] then return true, ns.BIOMES[key].name end
  end
  return false
end

function ns.StateFits(itemID, loc)
  local item = ns.StateItem(itemID)
  if not item or (not item.zones and #item.list == 0) then return true end
  return (Matches(item, loc or ns.Location()))
end

local function Condition(item)
  local label = ns.STATES[item.kind].name
  if item.zones then
    local names = {}
    for _, ref in ipairs(item.zones) do names[#names + 1] = RefNames(ref)[1] end
    return label .. ", " .. table.concat(names, ", ")
  end
  if #item.list > 0 then return label .. ", " .. ns.BiomeNames(item.list) end
  return label
end

function ns.ActiveFor(itemID, loc)
  loc = loc or ns.Location()
  local item = ns.Item(itemID)
  if item then return Matches(item, loc) end
  item = ns.StateItem(itemID)
  if not item then return nil end
  return (ns.StateOn(item.kind) and ns.StateFits(itemID, loc)) and true or false, Condition(item)
end

function ns.StateOn(kind)
  if kind == "MOUNT" then return ns.Mounted() end
  if kind == "WATER" then return ns.InWater() end
  return kind ~= nil and ns.TimeOfDay() == kind
end
