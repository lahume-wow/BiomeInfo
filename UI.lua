local _, ns = ...
local L = ns.L

local BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil
local BACKDROP = {
  bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  tile = true, tileSize = 16, edgeSize = 16,
  insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local ICON = 24
local ROW = 20
local HEADER = 40
local MAX_ICONS = 4
local MIN_WIDTH = 160

local frame, header, list
local rows = {}

local function Place()
  local pos = ns.db.bannerPos
  frame:ClearAllPoints()
  frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
end

local function StartMove()
  if not ns.db.locked then frame:StartMoving() end
end

local function StopMove()
  frame:StopMovingOrSizing()
  local left, top = frame:GetLeft(), frame:GetTop()
  if left and top then
    ns.db.bannerPos = { "TOPLEFT", "BOTTOMLEFT", left, top }
    Place()
  end
end

function ns.ActiveItems(loc)
  loc = loc or ns.Location()
  local items, byID = {}, {}
  for _, found in ipairs(ns.ScanItems()) do
    if ns.ActiveFor(found.id, loc) then
      local item = byID[found.id]
      if not item then
        item = { id = found.id }
        item.name, item.icon, item.label = ns.ItemDisplay(found.id)
        byID[found.id] = item
        items[#items + 1] = item
      end
      if found.equipped then
        item.equipped, item.bag, item.slot = found.equipped, nil, nil
      elseif not item.equipped and not item.bag then
        item.bag, item.slot = found.bag, found.slot
      end
    end
  end
  table.sort(items, function(a, b)
    if (a.equipped ~= nil) ~= (b.equipped ~= nil) then return a.equipped ~= nil end
    return a.name < b.name
  end)
  return items
end

local function HeaderTooltip(self)
  local loc = ns.Location()
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText(loc.name or L.UNKNOWN_BIOME, 1, 0.82, 0)
  if loc.zone and loc.zone ~= loc.name then GameTooltip:AddLine(loc.zone, 1, 1, 1) end
  if loc.subzone and loc.subzone ~= loc.name then GameTooltip:AddLine(loc.subzone, 0.8, 0.8, 0.8) end
  for _, key in ipairs(loc.list) do
    local biome = ns.BIOMES[key]
    GameTooltip:AddLine("|T" .. biome.icon .. ":14:14|t " .. biome.name, 1, 1, 1)
  end
  GameTooltip:AddLine(L.BANNER_HINT, 0.6, 0.6, 0.6, true)
  GameTooltip:Show()
end

local function ItemTooltip(row)
  local item = row.item
  if not item then return end
  GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
  if item.equipped then
    GameTooltip:SetInventoryItem("player", item.equipped)
  elseif item.bag then
    GameTooltip:SetBagItem(item.bag, item.slot)
  else
    GameTooltip:SetItemByID(item.id)
  end
  GameTooltip:Show()
end

local function CreateHeader()
  local h = CreateFrame("Button", nil, frame)
  h:SetPoint("TOPLEFT")
  h:SetPoint("TOPRIGHT")
  h:SetHeight(HEADER)
  h:RegisterForClicks("LeftButtonUp")
  h:RegisterForDrag("LeftButton")
  h:SetScript("OnDragStart", StartMove)
  h:SetScript("OnDragStop", StopMove)

  h.icons = {}
  for i = 1, MAX_ICONS do
    local tex = h:CreateTexture(nil, "ARTWORK")
    tex:SetSize(ICON, ICON)
    tex:SetPoint("LEFT", 8 + (i - 1) * (ICON + 2), 0)
    h.icons[i] = tex
  end
  h.title = h:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  h.title:SetJustifyH("LEFT")
  h.biomes = h:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  h.biomes:SetJustifyH("LEFT")

  h.gear = CreateFrame("Button", nil, h)
  h.gear:SetSize(14, 14)
  h.gear:SetPoint("TOPRIGHT", -5, -5)
  h.gear:SetNormalTexture("Interface\\Icons\\INV_Misc_Gear_01")
  h.gear:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  h.gear:SetScript("OnClick", function() ns.ToggleOptions() end)

  h:SetScript("OnClick", function()
    if IsShiftKeyDown and IsShiftKeyDown() then
      ns.EquipSets(true)
      return
    end
    ns.db.showItems = not ns.db.showItems
    ns.RefreshUI()
    ns.RefreshOptions()
  end)
  h:SetScript("OnEnter", HeaderTooltip)
  h:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return h
end

local function Row(i)
  if rows[i] then return rows[i] end
  local row = CreateFrame("Button", nil, list)
  row:SetHeight(ROW)
  row:SetPoint("TOPLEFT", 6, -4 - (i - 1) * ROW)
  row:SetPoint("RIGHT", -6, 0)
  row.border = row:CreateTexture(nil, "BACKGROUND")
  row.border:SetSize(ROW, ROW)
  row.border:SetPoint("LEFT", 2, 0)
  row.border:SetColorTexture(1, 0.82, 0, 1)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(ROW - 4, ROW - 4)
  row.icon:SetPoint("CENTER", row.border, "CENTER")
  row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  row.text:SetPoint("LEFT", row.border, "RIGHT", 6, 0)
  row.text:SetJustifyH("LEFT")
  row:SetScript("OnClick", function(self)
    if self.item and not self.item.equipped then ns.EquipItem(self.item.id) end
  end)
  row:SetScript("OnEnter", ItemTooltip)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  rows[i] = row
  return row
end

local function Create()
  frame = CreateFrame("Frame", nil, UIParent, BACKDROP_TEMPLATE)
  if frame.SetBackdrop then
    frame:SetBackdrop(BACKDROP)
    frame:SetBackdropColor(0.05, 0.05, 0.05, 0.85)
    frame:SetBackdropBorderColor(0.75, 0.62, 0.35, 1)
  end
  frame:SetSize(MIN_WIDTH, HEADER)
  frame:SetFrameStrata("MEDIUM")
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", StartMove)
  frame:SetScript("OnDragStop", StopMove)

  header = CreateHeader()

  list = CreateFrame("Frame", nil, frame)
  list:SetPoint("TOPLEFT", 0, -HEADER)
  list:SetPoint("BOTTOMRIGHT")
  list.rule = list:CreateTexture(nil, "ARTWORK")
  list.rule:SetPoint("TOPLEFT", 8, 0)
  list.rule:SetPoint("TOPRIGHT", -8, 0)
  list.rule:SetHeight(1)
  list.rule:SetColorTexture(0.75, 0.62, 0.35, 0.5)
  list.rows = rows

  Place()
end

local function RefreshHeader()
  local loc = ns.Location()
  local shown = 0
  for i, tex in ipairs(header.icons) do
    local key = loc.list[i]
    local icon = key and ns.BIOMES[key].icon or (i == 1 and #loc.list == 0 and ns.UNKNOWN_ICON)
    tex:SetTexture(icon or nil)
    tex:SetShown(icon and true or false)
    if icon then shown = shown + 1 end
  end
  local left = 8 + shown * (ICON + 2) + 4
  header.title:SetText(loc.name or L.UNKNOWN_BIOME)
  header.title:SetPoint("TOPLEFT", left, -7)
  header.biomes:SetText(#loc.list > 0 and ns.BiomeNames(loc.list, " · ") or L.UNKNOWN_BIOME)
  header.biomes:SetPoint("TOPLEFT", header.title, "BOTTOMLEFT", 0, -3)
  return left + math.max(header.title:GetStringWidth(), header.biomes:GetStringWidth()) + 24
end

local function RefreshList()
  local items = ns.ActiveItems()
  local count = math.max(#items, 1)
  local width = 0
  for i = 1, count do
    local row, item = Row(i), items[i]
    row.item = item
    if item then
      row.icon:SetTexture(item.icon)
      row.icon:Show()
      row.border:SetShown(item.equipped ~= nil)
      row.text:SetText(item.label)
    else
      row.icon:Hide()
      row.border:Hide()
      row.text:SetText("|cff808080" .. L.NONE .. "|r")
    end
    row:Show()
    width = math.max(width, ROW + 8 + row.text:GetStringWidth())
  end
  for i = count + 1, #rows do
    rows[i].item = nil
    rows[i]:Hide()
  end
  return width + 24, count * ROW + 10
end

function ns.RefreshUI()
  if not frame then return end
  local width = RefreshHeader()
  local height = HEADER
  if ns.db.showItems then
    local listWidth, listHeight = RefreshList()
    width = math.max(width, listWidth)
    height = height + listHeight
  end
  list:SetShown(ns.db.showItems)
  frame:SetSize(math.ceil(math.max(MIN_WIDTH, width)), height)
  frame:SetShown(ns.db.showBiome)
end

function ns.GetFrame() return frame end
function ns.GetBanner() return header end
function ns.GetItemsFrame() return list end

ns.OnLogin(function()
  Create()
  ns.RefreshUI()
end)

ns.OnPlaceChange(function() ns.RefreshUI() end)

local function RefreshIfListShown()
  if frame and frame:IsShown() and ns.db.showItems then ns.RefreshUI() end
end
ns.On("BAG_UPDATE_DELAYED", RefreshIfListShown)
ns.On("PLAYER_EQUIPMENT_CHANGED", RefreshIfListShown)

local waiting = false
ns.On("GET_ITEM_INFO_RECEIVED", function()
  if waiting or not C_Timer then return end
  waiting = true
  C_Timer.After(0.2, function()
    waiting = false
    RefreshIfListShown()
  end)
end)
