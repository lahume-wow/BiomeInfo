local _, ns = ...
local L = ns.L

function ns.TooltipLine(itemID)
  local active, why = ns.ActiveFor(itemID)
  if active == nil then return nil end
  if active then return "|cff40c040" .. L.ACTIVE_HERE:format(why) .. "|r" end
  if why then return "|cff808080" .. L.INACTIVE_FOR:format(why) .. "|r" end
  return "|cff808080" .. L.INACTIVE_HERE .. "|r"
end

function ns.MonsterLine(itemID)
  local types = ns.MonsterTypesOf(itemID)
  if not types then return nil end
  local color = #ns.StrongHere(itemID) > 0 and "|cff40c040" or "|cff808080"
  return color .. L.STRONG_AGAINST:format(ns.CreatureNames(types)) .. "|r"
end

local function AddLine(tooltip, itemID)
  local line = ns.TooltipLine(itemID)
  if line then tooltip:AddLine(line) end
  local item = ns.Item(itemID)
  if item and item.set then tooltip:AddLine("|cff808080" .. L.SET_BONUS_BIOME:format(item.set) .. "|r") end
  local monster = ns.MonsterLine(itemID)
  if monster then tooltip:AddLine(monster) end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
    local id = type(data) == "table" and data.id
    if issecretvalue and issecretvalue(id) then return end
    if type(id) == "number" then pcall(AddLine, tooltip, id) end
  end)
else
  local function OnSetItem(tooltip)
    local ok, _, link = pcall(tooltip.GetItem, tooltip)
    local id = ok and type(link) == "string" and tonumber(link:match("item:(%d+)"))
    if id then pcall(AddLine, tooltip, id) end
  end
  for _, tip in ipairs({ GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2 }) do
    if tip and tip.HookScript then pcall(tip.HookScript, tip, "OnTooltipSetItem", OnSetItem) end
  end
end
