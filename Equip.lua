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

function ns.ItemDisplay(id)
  local name, _, quality, _, _, _, _, _, _, icon = Call((C_Item and C_Item.GetItemInfo) or GetItemInfo, id)
  name, quality, icon = Plain(name), Plain(quality), Plain(icon)
  if not name then
    if type(id) == "number" then
      Call(C_Item and C_Item.RequestLoadItemDataByID, id)
      local item = ns.Item(id)
      name = item and item.name or ("#" .. id)
    else
      name = tostring(id)
    end
  end
  if not icon then
    icon = Plain(Call((C_Item and C_Item.GetItemIconByID) or GetItemIcon, id))
  end
  local hex = quality and select(4, Call((C_Item and C_Item.GetItemQualityColor) or GetItemQualityColor, quality))
  return name, icon or ns.UNKNOWN_ICON, hex and ("|c" .. hex .. name .. "|r") or name
end

function ns.EquipItem(id, slot)
  if InCombatLockdown and InCombatLockdown() then
    ns.Print(L.NOT_IN_COMBAT)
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

local function EquipLoc(id)
  local _, _, _, loc = Call((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant, id)
  return Plain(loc)
end

local function Matches(entry, found)
  if type(entry) == "number" then return found.id == entry end
  found.name = found.name or ns.ItemDisplay(found.id)
  return found.name:lower() == tostring(entry):lower()
end

function ns.EquipPlan(loc)
  loc = loc or ns.Location()
  local owned = ns.ScanItems()
  local target, used = {}, {}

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
            if target[s] == nil then
              slot = s
              break
            end
          end
        end
        local twoHand = equipLoc == "INVTYPE_2HWEAPON"
        if slot and not (twoHand and target[17] ~= nil) then
          target[slot] = found
          used[found] = true
          if twoHand then target[17] = false end
        end
      end
    end
  end

  for _, key in ipairs(loc.list) do Assign(ns.db.sets[key]) end
  Assign(ns.db.sets.DEFAULT)
  return target
end

local pending = false

function ns.EquipSets(manual)
  if not manual and not ns.db.autoEquip then return end
  if InCombatLockdown and InCombatLockdown() then
    if manual then ns.Print(L.EQUIP_AFTER_COMBAT) end
    pending = true
    return
  end
  pending = false
  local target = ns.EquipPlan()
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
  return table.concat(loc.list, ",")
end

ns.OnPlaceChange(function(loc, previous)
  if not previous or Signature(loc) ~= Signature(previous) then ns.EquipSets(false) end
end)

ns.On("PLAYER_REGEN_ENABLED", function()
  if pending then ns.EquipSets(true) end
end)
