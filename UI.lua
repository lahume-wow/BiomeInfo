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
local MAX_ICONS = 4

local banner, itemsFrame
local rows = {}

local function Skin(f)
  if f.SetBackdrop then
    f:SetBackdrop(BACKDROP)
    f:SetBackdropColor(0.05, 0.05, 0.05, 0.85)
    f:SetBackdropBorderColor(0.75, 0.62, 0.35, 1)
  end
end

local function Place(f, key)
  local pos = ns.db[key]
  f:ClearAllPoints()
  f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
end

local function Movable(f, key)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self)
    if not ns.db.locked then self:StartMoving() end
  end)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint()
    if point then ns.db[key] = { point, relPoint, x, y } end
  end)
end

function ns.ActiveItems(loc)
  loc = loc or ns.Location()
  local list, byID = {}, {}
  for _, found in ipairs(ns.ScanItems()) do
    if ns.ActiveFor(found.id, loc) then
      local item = byID[found.id]
      if not item then
        item = { id = found.id }
        item.name, item.icon, item.label = ns.ItemDisplay(found.id)
        byID[found.id] = item
        list[#list + 1] = item
      end
      if found.equipped then
        item.equipped, item.bag, item.slot = found.equipped, nil, nil
      elseif not item.equipped and not item.bag then
        item.bag, item.slot = found.bag, found.slot
      end
    end
  end
  table.sort(list, function(a, b)
    if (a.equipped ~= nil) ~= (b.equipped ~= nil) then return a.equipped ~= nil end
    return a.name < b.name
  end)
  return list
end

local function BannerTooltip(self)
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

local function CreateBanner()
  local f = CreateFrame("Button", nil, UIParent, BACKDROP_TEMPLATE)
  Skin(f)
  f:SetSize(160, 40)
  f:SetFrameStrata("MEDIUM")
  Movable(f, "bannerPos")
  f:RegisterForClicks("LeftButtonUp")

  f.icons = {}
  for i = 1, MAX_ICONS do
    local tex = f:CreateTexture(nil, "ARTWORK")
    tex:SetSize(ICON, ICON)
    tex:SetPoint("LEFT", 8 + (i - 1) * (ICON + 2), 0)
    tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.icons[i] = tex
  end
  f.title = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  f.title:SetJustifyH("LEFT")
  f.biomes = f:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  f.biomes:SetJustifyH("LEFT")

  f.gear = CreateFrame("Button", nil, f)
  f.gear:SetSize(14, 14)
  f.gear:SetPoint("TOPRIGHT", -5, -5)
  f.gear:SetNormalTexture("Interface\\Icons\\INV_Misc_Gear_01")
  f.gear:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  f.gear:SetScript("OnClick", function() ns.ToggleOptions() end)

  f:SetScript("OnClick", function()
    if IsShiftKeyDown and IsShiftKeyDown() then
      ns.EquipSets(true)
      return
    end
    ns.db.showItems = not ns.db.showItems
    ns.RefreshUI()
    ns.RefreshOptions()
  end)
  f:SetScript("OnEnter", BannerTooltip)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
  Place(f, "bannerPos")
  return f
end

local function RefreshBanner()
  local loc = ns.Location()
  local shown = 0
  for i, tex in ipairs(banner.icons) do
    local key = loc.list[i]
    local icon = key and ns.BIOMES[key].icon or (i == 1 and #loc.list == 0 and ns.UNKNOWN_ICON)
    tex:SetTexture(icon or nil)
    tex:SetShown(icon and true or false)
    if icon then shown = shown + 1 end
  end
  local left = 8 + shown * (ICON + 2) + 4
  banner.title:SetText(loc.name or L.UNKNOWN_BIOME)
  banner.title:SetPoint("TOPLEFT", left, -7)
  banner.biomes:SetText(#loc.list > 0 and ns.BiomeNames(loc.list, " · ") or L.UNKNOWN_BIOME)
  banner.biomes:SetPoint("TOPLEFT", banner.title, "BOTTOMLEFT", 0, -3)
  local textWidth = math.max(banner.title:GetStringWidth(), banner.biomes:GetStringWidth())
  banner:SetWidth(math.ceil(left + textWidth + 24))
  banner:SetShown(ns.db.showBiome)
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

local function Row(i)
  if rows[i] then return rows[i] end
  local row = CreateFrame("Button", nil, itemsFrame)
  row:SetHeight(ROW)
  row:SetPoint("TOPLEFT", 6, -24 - (i - 1) * ROW)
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

local function CreateItemsFrame()
  local f = CreateFrame("Frame", nil, UIParent, BACKDROP_TEMPLATE)
  Skin(f)
  f:SetSize(160, 50)
  f:SetFrameStrata("MEDIUM")
  Movable(f, "itemsPos")
  f.title = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  f.title:SetPoint("TOPLEFT", 9, -7)
  f.title:SetText(L.ACTIVE_ITEMS)
  f.rows = rows
  Place(f, "itemsPos")
  return f
end

local function RefreshItems()
  local list = ns.ActiveItems()
  local width = itemsFrame.title:GetStringWidth()
  local count = math.max(#list, 1)
  for i = 1, count do
    local row, item = Row(i), list[i]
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
  itemsFrame:SetSize(math.max(140, math.ceil(width + 24)), 30 + count * ROW)
  itemsFrame:SetShown(ns.db.showItems)
end

function ns.RefreshUI()
  if not banner then return end
  RefreshBanner()
  RefreshItems()
end

function ns.GetBanner() return banner end
function ns.GetItemsFrame() return itemsFrame end

ns.OnLogin(function()
  banner = CreateBanner()
  itemsFrame = CreateItemsFrame()
  ns.RefreshUI()
end)

ns.OnPlaceChange(function() ns.RefreshUI() end)

local function RefreshShownItems()
  if itemsFrame and itemsFrame:IsShown() then RefreshItems() end
end
ns.On("BAG_UPDATE_DELAYED", RefreshShownItems)
ns.On("PLAYER_EQUIPMENT_CHANGED", RefreshShownItems)

local waiting = false
ns.On("GET_ITEM_INFO_RECEIVED", function()
  if waiting or not C_Timer then return end
  waiting = true
  C_Timer.After(0.2, function()
    waiting = false
    RefreshShownItems()
  end)
end)
