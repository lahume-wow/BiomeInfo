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
    Call(C_Item and C_Item.RequestLoadItemDataByID, id)
    local item = ns.Item(id)
    name = item and item.name or ("#" .. id)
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
