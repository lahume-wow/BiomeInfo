local _, ns = ...
local L = ns.L

local function Plain(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end

local function Call(fn, ...)
  if not fn then return nil end
  local ok, a, b, c, d, e, f, g, h, i, j = pcall(fn, ...)
  if ok then return a, b, c, d, e, f, g, h, i, j end
end

function ns.IsDead()
  return Plain(Call(UnitIsDeadOrGhost, "player")) == true
end

local function Casting()
  return Plain(Call(UnitCastingInfo, "player")) ~= nil or Plain(Call(UnitChannelInfo, "player")) ~= nil
end

function ns.ScanItems()
  local found = {}
  for slot = 1, 19 do
    local id = Plain(Call(GetInventoryItemID, "player", slot))
    if id then found[#found + 1] = { id = id, equipped = slot } end
  end
  local numSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
  local itemID = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
  for bag = 0, NUM_BAG_SLOTS or 4 do
    for slot = 1, Plain(Call(numSlots, bag)) or 0 do
      local id = Plain(Call(itemID, bag, slot))
      if id then found[#found + 1] = { id = id, bag = bag, slot = slot } end
    end
  end
  return found
end

function ns.WornItem(slot)
  return Plain(Call(GetInventoryItemID, "player", slot))
end

function ns.ItemCooldown(item)
  local start, duration, enable
  if item.equipped then
    start, duration, enable = Call(GetInventoryItemCooldown, "player", item.equipped)
  elseif item.bag then
    start, duration, enable = Call(C_Container and C_Container.GetContainerItemCooldown, item.bag, item.slot)
  end
  if start == nil then
    start, duration, enable = Call((C_Item and C_Item.GetItemCooldown) or GetItemCooldown, item.id)
  end
  start, duration, enable = Plain(start), Plain(duration), Plain(enable)
  if type(start) ~= "number" or type(duration) ~= "number" or start <= 0 or duration <= 1.5 then return nil end
  if enable == 0 or enable == false then return nil end
  return start, duration
end

function ns.ItemDisplay(id)
  local name, _, quality, _, _, _, _, _, _, icon = Call((C_Item and C_Item.GetItemInfo) or GetItemInfo, id)
  name, quality, icon = Plain(name), Plain(quality), Plain(icon)
  if not name then
    if type(id) == "number" then
      ns.namesPending = true
      Call(C_Item and C_Item.RequestLoadItemDataByID, id)
      local item = ns.Item(id) or ns.StateItem(id)
      name = item and item.name or ("#" .. id)
    else
      name = tostring(id)
    end
  end
  if not icon then
    icon = Plain(Call((C_Item and C_Item.GetItemIconByID) or GetItemIcon, id))
  end
  local hex = quality and select(4, Call((C_Item and C_Item.GetItemQualityColor) or GetItemQualityColor, quality))
  return name, icon or ns.MISSING_ITEM_ICON, hex and ("|c" .. hex .. name .. "|r") or name
end

local function InCombat()
  return InCombatLockdown and InCombatLockdown() and true or false
end

function ns.EquipItem(id, slot)
  if InCombat() then
    ns.Print(L.NOT_IN_COMBAT)
    return false
  end
  if ns.IsDead() then
    ns.Print(L.NOT_WHILE_DEAD)
    return false
  end
  local equip = (C_Item and C_Item.EquipItemByName) or EquipItemByName
  if not equip then return false end
  return (pcall(equip, id, slot))
end

local SLOTS = {
  INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 },
  INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
  INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 },
  INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 },
  INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 },
  INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 },
  INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 }, INVTYPE_TABARD = { 19 },
}

local GROUPS = { { 11, 12, "RING" }, { 13, 14, "TRINKET" } }
local PAIRED = { INVTYPE_FINGER = true, INVTYPE_TRINKET = true }

local equipLocs = {}

local function EquipLoc(id)
  local known = equipLocs[id]
  if known ~= nil then return known or nil end
  local _, _, _, loc = Call((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, id)
  loc = Plain(loc)
  if type(id) == "number" and type(loc) == "string" then equipLocs[id] = loc ~= "" and loc or false end
  return loc
end

function ns.ItemSlots(id)
  local equipLoc = EquipLoc(id)
  return equipLoc and SLOTS[equipLoc]
end

function ns.PairedSlots(id)
  local equipLoc = EquipLoc(id)
  if equipLoc and PAIRED[equipLoc] then return SLOTS[equipLoc] end
end

function ns.Character()
  local name = Plain(Call(UnitName, "player"))
  local realm = Plain(Call(GetRealmName))
  local key = tostring(name or "?") .. "-" .. tostring(realm or "")
  local char = ns.db.characters[key] or {}
  ns.db.characters[key] = char
  char.specs = char.specs or {}
  for i = 1, 2 do char.specs[i] = char.specs[i] or {} end
  return char
end

function ns.ActiveSpec()
  local S = C_SpecializationInfo
  local spec = tonumber(Plain(Call(S and S.GetActiveSpecGroup)) or Plain(Call(GetActiveTalentGroup)))
  if spec == 2 then return 2 end
  return 1
end

function ns.EquipmentSets()
  local E = C_EquipmentSet
  local sets = {}
  local ids = Call(E and E.GetEquipmentSetIDs)
  if type(ids) ~= "table" then return sets end
  for _, id in pairs(ids) do
    id = Plain(id)
    local name, icon = Call(E.GetEquipmentSetInfo, id)
    name = Plain(name)
    if type(name) == "string" and name ~= "" then
      sets[#sets + 1] = { id = id, name = name, icon = Plain(icon) }
    end
  end
  table.sort(sets, function(a, b) return a.name:lower() < b.name:lower() end)
  return sets
end

local function Copy(gear)
  if type(gear) ~= "table" or next(gear) == nil then return nil end
  local copy = {}
  for slot, id in pairs(gear) do copy[slot] = id end
  return copy
end

function ns.DefaultGear(spec)
  local name = ns.Character().specs[spec or ns.ActiveSpec()].set
  if not name then return nil end
  local setID
  for _, set in ipairs(ns.EquipmentSets()) do
    if set.name == name then setID = set.id end
  end
  if not setID then return nil end
  local items = Call(C_EquipmentSet.GetItemIDs, setID)
  if type(items) ~= "table" then return nil end
  local ignored = Call(C_EquipmentSet.GetIgnoredSlots, setID)
  local gear = {}
  for slot, id in pairs(items) do
    slot, id = Plain(slot), Plain(id)
    local skip = type(ignored) == "table" and Plain(ignored[slot])
    if type(slot) == "number" and type(id) == "number" and id > 1 and not skip then gear[slot] = id end
  end
  return gear
end

local function GroupSlots(kind)
  if kind == "RING" then return 11, 12 end
  return 13, 14
end

function ns.KeptItem(spec, kind)
  spec = spec or ns.ActiveSpec()
  local gear = ns.DefaultGear(spec)
  if not gear then return nil end
  local a, b = GroupSlots(kind)
  local keep = ns.Character().specs[spec].keep
  local id = keep and keep[kind]
  if id and (gear[a] == id or gear[b] == id) then return id end
  return gear[a] or gear[b]
end

function ns.SetNameFor(spec)
  return "Biome Ahead " .. spec
end

function ns.SaveCurrentGear(spec)
  local E = C_EquipmentSet
  if not (E and E.CreateEquipmentSet and E.SaveEquipmentSet and E.GetEquipmentSetID) then return nil end
  if InCombatLockdown and InCombatLockdown() then
    ns.Print(L.NOT_IN_COMBAT)
    return nil
  end
  local name = ns.SetNameFor(spec)
  local icon = Plain(Call(GetInventoryItemTexture, "player", 16)) or Plain(Call(GetInventoryItemTexture, "player", 5))
  local id = Plain(Call(E.GetEquipmentSetID, name))
  if id then
    Call(E.SaveEquipmentSet, id, icon)
  else
    Call(E.CreateEquipmentSet, name, icon)
    id = Plain(Call(E.GetEquipmentSetID, name))
  end
  if not id then return nil end
  ns.Character().specs[spec].set = name
  ns.Log(L.SET_LINKED, name, spec)
  return name
end

local newSet, afterPopup, hooked

local function ClaimNewSet()
  if not newSet then return end
  for _, set in ipairs(ns.EquipmentSets()) do
    if not newSet.known[set.id] then
      local spec = newSet.spec
      newSet = nil
      ns.Character().specs[spec].set = set.name
      ns.Log(L.SET_LINKED, set.name, spec)
      return
    end
  end
end

local function PopupHidden()
  ClaimNewSet()
  local waiting, done = newSet, afterPopup
  afterPopup = nil
  if waiting and C_Timer then
    C_Timer.After(5, function()
      if newSet == waiting then newSet = nil end
    end)
  else
    newSet = nil
  end
  if done then done() end
end

function ns.NewEquipmentSet(spec, onClose)
  if InCombatLockdown and InCombatLockdown() then
    ns.Print(L.NOT_IN_COMBAT)
    return false
  end
  local popup, modes = GearManagerPopupFrame, IconSelectorPopupFrameModes
  if not (type(popup) == "table" and popup.Show and type(modes) == "table" and modes.New) then
    ns.SaveCurrentGear(spec)
    return false
  end
  if not hooked then
    popup:HookScript("OnHide", PopupHidden)
    hooked = true
  end
  if popup:IsShown() then popup:Hide() end
  local known = {}
  for _, set in ipairs(ns.EquipmentSets()) do known[set.id] = true end
  newSet, afterPopup = { spec = spec, known = known }, onClose
  if not (PaperDollFrame and PaperDollFrame:IsVisible()) then Call(ToggleCharacter, "PaperDollFrame") end
  if PaperDollSidebarTab3 then Call(PaperDollSidebarTab3.Click, PaperDollSidebarTab3) end
  local pane = PaperDollFrame and PaperDollFrame.EquipmentManagerPane
  if type(pane) == "table" then pane.selectedSetID = nil end
  Call(PaperDollFrame_ClearIgnoredSlots)
  popup.mode = modes.New
  popup:Show()
  return true
end

function ns.SetKeptItem(spec, kind, id)
  local settings = ns.Character().specs[spec]
  settings.keep = settings.keep or {}
  settings.keep[kind] = id
end

local LISTS = { ZONE = "zoneList", WATER = "waterList", MOUNT = "mountList", DAY = "dayList", NIGHT = "nightList" }
local PRIORITY = { "MOUNT", "WATER", "ZONE", "ENEMY", "TIME", "TERRAIN" }

function ns.Priority()
  local order, seen, known = {}, {}, {}
  for _, key in ipairs(PRIORITY) do known[key] = true end
  local saved = type(ns.db.priority) == "table" and ns.db.priority or {}
  for _, key in ipairs(saved) do
    if known[key] and not seen[key] then
      order[#order + 1] = key
      seen[key] = true
    end
  end
  for i, key in ipairs(PRIORITY) do
    if not seen[key] then
      local at = 1
      for k, existing in ipairs(order) do
        if existing == PRIORITY[i - 1] then at = k + 1 end
      end
      table.insert(order, at, key)
      seen[key] = true
    end
  end
  return order
end

function ns.MovePriority(key, step)
  local order = ns.Priority()
  for i, existing in ipairs(order) do
    if existing == key then
      local j = i + step
      if j < 1 or j > #order then return false end
      order[i], order[j] = order[j], order[i]
      ns.db.priority = order
      return true
    end
  end
  return false
end

function ns.ListFor(key)
  local field = LISTS[key]
  if field then return ns.db[field] end
  return ns.db.sets[key]
end

local function InList(list, id)
  for _, entry in ipairs(list or {}) do
    if entry == id then return true end
  end
  return false
end

local function Listed(id)
  for _, list in pairs(ns.db.sets) do
    if InList(list, id) then return true end
  end
  for _, field in pairs(LISTS) do
    if InList(ns.db[field], id) then return true end
  end
  return false
end

function ns.ListedEntries()
  local ids, names = {}, {}
  local function Add(list)
    for _, entry in ipairs(list or {}) do
      if type(entry) == "string" then names[entry:lower()] = true else ids[entry] = true end
    end
  end
  for _, list in pairs(ns.db.sets) do Add(list) end
  for _, field in pairs(LISTS) do Add(ns.db[field]) end
  return ids, names
end

local function Managed(id)
  return ns.Item(id) ~= nil or Listed(id)
end

local function InStateLists(id)
  return InList(ns.db.mountList, id) or InList(ns.db.waterList, id) or InList(ns.db.dayList, id)
    or InList(ns.db.nightList, id)
end

local function Wanted(id, loc)
  if ns.ActiveFor(id, loc) == true then return true end
  if not ns.StateFits(id, loc) then return false end
  if ns.Mounted() and InList(ns.db.mountList, id) then return true end
  if ns.InWater() and InList(ns.db.waterList, id) then return true end
  local period = ns.TimeOfDay()
  if period and InList(ns.ListFor(period), id) then return true end
  for _, key in ipairs(loc.monsters or {}) do
    if InList(ns.db.sets[key], id) then return true end
  end
  for _, key in ipairs(ns.FamiliesAt(loc)) do
    if InList(ns.db.sets[key], id) then return true end
  end
  return false
end

local function Fitting(list, loc)
  local here = {}
  for _, entry in ipairs(list) do
    if ns.StateFits(entry, loc) then here[#here + 1] = entry end
  end
  return here
end

local function InDungeon()
  if not IsInInstance then return false end
  local ok, inside, kind = pcall(IsInInstance)
  return ok and inside and (kind == "party" or kind == "raid") or false
end

function ns.MountAuto()
  return ns.db.autoMount and not (ns.db.mountNoInstance and InDungeon()) or false
end

function ns.InList(key, id)
  local name
  for _, entry in ipairs(ns.ListFor(key) or {}) do
    if entry == id then return true end
    if type(entry) == "string" then
      name = name or ns.ItemDisplay(id):lower()
      if name == entry:lower() then return true end
    end
  end
  return false
end

local function OverrideOf(entry)
  if type(entry) == "table" then return entry.id, entry.kind end
  return entry, "MONSTER"
end

local function Holds(id, kind, loc)
  if ns.STATES[kind] then return ns.StateOn(kind) and ns.StateFits(id, loc) end
  if #ns.StrongHere(id, loc) > 0 or #ns.FamiliesHere(id, loc) > 0 then return true end
  for _, key in ipairs(loc.monsters or {}) do
    if InList(ns.db.sets[key], id) then return true end
  end
  return false
end

local function Matches(entry, found)
  if type(entry) == "number" then return found.id == entry end
  found.name = found.name or ns.ItemDisplay(found.id)
  return found.name:lower() == tostring(entry):lower()
end

function ns.EquipPlan(loc, manual)
  loc = loc or ns.Location()
  local owned = ns.ScanItems()
  local target, used, worn = {}, {}, {}
  for _, found in ipairs(owned) do
    if found.equipped then worn[found.equipped] = found.id end
  end
  local gear = ns.DefaultGear()
  local kept = {}
  if gear then
    kept.RING, kept.TRINKET = ns.KeptItem(nil, "RING"), ns.KeptItem(nil, "TRINKET")
  else
    gear = Copy(ns.Character().previous)
  end

  local released = {}
  for slot, entry in pairs(ns.Character().override or {}) do
    local id, kind = OverrideOf(entry)
    if worn[slot] == id then
      if Holds(id, kind, loc) then
        for _, found in ipairs(owned) do
          if found.equipped == slot then
            found.slots = ns.ItemSlots(id) or { slot }
            found.override = true
            target[slot] = found
            used[found] = true
            if EquipLoc(id) == "INVTYPE_2HWEAPON" and target[17] == nil then target[17] = false end
          end
        end
      else
        released[slot] = true
      end
    end
  end

  local function Leaving(slot)
    if released[slot] then return true end
    local id = worn[slot]
    return id ~= nil and Managed(id) and not Wanted(id, loc)
  end

  local function Score(slot)
    local id = worn[slot]
    if not id then return 1 end
    if Leaving(slot) then return 0 end
    if Managed(id) then return 3 end
    if id == kept.RING or id == kept.TRINKET then return 2 end
    return 1
  end

  local function Find(entry)
    local best
    for _, found in ipairs(owned) do
      if not used[found] and Matches(entry, found) then
        if found.equipped then return found end
        best = best or found
      end
    end
    return best
  end

  local function Assign(entries)
    for _, entry in ipairs(entries or {}) do
      local found = Find(entry)
      local equipLoc = found and EquipLoc(found.id)
      local slots = equipLoc and SLOTS[equipLoc]
      if slots then
        local slot
        for _, s in ipairs(slots) do
          if s == found.equipped and target[s] == nil then slot = s end
        end
        if not slot then
          for _, s in ipairs(slots) do
            if target[s] == nil and (not slot or Score(s) < Score(slot)) then slot = s end
          end
        end
        local twoHand = equipLoc == "INVTYPE_2HWEAPON"
        if slot and not (twoHand and target[17] ~= nil) then
          found.slots = slots
          target[slot] = found
          used[found] = true
          if twoHand then target[17] = false end
        end
      end
    end
  end

  local function Fits(found, a, b)
    local fitsA, fitsB = false, false
    for _, s in ipairs(found.slots) do
      if s == a then fitsA = true end
      if s == b then fitsB = true end
    end
    return fitsA and fitsB
  end

  local function KeepInPlace(a, b)
    local x, y = target[a], target[b]
    if not (x and y) or not (Fits(x, a, b) and Fits(y, a, b)) then return end
    if x.equipped == b or y.equipped == a then
      target[a], target[b] = y, x
    end
  end

  local function Take(id, slot)
    local found = Find(id)
    if not found then return false end
    found.slots = ns.ItemSlots(found.id) or { slot }
    target[slot] = found
    used[found] = true
    return true
  end

  local function Free(slot)
    return target[slot] == nil and (worn[slot] == nil or Leaving(slot))
  end

  local function Restore()
    for _, group in ipairs(GROUPS) do
      local a, b, kind = group[1], group[2], group[3]
      local involved = target[a] or target[b] or Leaving(a) or Leaving(b)
      local free = {}
      if involved and Free(a) then free[#free + 1] = a end
      if involved and Free(b) then free[#free + 1] = b end
      local candidates = { gear[a], gear[b] }
      if target[a] or target[b] then
        local k = kept[kind]
        candidates = { k, gear[a] ~= k and gear[a] or gear[b] }
      end
      local wanted = {}
      for i = 1, 2 do
        local id = candidates[i]
        local stays = false
        for _, s in ipairs({ a, b }) do
          if worn[s] == id and not Free(s) and (target[s] == nil or target[s].id == id) then stays = true end
        end
        if id and not stays and id ~= wanted[1] then wanted[#wanted + 1] = id end
      end
      for _, id in ipairs(wanted) do
        local slot
        for _, s in ipairs(free) do
          if target[s] == nil and (not slot or gear[s] == id) then slot = s end
        end
        if slot then Take(id, slot) end
      end
    end

    local restored = {}
    for slot, id in pairs(gear) do
      if (slot < 11 or slot > 14) and target[slot] == nil and Leaving(slot) then
        restored[slot] = Take(id, slot)
      end
    end
    if restored[16] and gear[17] and target[17] == nil and worn[17] == nil then Take(gear[17], 17) end
  end

  local function Back()
    for slot, id in pairs(ns.Character().before or {}) do
      local current = worn[slot]
      local stale = Managed(id) and not Wanted(id, loc)
      local away = released[slot] or (current and InStateLists(current) and Leaving(slot))
      if target[slot] == nil and current and away and not stale and Take(id, slot) then
        target[slot].back = true
      end
    end
  end

  local steps = {
    MOUNT = function()
      if ns.Mounted() and (manual or ns.MountAuto()) then Assign(Fitting(ns.db.mountList, loc)) end
    end,
    WATER = function()
      if ns.InWater() and (manual or ns.db.autoWater) then Assign(Fitting(ns.db.waterList, loc)) end
    end,
    ZONE = function()
      if not (manual or ns.db.autoZone) then return end
      local here = {}
      for _, entry in ipairs(ns.db.zoneList) do
        if ns.ActiveFor(entry, loc) == true then here[#here + 1] = entry end
      end
      Assign(here)
    end,
    ENEMY = function()
      if not (manual or ns.db.autoEnemy) then return end
      for _, key in ipairs(ns.FamiliesAt(loc)) do Assign(ns.db.sets[key]) end
      for _, key in ipairs(loc.monsters or {}) do Assign(ns.db.sets[key]) end
    end,
    TIME = function()
      local period = ns.TimeOfDay()
      if period and (manual or ns.db.autoTime) then Assign(Fitting(ns.ListFor(period), loc)) end
    end,
    TERRAIN = function()
      if not (manual or ns.db.autoTerrain) then return end
      for _, key in ipairs(loc.list) do Assign(ns.db.sets[key]) end
    end,
  }
  for _, key in ipairs(ns.Priority()) do steps[key]() end
  KeepInPlace(11, 12)
  KeepInPlace(13, 14)
  KeepInPlace(16, 17)
  Back()
  if gear then Restore() end
  return target
end

local function SameEntry(a, b)
  if type(a) == "string" and type(b) == "string" then return a:lower() == b:lower() end
  return a == b
end

function ns.SetIndex(key, entry)
  for i, existing in ipairs(ns.ListFor(key) or {}) do
    if SameEntry(existing, entry) then return i end
  end
end

function ns.ToggleSetEntry(key, entry)
  local set = ns.ListFor(key)
  local index = ns.SetIndex(key, entry)
  if index then
    table.remove(set, index)
  else
    set[#set + 1] = entry
  end
end

function ns.SetCandidates(key, includeMissing)
  local scan = ns.ScanItems()
  local ownedIDs, ownedNames = {}, {}
  for _, found in ipairs(scan) do
    if not ownedIDs[found.id] then
      ownedIDs[found.id] = true
      ownedNames[ns.ItemDisplay(found.id):lower()] = true
    end
  end

  local candidates, seen = {}, {}
  local function Add(entry)
    local seenKey = type(entry) == "string" and entry:lower() or entry
    if seen[seenKey] then return end
    seen[seenKey] = true
    local c = { id = entry }
    c.name, c.icon = ns.ItemDisplay(entry)
    if type(entry) == "number" then
      c.owned = ownedIDs[entry] == true
    else
      c.owned = ownedNames[entry:lower()] == true
    end
    candidates[#candidates + 1] = c
  end

  local stateItems = ({ WATER = ns.WATER_ITEMS, MOUNT = ns.MOUNT_ITEMS, DAY = ns.DAY_ITEMS, NIGHT = ns.NIGHT_ITEMS })[key]
  local state = stateItems ~= nil
  if state then
    for id in pairs(stateItems) do
      if includeMissing or ownedIDs[id] then Add(id) end
    end
  elseif ns.CREATURES[key] or ns.FAMILIES[key] then
    for id in pairs(ns.CREATURES[key] and ns.MONSTER_ITEMS or {}) do
      local against = false
      for _, kind in ipairs(ns.MonsterTypesOf(id)) do against = against or kind == key end
      if against and (includeMissing or ownedIDs[id]) then Add(id) end
    end
    for id in pairs(ns.FAMILY_ITEMS) do
      local against = false
      for _, family in ipairs(ns.FamiliesOf(id)) do
        if family == key then against = true end
        for _, kind in ipairs(ns.FAMILIES[family].types) do against = against or kind == key end
      end
      if against and (includeMissing or ownedIDs[id]) then Add(id) end
    end
  else
    for id in pairs(ns.ITEMS) do
      local item = ns.Item(id)
      local fits = key == "ZONE" and item.zones ~= nil or key ~= "ZONE" and item.biomes[key]
      if fits and (includeMissing or ownedIDs[id]) then Add(id) end
    end
  end
  for _, entry in ipairs(ns.ListFor(key) or {}) do Add(entry) end

  for _, c in ipairs(candidates) do
    local item = ns.StateItem(c.id)
    c.known = not state or (item ~= nil and item.kind == key)
  end
  table.sort(candidates, function(a, b)
    if a.known ~= b.known then return a.known end
    if a.owned ~= b.owned then return a.owned end
    if a.name ~= b.name then return a.name < b.name end
    return tostring(a.id) < tostring(b.id)
  end)
  return candidates
end

local pending

function ns.IsAddonItem(id)
  return ns.Item(id) ~= nil or ns.StateItem(id) ~= nil or ns.MONSTER_ITEMS[id] ~= nil or ns.FAMILY_ITEMS[id] ~= nil
    or Listed(id)
end

local function NotePrevious(slot, current)
  if not current or ns.IsAddonItem(current) then return end
  local char = ns.Character()
  char.previous = char.previous or {}
  char.previous[slot] = current
end

local function Remember(target)
  local char = ns.Character()
  char.before = char.before or {}
  char.override = char.override or {}
  for slot = 1, 19 do
    local found, current = target[slot], ns.WornItem(slot)
    if found and current ~= found.id then NotePrevious(slot, current) end
    if found == false then NotePrevious(slot, current) end
  end
  for slot in pairs(char.override) do
    local found = target[slot]
    if not (found and found.override) then
      char.override[slot] = nil
      if char.before[slot] == ns.WornItem(slot) then char.before[slot] = nil end
    end
  end
  for slot = 1, 19 do
    local found = target[slot]
    if found and not found.override then
      local current = ns.WornItem(slot)
      if found.back or not InStateLists(found.id) then
        char.before[slot] = nil
      elseif current and current ~= found.id and not InStateLists(current) and char.before[slot] == nil then
        char.before[slot] = current
      end
    end
  end
end

local queue = {}

local function Blocked(slot)
  if ns.IsDead() then return "DEAD" end
  if Casting() then return "CAST" end
  if InCombat() then return "COMBAT" end
end

local function Label(id)
  local _, _, label = ns.ItemDisplay(id)
  return label
end

local function Notify(text)
  if ns.Notice then ns.Notice(text) end
end

function ns.QueuedSlot(id)
  for slot, entry in pairs(queue) do
    if entry.id == id then return slot end
  end
end

local function Enqueue(slot, entry, reason)
  local queued = ns.QueuedSlot(entry.id)
  if queued then
    queue[queued] = nil
    Notify(L.QUEUE_CANCELLED:format(Label(entry.id)))
  else
    queue[slot] = entry
    if reason == "DEAD" then
      Notify(L.QUEUED_AFTER_DEATH:format(Label(entry.id)))
    elseif reason == "COMBAT" then
      Notify(L.QUEUED_AFTER_COMBAT:format(Label(entry.id)))
    end
  end
  if ns.RefreshUI then ns.RefreshUI() end
end

function ns.EquipFromWindow(item, slot, kind)
  slot = slot or (ns.ItemSlots(item.id) or {})[1]
  if not slot then
    ns.EquipItem(item.id)
    return
  end
  if item.equipped == slot then return end
  local blocked = Blocked(slot)
  if blocked then return Enqueue(slot, { id = item.id, kind = kind }, blocked) end
  queue[slot] = nil
  local char = ns.Character()
  char.previous = char.previous or {}
  local saved = { [slot] = char.previous[slot], [17] = char.previous[17] }
  local current = ns.WornItem(slot)
  NotePrevious(slot, current)
  if EquipLoc(item.id) == "INVTYPE_2HWEAPON" then NotePrevious(17, ns.WornItem(17)) end
  if not ns.EquipItem(item.id, slot) then
    char.previous[slot], char.previous[17] = saved[slot], saved[17]
    return
  end
  if not kind then return end
  char.before = char.before or {}
  char.override = char.override or {}
  if current and current ~= item.id and char.before[slot] == nil then char.before[slot] = current end
  char.override[slot] = { id = item.id, kind = kind }
end

function ns.EquipBack(id, slot)
  local blocked = Blocked(slot)
  if blocked then return Enqueue(slot, { id = id, back = true }, blocked) end
  queue[slot] = nil
  local char = ns.Character()
  local saved = {}
  for _, field in ipairs({ "override", "before", "previous" }) do
    char[field] = char[field] or {}
    saved[field] = char[field][slot]
    char[field][slot] = nil
  end
  local offhand = slot == 16 and EquipLoc(id) ~= "INVTYPE_2HWEAPON" and char.previous[17]
  if offhand then char.previous[17] = nil end
  if not ns.EquipItem(id, slot) then
    for field, value in pairs(saved) do char[field][slot] = value end
    if offhand then char.previous[17] = offhand end
    return
  end
  if offhand then ns.EquipItem(offhand, 17) end
end

local function Useful(group, slot)
  local worn = group.worn[slot]
  return worn ~= nil and worn.section ~= "DEFAULT"
end

local function FreeSlot(item, group, taken)
  local slots = ns.PairedSlots(item.id) or { (ns.ItemSlots(item.id) or {})[1] }
  for _, slot in ipairs(slots) do
    if not taken[slot] and not Useful(group, slot) then return slot end
  end
end

function ns.EquipSuggestions()
  local items, scan = ns.SectionItems()
  local groups, order = ns.SlotGroups(items, ns.Location(), scan)
  local taken, count = {}, 0
  for _, key in ipairs(order) do
    local group = groups[key]
    for _, entry in ipairs(group.offered) do
      local slot = FreeSlot(entry.item, group, taken)
      if slot then
        taken[slot] = true
        count = count + 1
        ns.EquipFromWindow(entry.item, slot, entry.kind)
      end
    end
    for _, entry in ipairs(group.back) do
      local slot = entry.item.backSlot
      if slot and not taken[slot] and not Useful(group, slot) and entry.item.equipped ~= slot then
        taken[slot] = true
        count = count + 1
        ns.EquipBack(entry.item.id, slot)
      end
    end
  end
  if count == 0 then ns.Print(L.NOTHING_TO_SWAP) end
  return count
end

ns.On("PLAYER_EQUIPMENT_CHANGED", function(slot)
  local previous = ns.db and type(slot) == "number" and ns.Character().previous
  local worn = previous and ns.WornItem(slot)
  if worn and not ns.IsAddonItem(worn) then previous[slot] = nil end
end)

function ns.AutoListed(section, id, loc)
  if not ns.db.autoEquip then return false end
  loc = loc or ns.Location()
  local function Any(keys)
    for _, key in ipairs(keys) do
      if ns.InList(key, id) then return true end
    end
    return false
  end
  if section == "TERRAIN" then return ns.db.autoTerrain and Any(loc.list) or false end
  if section == "MONSTER" then return ns.db.autoEnemy and Any(ns.StrongHere(id, loc)) or false end
  if section == "FAMILY" then
    return ns.db.autoEnemy and (Any(ns.FamiliesHere(id, loc)) or Any(loc.monsters or {})) or false
  end
  if section == "MOUNT" then return ns.MountAuto() and ns.InList(section, id) or false end
  local setting = ({ ZONE = "autoZone", WATER = "autoWater", DAY = "autoTime", NIGHT = "autoTime" })[section]
  return setting ~= nil and ns.db[setting] and ns.InList(section, id) or false
end

function ns.EquipSets(manual)
  if not manual and not ns.db.autoEquip then return end
  local dead = ns.IsDead()
  local combat = InCombat()
  if dead or combat or Casting() then
    if manual and (dead or combat) then ns.Print(dead and L.EQUIP_AFTER_DEATH or L.EQUIP_AFTER_COMBAT) end
    if pending ~= "manual" then pending = manual and "manual" or "auto" end
    return
  end
  pending = nil
  local target = ns.EquipPlan(nil, manual)
  Remember(target)
  local done = {}
  for pass = 1, 2 do
    for slot = 1, 19 do
      local found = target[slot]
      if found and found.equipped ~= slot and (found.equipped ~= nil) == (pass == 1) then
        if ns.EquipItem(found.id, slot) then
          local _, _, label = ns.ItemDisplay(found.id)
          done[#done + 1] = label
        end
      end
    end
  end
  if #done > 0 then ns.Log(L.EQUIPPED, table.concat(done, ", ")) end
end

local function Signature(loc)
  return table.concat(loc.list, ",") .. "|" .. table.concat(loc.monsters or {}, ",") .. "|"
    .. table.concat(ns.FamiliesAt(loc), ",")
end

ns.OnPlaceChange(function(loc, previous)
  if not previous or Signature(loc) ~= Signature(previous) then ns.EquipSets(false) end
end)

local function Flush()
  local done = {}
  for slot, entry in pairs(queue) do
    if not Blocked(slot) then
      queue[slot] = nil
      if ns.WornItem(slot) ~= entry.id then
        if entry.back then
          ns.EquipBack(entry.id, slot)
        else
          ns.EquipFromWindow({ id = entry.id }, slot, entry.kind)
        end
        done[#done + 1] = Label(entry.id)
      end
    end
  end
  if #done > 0 then
    Notify(L.EQUIPPED:format(table.concat(done, ", ")))
    if ns.RequestRefresh then ns.RequestRefresh() end
  end
end

local function Resume()
  Flush()
  if pending then ns.EquipSets(pending == "manual") end
end

ns.On("PLAYER_REGEN_ENABLED", Resume)
ns.On("PLAYER_ALIVE", Resume)
ns.On("PLAYER_UNGHOST", Resume)

local function CastEnded(unit)
  if unit ~= "player" or not (pending or next(queue)) then return end
  if C_Timer and C_Timer.After then C_Timer.After(0, Resume) else Resume() end
end

for _, event in ipairs({ "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_INTERRUPTED",
  "UNIT_SPELLCAST_FAILED" }) do
  ns.OnUnit(event, "player", CastEnded)
end

ns.OnStateChange(function() ns.EquipSets(false) end)

local function Refresh()
  ns.RequestRefresh()
  ns.RefreshOptions()
end

local function SpecChanged(unit)
  if unit and unit ~= "player" then return end
  if not C_Timer then return end
  C_Timer.After(1, function()
    ns.EquipSets(false)
    Refresh()
  end)
end

ns.On("ACTIVE_TALENT_GROUP_CHANGED", function() SpecChanged() end)
ns.OnUnit("PLAYER_SPECIALIZATION_CHANGED", "player", SpecChanged)
ns.On("EQUIPMENT_SETS_CHANGED", function()
  ClaimNewSet()
  Refresh()
end)
