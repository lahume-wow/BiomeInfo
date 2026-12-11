local _, ns = ...
local L = ns.L
local P = ns.Position
local Place, Reanchor, FixedSides, Even, BarLength = P.Place, P.Reanchor, P.FixedSides, P.Even, P.BarLength
local ApplyScale, Draggable = P.ApplyScale, P.Draggable
local W = {}
ns.Widgets = W

local BACKDROP_TEMPLATE = BackdropTemplateMixin and "BackdropTemplate" or nil
local BACKDROP = {
  bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  tile = true, tileSize = 16, edgeSize = 16,
  insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local MAX_ICONS = 6
local SECTIONS = { "TERRAIN", "ZONE", "WATER", "MOUNT", "DAY", "NIGHT", "MONSTER", "FAMILY" }
local SECTION_PRIORITY = {
  TERRAIN = "TERRAIN", ZONE = "ZONE", WATER = "WATER", MOUNT = "MOUNT", DAY = "TIME", NIGHT = "TIME",
  MONSTER = "ENEMY", FAMILY = "ENEMY",
}
local BUTTON = 20
local RIGHT_MARGIN = 8
local MIN_WIDTH = 120
local MAX_WIDTH, MAX_HEIGHT = 600, 800

local FONTS = {
  { "Friz Quadrata", "Fonts\\FRIZQT__.TTF" },
  { "Friz Quadrata CYR", "Fonts\\FRIZQT___CYR.TTF" },
  { "Arial Narrow", "Fonts\\ARIALN.TTF" },
  { "Morpheus", "Fonts\\MORPHEUS.TTF" },
  { "Morpheus CYR", "Fonts\\MORPHEUS_CYR.TTF" },
  { "Skurri", "Fonts\\SKURRI.TTF" },
  { "Skurri CYR", "Fonts\\SKURRI_CYR.TTF" },
  { "Nimrod MT", "Fonts\\NIM_____.ttf" },
  { "2002", "Fonts\\2002.TTF" },
  { "2002 Bold", "Fonts\\2002B.TTF" },
  { "K Damage", "Fonts\\K_Damage.TTF" },
  { "K Pagetext", "Fonts\\K_Pagetext.TTF" },
  { "AR Hei", "Fonts\\ARHei.TTF" },
  { "AR Kai C", "Fonts\\ARKai_C.TTF" },
  { "AR Kai T", "Fonts\\ARKai_T.TTF" },
  { "bKai", "Fonts\\bKAI00M.TTF" },
  { "bLei", "Fonts\\blei00d.TTF" },
}
ns.OLD_FONT_KEYS = {
  FRIZ = "Fonts\\FRIZQT__.TTF",
  ARIAL = "Fonts\\ARIALN.TTF",
  MORPHEUS = "Fonts\\MORPHEUS.TTF",
  SKURRI = "Fonts\\SKURRI.TTF",
}

local EMPTY_SLOT = {
  [11] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Finger",
  [12] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Finger",
  [13] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket",
  [14] = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket",
}

local frame, header, list, grip, lock, slotMenu
local monsterFilter
local rows, defaultRows = {}, {}
local sizing = false

local probe

local function Loads(file)
  probe = probe or UIParent:CreateFontString(nil, "ARTWORK")
  local ok, result = pcall(probe.SetFont, probe, file, 12, "")
  return ok and result ~= false
end

function ns.FontChoices()
  local choices, seen = { { value = "DEFAULT", text = L.FONT_DEFAULT } }, {}
  for _, font in ipairs(FONTS) do
    if Loads(font[2]) then
      choices[#choices + 1] = { value = font[2], text = font[1] }
      seen[font[2]:lower()] = true
    end
  end
  local media = LibStub and LibStub("LibSharedMedia-3.0", true)
  if media then
    for _, name in ipairs(media:List("font") or {}) do
      local file = media:Fetch("font", name, true)
      if type(file) == "string" and not seen[file:lower()] then
        seen[file:lower()] = true
        choices[#choices + 1] = { value = file, text = name }
      end
    end
  end
  return choices
end

local function DefaultFont()
  local object = GameFontNormal
  local file = object and object.GetFont and object:GetFont()
  return file or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
end

function ns.FontFile(value)
  value = value or ns.db.font
  if type(value) == "string" and value ~= "DEFAULT" then return value end
  return DefaultFont()
end

local function ApplyFont(fontString, size)
  local file = ns.FontFile()
  if fontString.appliedFont == file and fontString.appliedSize == size then return end
  local ok, result = pcall(fontString.SetFont, fontString, file, size, "")
  if not ok or result == false then pcall(fontString.SetFont, fontString, DefaultFont(), size, "") end
  fontString.appliedFont, fontString.appliedSize = file, size
end

local function Sizes()
  local size = ns.db.fontSize
  local small = math.max(8, size - 2)
  local cell = ns.db.iconSize + 4
  return size, small, math.max(cell, small + 10), cell
end

local function Collect(accept, owned)
  local items, byID = {}, {}
  for _, found in ipairs(owned or ns.ScanItems()) do
    if accept(found.id) then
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
  return items
end

local function Sorted(items)
  table.sort(items, function(a, b)
    if (a.equipped ~= nil) ~= (b.equipped ~= nil) then return a.equipped ~= nil end
    return a.name < b.name
  end)
  return items
end

local TOP_TYPES = 3

function ns.ShownMonsterTypes(loc)
  local view = ns.MonsterView(loc)
  if not ns.db.topMonsterTypes then return view.monsters end
  local shown = {}
  for _, key in ipairs(view.monsters) do
    if #shown < TOP_TYPES and (not view.nearby or view.monsterSet[key] > 0) then shown[#shown + 1] = key end
  end
  return shown
end

local function Shown(loc, key)
  for _, shown in ipairs(ns.ShownMonsterTypes(loc)) do
    if shown == key then return true end
  end
  return false
end

local function Relevant(scan)
  local ids, names = ns.ListedEntries()
  local byName = next(names) ~= nil
  local kept = {}
  for _, found in ipairs(scan) do
    local id = found.id
    if ids[id] or ns.Item(id) or ns.StateItem(id) or ns.MONSTER_ITEMS[id] or ns.FAMILY_ITEMS[id]
      or (byName and names[ns.ItemDisplay(id):lower()]) then
      kept[#kept + 1] = found
    end
  end
  return kept
end

local SLOT_FAMILY = { [11] = { 11, 12 }, [12] = { 11, 12 }, [13] = { 13, 14 }, [14] = { 13, 14 },
  [16] = { 16, 17 }, [17] = { 16, 17 } }
local lastSignature, lastScan, lastOwned
local displayed = {}

local function Signature(scan, owned)
  local relevant, parts, watched, worn = {}, {}, {}, {}
  for _, found in ipairs(owned) do relevant[found] = true end
  for _, found in ipairs(scan) do
    if found.equipped then worn[found.equipped] = found.id end
    if relevant[found] or displayed[found.id] then
      parts[#parts + 1] = found.id .. "@" .. (found.equipped or (found.bag .. "/" .. found.slot))
      for _, slot in ipairs(ns.ItemSlots(found.id) or {}) do
        for _, s in ipairs(SLOT_FAMILY[slot] or { slot }) do watched[s] = true end
      end
    end
  end
  for slot = 1, 19 do
    if watched[slot] then parts[#parts + 1] = slot .. "=" .. tostring(worn[slot] or 0) end
  end
  return table.concat(parts, ";")
end

local function RememberShown()
  displayed = {}
  for _, section in pairs(list.sections) do
    for _, row in ipairs(section.rows) do
      if row:IsShown() and row.item then displayed[row.item.id] = true end
    end
  end
  for _, row in ipairs(defaultRows) do
    if row:IsShown() and row.item then displayed[row.item.id] = true end
  end
  if lastScan then lastSignature = Signature(lastScan, lastOwned) end
  lastScan, lastOwned = nil, nil
end

local freshScan, freshOwned

function ns.ItemsChanged()
  local scan = ns.ScanItems()
  local owned = Relevant(scan)
  if lastSignature ~= nil and Signature(scan, owned) == lastSignature then return false end
  freshScan, freshOwned = scan, owned
  return true
end

function ns.ForgetScan()
  freshScan, freshOwned = nil, nil
end

function ns.SectionItems(loc)
  loc = loc or ns.Location()
  local seen = {}
  local scan, owned = freshScan, freshOwned
  freshScan, freshOwned = nil, nil
  if not scan then
    scan = ns.ScanItems()
    owned = Relevant(scan)
  end
  lastScan, lastOwned = scan, owned
  local function Pick(accept, order)
    local items = Collect(function(id) return not seen[id] and accept(id) end, owned)
    for _, item in ipairs(items) do seen[item.id] = true end
    if not order then return Sorted(items) end
    table.sort(items, order)
    return items
  end
  local shares, visible, view = {}, {}, ns.MonsterView(loc)
  for _, key in ipairs(ns.ShownMonsterTypes(loc)) do visible[key] = true end
  local function Share(id)
    if shares[id] == nil then shares[id] = ns.MonsterShare(id, view, monsterFilter or visible) or false end
    return shares[id]
  end
  local families, listedTypes = {}, {}
  for _, key in ipairs(ns.FamiliesAt(loc, monsterFilter)) do families[key] = true end
  for _, key in ipairs(loc.monsters or {}) do
    if not monsterFilter or key == monsterFilter then listedTypes[#listedTypes + 1] = key end
  end
  local function AgainstFamily(id)
    if not ns.FAMILY_ITEMS[id] then return false end
    for _, key in ipairs(ns.FamiliesOf(id)) do
      if families[key] then return true end
    end
    for _, key in ipairs(listedTypes) do
      if ns.InList(key, id) then return true end
    end
    return false
  end
  local function Located(id, zone)
    local item = ns.Item(id)
    return item ~= nil and (item.zones ~= nil) == zone and ns.ActiveFor(id, loc) == true
  end
  local function InBiomeList(id)
    for _, key in ipairs(loc.list) do
      if ns.InList(key, id) then return true end
    end
    return false
  end
  local function ForState(kind, id)
    local item = ns.StateItem(id)
    return ((item ~= nil and item.kind == kind) or ns.InList(kind, id)) and ns.StateFits(id, loc)
  end
  local sections = {
    TERRAIN = Pick(function(id) return Located(id, false) or InBiomeList(id) end),
    ZONE = Pick(function(id) return Located(id, true) end),
    WATER = ns.InWater() and Pick(function(id) return ForState("WATER", id) end) or {},
    MOUNT = ns.Mounted() and Pick(function(id) return ForState("MOUNT", id) end) or {},
    DAY = ns.TimeOfDay() == "DAY" and Pick(function(id) return ForState("DAY", id) end) or {},
    NIGHT = ns.TimeOfDay() == "NIGHT" and Pick(function(id) return ForState("NIGHT", id) end) or {},
    MONSTER = ns.db.showMonsterItems and Pick(function(id)
      return Share(id) ~= false
    end, function(a, b)
      if Share(a.id) ~= Share(b.id) then return Share(a.id) > Share(b.id) end
      if (a.equipped ~= nil) ~= (b.equipped ~= nil) then return a.equipped ~= nil end
      return a.name < b.name
    end) or {},
    FAMILY = ns.db.showFamilyItems and Pick(AgainstFamily) or {},
  }
  for key, items in pairs(sections) do
    for _, item in ipairs(items) do item.auto = ns.AutoListed(key, item.id, loc) end
  end
  return sections, scan
end

function ns.MonsterFilter() return monsterFilter end

local PAIRS = { [11] = { 11, 12 }, [12] = { 11, 12 }, [13] = { 13, 14 }, [14] = { 13, 14 } }
local SLOT_ORDER = { [13] = 1, [14] = 2, [11] = 3, [12] = 4 }

function ns.DefaultItems(offered, scan)
  scan = scan or ns.ScanItems()
  local gear = ns.DefaultGear()
  local char = ns.Character()
  local skip, wanted, order, backSlot, wornAt = {}, {}, {}, {}, {}
  for _, found in ipairs(scan) do
    if found.equipped then wornAt[found.equipped] = found.id end
  end
  for _, item in ipairs(offered or {}) do
    skip[item.id] = true
    for _, slot in ipairs(ns.ItemSlots(item.id) or {}) do
      for _, s in ipairs(PAIRS[slot] or { slot }) do wanted[s] = true end
    end
  end
  for slot = 1, 19 do
    local worn = wornAt[slot]
    local addonWorn = worn ~= nil and ns.IsAddonItem(worn)
    if wanted[slot] or addonWorn then
      local id = gear and SLOT_ORDER[slot] and gear[slot]
      if not id then id = not addonWorn and worn or nil end
      if not id then id = (char.previous or {})[slot] or (char.before or {})[slot] or (gear and gear[slot]) end
      if id and not (addonWorn and id == worn) and not skip[id] and not order[id] then
        order[id] = SLOT_ORDER[slot] or 10 + slot
        backSlot[id] = slot
      end
    end
  end
  local items = Collect(function(id) return order[id] ~= nil end, scan)
  for _, item in ipairs(items) do item.backSlot = backSlot[item.id] end
  table.sort(items, function(a, b) return order[a.id] < order[b.id] end)
  return items
end

function ns.PlaceLines(loc)
  local zone = loc.zone or loc.instance or loc.name
  local subzone = loc.subzone
  if subzone == zone then subzone = nil end
  return zone or subzone or L.UNKNOWN_BIOME, zone and subzone or ""
end

local function ToggleList()
  ns.db.showItems = not ns.db.showItems
  ns.RefreshUI()
  ns.RefreshOptions()
end

local function BarMode()
  local layout = ns.db.layout
  return layout == "HORIZONTAL" or layout == "DOUBLE" or layout == "VERTICAL", layout == "VERTICAL"
end

local function Names()
  return ns.db.showNames and ns.db.layout == "WINDOW"
end

local TIP_GAP = 4

local function TipOwner(owner, sideways)
  GameTooltip:SetOwner(owner, "ANCHOR_NONE")
  GameTooltip:ClearAllPoints()
  local right, down = true, true
  local left, bottom, width, height, screenWidth, screenHeight = ns.WindowRect()
  if left then
    right = left + width / 2 < screenWidth / 2
    down = bottom + height / 2 > screenHeight / 2
  end
  local h, v = right and "LEFT" or "RIGHT", down and "TOP" or "BOTTOM"
  if sideways then
    GameTooltip:SetPoint(v .. h, owner, v .. (right and "RIGHT" or "LEFT"), right and TIP_GAP or -TIP_GAP, 0)
  else
    GameTooltip:SetPoint(v .. h, owner, (down and "BOTTOM" or "TOP") .. h, 0, down and -TIP_GAP or TIP_GAP)
  end
end

local function Sideways()
  return ns.db.layout == "VERTICAL"
end

local function InList()
  return Sideways() or not BarMode()
end

local function ItemTooltip(row)
  local item = row.item
  if not (item and ns.db.itemTooltip) then return end
  TipOwner(row, InList())
  if item.equipped then
    GameTooltip:SetInventoryItem("player", item.equipped)
  elseif item.bag then
    GameTooltip:SetBagItem(item.bag, item.slot)
  else
    GameTooltip:SetItemByID(item.id)
  end
  GameTooltip:Show()
end

local function IconTooltip(icon)
  if not icon.label or Names() then return end
  TipOwner(icon, Sideways())
  local first = true
  local function Line(text, r, g, b)
    if first then GameTooltip:SetText(text, r, g, b) else GameTooltip:AddLine(text, r, g, b) end
    first = false
  end
  if ns.db.layout == "VERTICAL" and ns.db.showPlace then
    local zone, subzone = ns.PlaceLines(ns.Location())
    Line(zone, 1, 0.82, 0)
    if subzone ~= "" then Line(subzone, 0.82, 0.82, 0.82) end
  end
  Line(icon.label, 1, 1, 1)
  local detail = ns.TimeDetail(icon.state)
  if detail then Line(detail, 0.82, 0.82, 0.82) end
  GameTooltip:Show()
end

function ns.TimeDetail(kind)
  local now = ns.ServerTime()
  if not now or (kind ~= "DAY" and kind ~= "NIGHT") then return nil end
  local dawn, dusk = ns.DayBounds()
  if kind == "NIGHT" then return L.DAY_AT:format(now, ns.FormatMinutes(dawn)) end
  return L.NIGHT_AT:format(now, ns.FormatMinutes(dusk))
end

function ns.TimeRelevant()
  if #(ns.db.dayList or {}) > 0 or #(ns.db.nightList or {}) > 0 then return true end
  for _, found in ipairs(ns.ScanItems()) do
    if ns.DAY_ITEMS[found.id] or ns.NIGHT_ITEMS[found.id] then return true end
  end
  return false
end

local function ProvisionalTooltip(mark)
  local loc = ns.Location()
  TipOwner(mark, Sideways())
  GameTooltip:SetText(L.PROVISIONAL, 1, 0.6, 0.17)
  GameTooltip:AddLine(L.PROVISIONAL_TIP:format((ns.PlaceLines(loc))), 1, 1, 1, true)
  GameTooltip:Show()
end

local PRESENCE = { L.PRESENCE_LOW, L.PRESENCE_MEDIUM, L.PRESENCE_HIGH }

local function MonsterTooltip(icon)
  if not icon.label then return end
  TipOwner(icon, Sideways())
  GameTooltip:SetText(icon.label, 1, 1, 1)
  local view = ns.MonsterView()
  local share = icon.key and view.monsterShares[icon.key]
  local level = icon.key and view.monsterSet[icon.key]
  if view.nearby then
    local zone = view.zoneShares[icon.key]
    if level and level > 0 then
      GameTooltip:AddLine(L.NEARBY_SHARE:format(PRESENCE[level], share), 1, 0.82, 0)
    else
      GameTooltip:AddLine(L.NOT_NEARBY, 0.75, 0.75, 0.75)
    end
    if zone == 0 then
      GameTooltip:AddLine(L.PRESENCE_RARE_ONLY, 1, 0.82, 0)
    elseif zone then
      GameTooltip:AddLine(L.ZONE_SHARE:format(zone), 1, 0.82, 0)
    end
  elseif share == 0 then
    GameTooltip:AddLine(L.PRESENCE_RARE_ONLY, 1, 0.82, 0)
  elseif level then
    GameTooltip:AddLine(L.PRESENCE_SHARE:format(PRESENCE[level], share or 0), 1, 0.82, 0)
  end
  local families = icon.key and ns.FamiliesAt(ns.Location(), icon.key) or {}
  for _, key in ipairs(families) do
    local family = ns.FAMILIES[key]
    GameTooltip:AddLine("|T" .. family.icon .. ":14:14|t " .. family.name, 1, 1, 1)
  end
  GameTooltip:AddLine(monsterFilter == icon.key and L.MONSTER_FILTER_OFF or L.MONSTER_FILTER_ON, 0.6, 0.6, 0.6)
  GameTooltip:Show()
end

local function ToggleMonsterFilter(icon)
  if monsterFilter == icon.key then
    monsterFilter = nil
  else
    monsterFilter = icon.key
    if not ns.db.showItems then
      ns.db.showItems = true
      ns.RefreshOptions()
    end
  end
  ns.RefreshUI()
  if icon:IsMouseOver() then MonsterTooltip(icon) end
end

local function AutoTooltip(button)
  TipOwner(button)
  GameTooltip:SetText(L.AUTO_EQUIP, 1, 1, 1)
  if ns.db.autoEquip then
    GameTooltip:AddLine(L.ON, 0.1, 1, 0.1)
  else
    GameTooltip:AddLine(L.PAUSED, 1, 0.5, 0.25)
  end
  GameTooltip:AddLine(L.AUTO_EQUIP_TIP, 0.6, 0.6, 0.6, true)
  GameTooltip:Show()
end

function ns.SetAutoEquip(on)
  ns.db.autoEquip = on and true or false
  ns.RefreshUI()
  ns.RefreshOptions()
  if ns.db.autoEquip then ns.EquipSets(false) end
end

local GRAY, GRAY_HOVER = 0.6, 0.9

local function GrayTexture(texture, level)
  texture:SetDesaturated(true)
  texture:SetVertexColor(level or GRAY, level or GRAY, level or GRAY)
end

local BADGE, ICON_SIZE = 26, 14
local DRAWN = {
  [ns.COLLAPSE_ICON] = { 9, 55, 19, 47 },
  [ns.EXPAND_ICON] = { 9, 55, 19, 47 },
  [ns.AUTO_EQUIP_ICON] = { 5, 59, 5, 59 },
  [ns.GEAR_ICON] = { 5, 59, 5, 59 },
  [ns.LOCK_ICON] = { 14, 50, 3, 56 },
  [ns.UNLOCK_ICON] = { 14, 50, 3, 56 },
}

local function FitIcon(texture, file)
  texture:SetTexture(file)
  texture:ClearAllPoints()
  texture:SetPoint("CENTER")
  local box = DRAWN[file]
  if not box then
    texture:SetTexCoord(0, 1, 0, 1)
    texture:SetSize(ICON_SIZE, ICON_SIZE)
    return
  end
  local width, height = box[2] - box[1], box[4] - box[3]
  local scale = ICON_SIZE / math.max(width, height)
  texture:SetTexCoord(box[1] / 64, box[2] / 64, box[3] / 64, box[4] / 64)
  texture:SetSize(width * scale, height * scale)
end

local function GrayButton(parent, texture, tip)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(BUTTON, BUTTON)
  b.badge = b:CreateTexture(nil, "BACKGROUND")
  b.badge:SetTexture(ns.DOT_ICON)
  b.badge:SetTexCoord(2 / 32, 31 / 32, 2 / 32, 31 / 32)
  b.badge:SetVertexColor(0, 0, 0, 0.85)
  b.badge:SetSize(BADGE, BADGE)
  b.badge:SetPoint("CENTER")
  b.tex = b:CreateTexture(nil, "ARTWORK")
  FitIcon(b.tex, texture)
  GrayTexture(b.tex)
  b:SetScript("OnEnter", function(self)
    GrayTexture(self.tex, GRAY_HOVER)
    tip(self)
  end)
  b:SetScript("OnLeave", function(self)
    GrayTexture(self.tex)
    GameTooltip:Hide()
  end)
  Draggable(b)
  return b
end

local function CreateHeader()
  local h = CreateFrame("Button", nil, frame)
  h:SetPoint("TOPLEFT")
  h:SetPoint("TOPRIGHT")
  h:RegisterForClicks("LeftButtonUp")
  Draggable(h)

  h.title = h:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  h.subzone = h:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  h.subzone:SetTextColor(0.82, 0.82, 0.82)
  for _, fs in ipairs({ h.title, h.subzone }) do
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
  end
  h.icons = {}
  for i = 1, MAX_ICONS do
    local icon = CreateFrame("Button", nil, h)
    icon.tex = icon:CreateTexture(nil, "ARTWORK")
    icon.tex:SetAllPoints()
    icon:RegisterForClicks("LeftButtonUp")
    Draggable(icon)
    icon:SetScript("OnEnter", IconTooltip)
    icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
    icon.text = icon:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    icon.text:SetJustifyH("LEFT")
    icon.text:SetWordWrap(false)
    h.icons[i] = icon
  end

  local mark = CreateFrame("Button", nil, h)
  mark.dot = mark:CreateTexture(nil, "ARTWORK")
  mark.dot:SetAllPoints()
  mark.dot:SetTexture(ns.DOT_ICON)
  mark.dot:SetVertexColor(0.95, 0.6, 0.17, 1)
  mark.sign = mark:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  mark.sign:SetPoint("CENTER", 0, 0)
  mark.sign:SetTextColor(0.23, 0.13, 0)
  mark.sign:SetText("?")
  mark.text = mark:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  mark.text:SetJustifyH("LEFT")
  mark.text:SetWordWrap(false)
  mark:RegisterForClicks("LeftButtonUp")
  Draggable(mark)
  mark:SetScript("OnEnter", ProvisionalTooltip)
  mark:SetScript("OnLeave", function() GameTooltip:Hide() end)
  mark:Hide()
  h.provisional = mark

  h.monsterIcons = {}
  for i = 1, #ns.CREATURE_ORDER do
    local icon = CreateFrame("Button", nil, h)
    icon.ring = icon:CreateTexture(nil, "BACKGROUND")
    icon.ring:SetPoint("TOPLEFT", -2, 2)
    icon.ring:SetPoint("BOTTOMRIGHT", 2, -2)
    icon.ring:SetColorTexture(1, 0.82, 0, 1)
    icon.ring:Hide()
    icon.tex = icon:CreateTexture(nil, "ARTWORK")
    icon.tex:SetAllPoints()
    icon:RegisterForClicks("LeftButtonUp")
    Draggable(icon)
    icon:SetScript("OnClick", ToggleMonsterFilter)
    icon:SetScript("OnEnter", MonsterTooltip)
    icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
    icon.text = icon:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    icon.text:SetJustifyH("LEFT")
    icon.text:SetWordWrap(false)
    icon.dots = {}
    for d = 1, 3 do
      icon.dots[d] = icon:CreateTexture(nil, "ARTWORK")
      icon.dots[d]:SetTexture(ns.DOT_ICON)
    end
    h.monsterIcons[i] = icon
  end

  h.familyIcons = {}
  for i = 1, #ns.FAMILY_ORDER do
    local icon = CreateFrame("Button", nil, h)
    icon.tex = icon:CreateTexture(nil, "ARTWORK")
    icon.tex:SetAllPoints()
    Draggable(icon)
    icon:SetScript("OnEnter", function(self)
      if not self.label or Names() then return end
      TipOwner(self, Sideways())
      GameTooltip:SetText(self.label, 1, 1, 1)
      GameTooltip:Show()
    end)
    icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
    icon.text = icon:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    icon.text:SetJustifyH("LEFT")
    icon.text:SetWordWrap(false)
    h.familyIcons[i] = icon
  end
  h.rules = {}

  h.gear = GrayButton(h, ns.GEAR_ICON, function(self)
    TipOwner(self)
    GameTooltip:SetText(ns.title, 1, 1, 1)
    GameTooltip:AddLine(L.OPTIONS_TIP, 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
  end)
  h.gear:SetScript("OnClick", function() ns.ToggleOptions() end)

  h.auto = GrayButton(h, ns.AUTO_EQUIP_ICON, AutoTooltip)
  h.auto:SetScript("OnClick", function(self)
    ns.SetAutoEquip(not ns.db.autoEquip)
    AutoTooltip(self)
  end)

  local function ListTooltip(self)
    TipOwner(self)
    GameTooltip:SetText(L.SECTION_ITEMS, 1, 1, 1)
    GameTooltip:AddLine(ns.db.showItems and L.HIDE_ITEMS_TIP or L.SHOW_ITEMS_TIP, 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
  end
  h.list = GrayButton(h, ns.COLLAPSE_ICON, ListTooltip)
  h.list:SetScript("OnClick", function(self)
    ToggleList()
    ListTooltip(self)
  end)
  return h
end

local function EquipTo(item, slot, kind)
  ns.EquipFromWindow(item, slot, kind)
end

local function MenuButton(i)
  local b = CreateFrame("Button", nil, slotMenu)
  b:SetSize(124, 22)
  b:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 24)
  b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetSize(20, 20)
  b.icon:SetPoint("LEFT", 1, 0)
  b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  b.text = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  b.text:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
  b.text:SetText(L.SLOT_N:format(i))
  b:SetScript("OnClick", function(self)
    local item = slotMenu.item
    slotMenu:Hide()
    if item then EquipTo(item, self.slot, slotMenu.kind) end
  end)
  return b
end

local function CreateSlotMenu()
  slotMenu = CreateFrame("Frame", nil, frame, BACKDROP_TEMPLATE)
  if slotMenu.SetBackdrop then
    slotMenu:SetBackdrop(BACKDROP)
    slotMenu:SetBackdropColor(0, 0, 0, 0.95)
    slotMenu:SetBackdropBorderColor(0.75, 0.62, 0.35, 1)
  end
  slotMenu:SetFrameStrata("DIALOG")
  slotMenu:SetSize(136, 60)
  slotMenu:EnableMouse(true)
  slotMenu:Hide()
  slotMenu.buttons = { MenuButton(1), MenuButton(2) }
  slotMenu:SetScript("OnUpdate", function(self, elapsed)
    if self:IsMouseOver() or (self.owner and self.owner:IsMouseOver()) then
      self.away = 0
      return
    end
    self.away = (self.away or 0) + elapsed
    if self.away > 0.5 then self:Hide() end
  end)
end

local function ShowSlotMenu(row, slots)
  if not slotMenu then CreateSlotMenu() end
  if slotMenu:IsShown() and slotMenu.owner == row then
    slotMenu:Hide()
    return
  end
  slotMenu.owner, slotMenu.item, slotMenu.away, slotMenu.kind = row, row.item, 0, row.kind
  for i, b in ipairs(slotMenu.buttons) do
    local slot = slots[i]
    local worn = ns.WornItem(slot)
    b.slot = slot
    b.icon:SetTexture(worn and select(2, ns.ItemDisplay(worn)) or EMPTY_SLOT[slot])
  end
  slotMenu:ClearAllPoints()
  slotMenu:SetPoint("TOPLEFT", row, "BOTTOMLEFT", 0, -2)
  slotMenu:Show()
end

local function ClickRow(row, button)
  local item = row.item
  if not item or row.plain then return end
  if item.backSlot then
    if button == "LeftButton" and item.equipped ~= item.backSlot then ns.EquipBack(item.id, item.backSlot) end
    return
  end
  local slots = ns.PairedSlots(item.id)
  if not slots then
    if button == "LeftButton" and not item.equipped then EquipTo(item, nil, row.kind) end
  elseif ns.db.clickMode == "MENU" then
    if button == "LeftButton" then ShowSlotMenu(row, slots) end
  else
    EquipTo(item, button == "RightButton" and slots[2] or slots[1], row.kind)
  end
end

local function UpdateCooldown(row)
  local start, duration
  if row.item then start, duration = ns.ItemCooldown(row.item) end
  if start then
    row.cooldown:SetCooldown(start, duration)
    row.cooldown:Show()
  else
    row.cooldown:Hide()
  end
end

local QUEUED_ICON = "Interface\\Icons\\INV_Misc_PocketWatch_01"

local function MarkQueued(row, cell)
  local size = math.floor(cell * 0.42)
  row.queued:SetSize(size, size)
  row.queued:SetShown(row.item ~= nil and ns.QueuedSlot(row.item.id) ~= nil)
end

local function Row(pool, i)
  if pool[i] then return pool[i] end
  local row = CreateFrame("Button", nil, list)
  row.border = row:CreateTexture(nil, "BACKGROUND")
  row.border:SetPoint("LEFT", 2, 0)
  row.border:SetColorTexture(1, 0.82, 0, 1)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetPoint("CENTER", row.border, "CENTER")
  row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  row.text:SetPoint("LEFT", row.border, "RIGHT", 6, 0)
  row.text:SetPoint("RIGHT", -2, 0)
  row.text:SetJustifyH("LEFT")
  row.text:SetWordWrap(false)
  row.cooldown = CreateFrame("Cooldown", nil, row, "CooldownFrameTemplate")
  row.cooldown:SetAllPoints(row.icon)
  row.cooldown:Hide()
  local overlay = CreateFrame("Frame", nil, row)
  overlay:SetAllPoints(row.icon)
  overlay:SetFrameLevel((row.cooldown:GetFrameLevel() or row:GetFrameLevel() or 0) + 1)
  row.badge = overlay:CreateTexture(nil, "OVERLAY")
  row.badge:SetTexture(ns.AUTO_EQUIP_ICON)
  row.badge:SetPoint("TOPLEFT", row.icon, "TOPLEFT", -2, 2)
  row.badge:Hide()
  row.reason = overlay:CreateTexture(nil, "OVERLAY")
  row.reason:SetPoint("BOTTOMRIGHT", row.icon, "BOTTOMRIGHT", 3, -3)
  row.reason:Hide()
  row.queued = overlay:CreateTexture(nil, "OVERLAY")
  row.queued:SetTexture(QUEUED_ICON)
  row.queued:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  row.queued:SetPoint("TOPRIGHT", row.icon, "TOPRIGHT", 2, 2)
  row.queued:Hide()
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  Draggable(row)
  row:SetScript("OnClick", ClickRow)
  row:SetScript("OnEnter", ItemTooltip)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  pool[i] = row
  return row
end

local GRIP_HIT, GRIP_ARM, GRIP_BAR = 12, 18, 3

local function PaintGrip(g)
  local r, gr, b = ns.ColorRGB(ns.db.borderColor, ns.DEFAULTS.borderColor)
  local lift = (g.lit or sizing) and 0.8 or 0.35
  for _, bar in ipairs(g.bars) do
    bar:SetColorTexture(r + (1 - r) * lift, gr + (1 - gr) * lift, b + (1 - b) * lift, 1)
  end
end

local function CreateGrip()
  local g = CreateFrame("Button", nil, frame)
  g:SetSize(GRIP_HIT, GRIP_HIT)
  g:SetPoint("BOTTOMRIGHT")
  g:SetFrameLevel(frame:GetFrameLevel() + 5)
  g.bars = { g:CreateTexture(nil, "OVERLAY"), g:CreateTexture(nil, "OVERLAY") }
  g.bars[1]:SetSize(GRIP_ARM, GRIP_BAR)
  g.bars[2]:SetSize(GRIP_BAR, GRIP_ARM)
  g:SetScript("OnEnter", function(self)
    self.lit = true
    PaintGrip(self)
  end)
  g:SetScript("OnLeave", function(self)
    self.lit = nil
    PaintGrip(self)
  end)
  g:SetScript("OnMouseDown", function(_, button)
    if button == "LeftButton" and not ns.db.locked then
      sizing = true
      frame:StartSizing(g.side or "RIGHT")
    end
  end)
  g:SetScript("OnMouseUp", function(_, button)
    if sizing then
      sizing = false
      frame:StopMovingOrSizing()
      ns.db.frameWidth = math.floor(frame:GetWidth() + 0.5)
      Reanchor()
      ns.RefreshUI()
    elseif button == "RightButton" then
      ns.db.frameWidth = ns.DEFAULTS.frameWidth
      ns.RefreshUI()
    end
  end)
  return g
end

local function LockTooltip(button)
  TipOwner(button)
  GameTooltip:SetText(L.LOCK_WINDOWS, 1, 1, 1)
  GameTooltip:AddLine(ns.db.locked and L.CLICK_TO_UNLOCK or L.CLICK_TO_LOCK, 0.6, 0.6, 0.6, true)
  GameTooltip:Show()
end

local function CreateLock()
  local b = GrayButton(frame, ns.UNLOCK_ICON, LockTooltip)
  b:SetScript("OnClick", function(self)
    ns.db.locked = not ns.db.locked
    ns.RefreshUI()
    ns.RefreshOptions()
    LockTooltip(self)
  end)
  return b
end

local function SectionTitle(text)
  local label = list:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  label:SetText(text)
  local rule = list:CreateTexture(nil, "ARTWORK")
  rule:SetHeight(1)
  rule:SetColorTexture(0.75, 0.62, 0.35, 0.5)
  return label, rule
end

local function SetBounds(bar)
  if frame.bounded == not bar then return end
  frame.bounded = not bar
  local minWidth, maxWidth, maxHeight = MIN_WIDTH, MAX_WIDTH, MAX_HEIGHT
  if bar then minWidth, maxWidth, maxHeight = 1, 4000, 4000 end
  if frame.SetResizeBounds then
    pcall(frame.SetResizeBounds, frame, minWidth, 1, maxWidth, maxHeight)
  elseif frame.SetMinResize then
    pcall(frame.SetMinResize, frame, minWidth, 1)
    pcall(frame.SetMaxResize, frame, maxWidth, maxHeight)
  end
end

local TRAY_SPACING, TRAY_GAP, HOVER_GRACE = 8, 5, 0.4
local tray

local function TrayButtons()
  return { header.list, header.auto, header.gear, lock }
end

local function CreateTray()
  local t = CreateFrame("Frame", nil, frame)
  t:SetFrameLevel(frame:GetFrameLevel() + 6)
  t:EnableMouse(true)
  local buttons = TrayButtons()
  for i, button in ipairs(buttons) do
    button:SetParent(t)
    button:ClearAllPoints()
    button:SetPoint("LEFT", (i - 1) * (BUTTON + TRAY_SPACING), 0)
    button:Show()
  end
  t:SetSize(#buttons * BUTTON + (#buttons - 1) * TRAY_SPACING, BUTTON)
  t:Hide()
  return t
end

local function TrayBelow()
  local left, bottom, width, height, screenWidth, screenHeight = ns.WindowRect()
  if not left then return true end
  local side = ns.db.buttonsSide
  local below = bottom + height / 2 > screenHeight / 2
  if side == "ABOVE" then below = false elseif side == "BELOW" then below = true end
  local need = TRAY_GAP + BUTTON
  if below and bottom - need < 0 then below = false end
  if not below and bottom + height + need > screenHeight then below = true end
  return below
end

local function PlaceTray()
  local hx = FixedSides()
  local below = TrayBelow()
  local edge = hx == 0 and "LEFT" or (hx == 2 and "RIGHT" or "")
  local inset = hx == 0 and (BADGE - BUTTON) / 2 or (hx == 2 and -(BADGE - BUTTON) / 2 or 0)
  tray:ClearAllPoints()
  tray:SetPoint((below and "TOP" or "BOTTOM") .. edge, frame, (below and "BOTTOM" or "TOP") .. edge, inset,
    below and -TRAY_GAP or TRAY_GAP)
  tray.below = below
end

local function ApplyHover()
  local over = frame.hover == true
  if over then PlaceTray() end
  tray:SetShown(over)
end

local function FadeTarget()
  if not ns.db.fadeOut or frame.hover or frame.moving or (slotMenu and slotMenu:IsShown()) then return 1 end
  return math.max(0, math.min(100, tonumber(ns.db.fadeAlpha) or 0)) / 100
end

local function Fade(elapsed)
  local target = FadeTarget()
  local alpha = frame:GetAlpha() or 1
  if math.abs(alpha - target) < 0.01 then
    if alpha ~= target then frame:SetAlpha(target) end
    return
  end
  local step = (elapsed or 0) * 5
  if alpha < target then
    frame:SetAlpha(math.min(target, alpha + step))
  else
    frame:SetAlpha(math.max(target, alpha - step))
  end
end

local inCombat = false

local function Secret(v)
  return issecretvalue and issecretvalue(v)
end

local function Concealed()
  if ns.db.hideInCombat and inCombat then return true end
  if ns.db.hideInInstances and IsInInstance then
    local ok, inside, kind = pcall(IsInInstance)
    if ok and not Secret(inside) and not Secret(kind) and inside and (kind == "party" or kind == "raid") then
      return true
    end
  end
  return false
end

ns.WindowConcealed = Concealed

local function SnapToPixels(f)
  for _, region in ipairs({ f:GetRegions() }) do
    if region.SetSnapToPixelGrid then
      pcall(region.SetSnapToPixelGrid, region, true)
      pcall(region.SetTexelSnappingBias, region, 0)
    end
  end
end

local function Create()
  frame = CreateFrame("Frame", nil, UIParent, BACKDROP_TEMPLATE)
  P.Attach(frame)
  if frame.SetBackdrop then
    frame:SetBackdrop(BACKDROP)
    SnapToPixels(frame)
  end
  frame:SetSize(ns.db.frameWidth or ns.DEFAULTS.frameWidth, 40)
  frame:SetScale(ns.db.scale / 100)
  frame:SetFrameStrata(ns.db.frameStrata or "MEDIUM")
  frame:SetMovable(true)
  frame:SetResizable(true)
  SetBounds(false)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  Draggable(frame)

  header = CreateHeader()

  list = CreateFrame("Frame", nil, frame)
  local titles = {
    TERRAIN = L.TERRAIN_ITEMS, ZONE = L.CAT_ZONE, WATER = L.CAT_WATER, MOUNT = L.CAT_MOUNT, DAY = L.STATE_DAY,
    NIGHT = L.STATE_NIGHT, MONSTER = L.MONSTER_ITEMS, FAMILY = L.FAMILY_ITEMS,
  }
  list.sections = {}
  for _, key in ipairs(SECTIONS) do
    local section = { rows = key == "TERRAIN" and rows or {} }
    section.label, section.rule = SectionTitle(titles[key])
    list.sections[key] = section
  end
  list.defaultLabel, list.defaultRule = SectionTitle(L.DEFAULT_ITEMS)
  list.rows = rows
  list.defaultRows = defaultRows
  list.glyphs = {}

  grip = CreateGrip()
  frame.grip = grip
  lock = CreateLock()
  frame.lock = lock
  tray = CreateTray()
  frame.tray = tray
  frame:SetScript("OnUpdate", function(self, elapsed)
    self.hoverWait = (self.hoverWait or 0) + elapsed
    if self.hoverWait >= 0.1 then
      local waited = self.hoverWait
      self.hoverWait = 0
      local over = self:IsMouseOver() == true or (tray:IsShown() and tray:IsMouseOver() == true)
      self.away = over and 0 or (self.away or 0) + waited
      local hover = over or (self.hover == true and self.away < HOVER_GRACE)
      if hover ~= (self.hover == true) then
        self.hover = hover
        ApplyHover()
      end
    end
    Fade(elapsed)
  end)

  Place()
end

local function DotSize(iconSize)
  return math.max(4, math.floor(iconSize / 6))
end

local function PlaceTexts(loc)
  local size, small = Sizes()
  ApplyFont(header.title, size)
  ApplyFont(header.subzone, small)
  local zone, subzone = ns.PlaceLines(loc)
  header.title:SetText(zone)
  header.subzone:SetText(subzone)
  header.title:ClearAllPoints()
  header.subzone:ClearAllPoints()
  return ns.db.showPlace, ns.db.showPlace and subzone ~= ""
end

local function BiomeKeys(loc)
  local keys = {}
  for _, key in ipairs(loc.list) do keys[#keys + 1] = key end
  if #keys == 0 then keys[1] = false end
  if ns.InWater() then keys[#keys + 1] = "WATER" end
  if ns.Mounted() then keys[#keys + 1] = "MOUNT" end
  local period = ns.TimeOfDay()
  if period and ns.TimeRelevant() then keys[#keys + 1] = period end
  return keys
end

local function BiomeIcon(icon, key, iconSize, names)
  local badge = key and (ns.STATES[key] or ns.BIOMES[key])
  icon:SetSize(iconSize, iconSize)
  icon:ClearAllPoints()
  icon.tex:SetTexture(badge and badge.icon or ns.UNKNOWN_ICON)
  icon.label = badge and badge.name or L.UNKNOWN_BIOME
  icon.state = key and ns.STATES[key] and key or nil
  icon.text:SetShown(names)
  icon:Show()
end

local function MonsterIcon(icon, key, view, iconSize, names)
  local creature = ns.CREATURES[key]
  local dot = DotSize(iconSize)
  icon.key, icon.label, icon.level = key, creature.name, view.monsterSet[key]
  icon:SetSize(iconSize, iconSize)
  icon:ClearAllPoints()
  icon.tex:SetTexture(creature.icon)
  icon.tex:SetDesaturated(icon.level == 0)
  for d, texture in ipairs(icon.dots) do
    texture:SetSize(dot, dot)
    texture:ClearAllPoints()
    if names then
      texture:SetPoint("LEFT", icon, "RIGHT", 5 + (d - 1) * (dot + 2), 0)
    else
      texture:SetPoint("TOP", icon, "BOTTOM", (d - 2) * (dot + 2), -2)
    end
    if d <= icon.level then
      texture:SetVertexColor(1, 0.82, 0, 1)
    else
      texture:SetVertexColor(0.35, 0.35, 0.35, 0.9)
    end
    texture:SetShown(ns.db.showPresence)
  end
  icon.text:SetShown(names)
  local selected = monsterFilter == key
  icon.ring:SetShown(selected)
  icon:SetAlpha((not selected and (monsterFilter or icon.level == 0)) and 0.4 or 1)
  icon:Show()
end

local function FamilyIcon(icon, key, iconSize, names)
  local family = ns.FAMILIES[key]
  icon.key, icon.label = key, family.name
  icon:SetSize(iconSize, iconSize)
  icon.tex:SetTexture(family.icon)
  icon:ClearAllPoints()
  icon.text:SetShown(names)
  icon:Show()
end

local function HideIcon(icon)
  icon.key, icon.label, icon.level = nil, nil, nil
  icon:Hide()
end

local function MarkSize(iconSize)
  return math.max(10, 2 * math.floor(iconSize * 0.35 + 0.5))
end

local function ShowProvisional(mark, iconSize, names)
  local size = MarkSize(iconSize)
  mark:SetSize(size, size)
  mark:ClearAllPoints()
  ApplyFont(mark.sign, math.max(8, math.floor(size * 0.8 + 0.5)))
  mark.text:SetShown(names)
  mark:Show()
  return size
end

local function RefreshHeader(width)
  local loc = ns.Location()
  local iconSize = ns.db.iconSize
  local size, small = Sizes()
  local showZone, showSubzone = PlaceTexts(loc)
  local y = -7
  header.title:SetShown(showZone)
  if showZone then
    header.title:SetPoint("TOPLEFT", 8, y)
    header.title:SetPoint("TOPRIGHT", -RIGHT_MARGIN, y)
    y = y - (size + 3)
  end
  header.subzone:SetShown(showSubzone)
  if showSubzone then
    header.subzone:SetPoint("TOPLEFT", 8, y)
    header.subzone:SetPoint("TOPRIGHT", -RIGHT_MARGIN, y)
    y = y - (small + 3)
  end
  if showZone or showSubzone then y = y - 3 end

  local names = Names()
  local line = names and math.max(iconSize, size + 2) or iconSize
  local keys = BiomeKeys(loc)
  local count = 0
  for i = 1, MAX_ICONS do
    local key, icon = keys[i], header.icons[i]
    if key ~= nil then
      count = i
      BiomeIcon(icon, key, iconSize, names)
      if names then
        local top = y - (i - 1) * (line + 4)
        local middle = top - line / 2
        icon:SetPoint("LEFT", header, "TOPLEFT", 8, middle)
        ApplyFont(icon.text, size)
        icon.text:SetText(icon.label)
        icon.text:ClearAllPoints()
        icon.text:SetPoint("LEFT", icon, "RIGHT", 6, 0)
        icon.text:SetPoint("RIGHT", header, "TOPRIGHT", -RIGHT_MARGIN, middle)
      else
        icon:SetPoint("TOPLEFT", 8 + (i - 1) * (iconSize + 4), y)
      end
    else
      HideIcon(icon)
    end
  end
  local mark = header.provisional
  if loc.provisional then
    local markSize = ShowProvisional(mark, iconSize, names)
    local inset = (iconSize - markSize) / 2
    if names then
      local middle = y - count * (line + 4) - line / 2
      mark:SetPoint("LEFT", header, "TOPLEFT", 8 + inset, middle)
      ApplyFont(mark.text, size)
      mark.text:SetText(L.PROVISIONAL)
      mark.text:ClearAllPoints()
      mark.text:SetPoint("LEFT", mark, "RIGHT", 6 + inset, 0)
      mark.text:SetPoint("RIGHT", header, "TOPRIGHT", -RIGHT_MARGIN, middle)
      count = count + 1
    else
      mark:SetPoint("LEFT", header, "TOPLEFT", 8 + count * (iconSize + 4), y - iconSize / 2)
    end
  else
    mark:Hide()
  end
  y = y - (names and count * (line + 4) - 4 or iconSize) - 3

  local view = ns.MonsterView(loc)
  ns.MarkViewShown(view)
  local monsters = ns.db.showMonsterTypes and ns.ShownMonsterTypes(loc) or {}
  local perLine = names and 1 or math.max(1, math.floor((width - 16 + 4) / (iconSize + 4)))
  local presence = ns.db.showPresence
  local dot = DotSize(iconSize)
  local dots = presence and 3 * dot + 4 + 5 or 0
  local below = presence and dot + 2 or 0
  local step = names and line + 4 or iconSize + 4
  local stepY = names and step or step + below
  for i, icon in ipairs(header.monsterIcons) do
    local key = monsters[i]
    if key then
      MonsterIcon(icon, key, view, iconSize, names)
      local column, lineIndex = (i - 1) % perLine, math.floor((i - 1) / perLine)
      local top = y - lineIndex * stepY
      if names then
        local middle = top - line / 2
        icon:SetPoint("LEFT", header, "TOPLEFT", 8, middle)
        ApplyFont(icon.text, size)
        icon.text:SetText(icon.label)
        icon.text:ClearAllPoints()
        icon.text:SetPoint("LEFT", icon, "RIGHT", dots + 6, 0)
        icon.text:SetPoint("RIGHT", header, "TOPRIGHT", -RIGHT_MARGIN, middle)
        icon:SetHitRectInsets(0, -(dots + 6 + (icon.text:GetStringWidth() or 0)), 0, 0)
      else
        icon:SetPoint("TOPLEFT", 8 + column * step, top)
        icon:SetHitRectInsets(0, 0, 0, -below)
      end
    else
      HideIcon(icon)
    end
  end
  if #monsters > 0 then
    y = y - math.ceil(#monsters / perLine) * stepY + 4 - 3
  end

  local families = monsterFilter and ns.FamiliesAt(loc, monsterFilter) or {}
  local familyStep = names and line + 4 or iconSize + 4
  local familyLine = names and 1 or perLine
  for i, icon in ipairs(header.familyIcons) do
    local key = families[i]
    if key then
      FamilyIcon(icon, key, iconSize, names)
      local column, lineIndex = (i - 1) % familyLine, math.floor((i - 1) / familyLine)
      local top = y - lineIndex * familyStep
      if names then
        local middle = top - line / 2
        icon:SetPoint("LEFT", header, "TOPLEFT", 8, middle)
        ApplyFont(icon.text, size)
        icon.text:SetText(icon.label)
        icon.text:ClearAllPoints()
        icon.text:SetPoint("LEFT", icon, "RIGHT", 6, 0)
        icon.text:SetPoint("RIGHT", header, "TOPRIGHT", -RIGHT_MARGIN, middle)
      else
        icon:SetPoint("TOPLEFT", 8 + column * familyStep, top)
      end
    else
      HideIcon(icon)
    end
  end
  if #families > 0 then
    y = y - math.ceil(#families / familyLine) * familyStep + 4 - 3
  end

  local height = math.max(-y + 3, BUTTON + 10)
  header:SetHeight(height)
  return height
end

local function ListLayout(width, count)
  local _, _, rowHeight, cell = Sizes()
  if Names() or count == 0 then
    return 1, rowHeight, true, rowHeight
  end
  local step = cell + 4
  return math.max(1, math.floor((width - 16 + 4) / step)), step, false, cell
end

local HELD = { MONSTER = "MONSTER", FAMILY = "MONSTER", WATER = "WATER", MOUNT = "MOUNT", DAY = "DAY", NIGHT = "NIGHT" }

local function SectionsByPriority()
  local rank, place, ordered = {}, {}, {}
  for i, key in ipairs(ns.Priority()) do rank[key] = i end
  for i, key in ipairs(SECTIONS) do
    place[key] = i
    ordered[i] = key
  end
  table.sort(ordered, function(a, b)
    local ra, rb = rank[SECTION_PRIORITY[a]] or #SECTIONS, rank[SECTION_PRIORITY[b]] or #SECTIONS
    if ra ~= rb then return ra < rb end
    return place[a] < place[b]
  end)
  return ordered
end

local function Fill(pool, items, width, top, kind)
  local _, small, rowHeight, cell = Sizes()
  local perLine, step, names, lineHeight = ListLayout(width, #items)
  local count = #items
  for i = 1, count do
    local item = items[i]
    local row = Row(pool, i)
    row:ClearAllPoints()
    if names then
      row:SetHeight(rowHeight)
      row:SetPoint("TOPLEFT", 6, top - (i - 1) * rowHeight)
      row:SetPoint("RIGHT", -6, 0)
      row.border:SetPoint("LEFT", 2, 0)
      row.text:Show()
    else
      local column, line = (i - 1) % perLine, math.floor((i - 1) / perLine)
      row:SetSize(cell, cell)
      row:SetPoint("TOPLEFT", 8 + column * step, top - line * step)
      row.border:SetPoint("LEFT", 0, 0)
      row.text:Hide()
    end
    row.border:SetSize(cell, cell)
    row.icon:SetSize(cell - 4, cell - 4)
    ApplyFont(row.text, small)
    row.item = item
    row.kind = kind
    row.plain = nil
    row.icon:SetTexture(item.icon)
    row.border:SetShown(item.equipped ~= nil)
    row.badge:SetSize(math.floor(cell * 0.42), math.floor(cell * 0.42))
    row.badge:SetShown(item.auto == true)
    row.reason:Hide()
    row.text:SetText(item.label)
    MarkQueued(row, cell)
    UpdateCooldown(row)
    row:Show()
  end
  for i = count + 1, #pool do
    pool[i].item = nil
    pool[i]:Hide()
  end
  if count == 0 then return top end
  return top - ((math.ceil(count / perLine) - 1) * step + lineHeight)
end

local GROUP = { [11] = 11, [12] = 11, [13] = 13, [14] = 13, [16] = 16, [17] = 16 }
local GROUP_ORDER = { [13] = 1, [11] = 2 }

local function GroupOf(slot)
  return GROUP[slot] or slot
end

local function ItemGroup(item)
  if item.backSlot then return GroupOf(item.backSlot) end
  if item.equipped then return GroupOf(item.equipped) end
  local slots = ns.ItemSlots(item.id)
  return slots and GroupOf(slots[1])
end

local function ReasonIcon(key, id, loc, view)
  if key == "TERRAIN" then
    local item = ns.Item(id)
    for _, biome in ipairs(loc.list) do
      if (item and item.biomes and item.biomes[biome]) or ns.InList(biome, id) then return ns.BIOMES[biome].icon end
    end
    return nil
  end
  if key == "ZONE" then return ns.UNKNOWN_ICON end
  if ns.STATES[key] then return ns.STATES[key].icon end
  if key == "FAMILY" then
    local family = ns.FamiliesHere(id, loc)[1]
    if family then return ns.FAMILIES[family].icon end
    for _, kind in ipairs(loc.monsters or {}) do
      if (not monsterFilter or kind == monsterFilter) and ns.InList(kind, id) then return ns.CREATURES[kind].icon end
    end
    return nil
  end
  view = view or ns.MonsterView(loc)
  local best, share
  for _, kind in ipairs(ns.StrongHere(id, view)) do
    local value = view.monsterShares[kind] or 0
    if (not monsterFilter or kind == monsterFilter) and (not share or value > share) then best, share = kind, value end
  end
  return best and ns.CREATURES[best].icon
end

local function GlyphTooltip(glyph)
  if not glyph.tip then return end
  TipOwner(glyph, InList())
  GameTooltip:SetText(glyph.tip, 1, 1, 1, 1, true)
  GameTooltip:Show()
end

local function Glyph(i, texture, tip)
  local glyphs = list.glyphs
  if not glyphs[i] then
    local glyph = CreateFrame("Frame", nil, list)
    glyph.tex = glyph:CreateTexture(nil, "ARTWORK")
    glyph.tex:SetAllPoints()
    glyph:EnableMouse(true)
    Draggable(glyph)
    glyph:SetScript("OnEnter", GlyphTooltip)
    glyph:SetScript("OnLeave", function() GameTooltip:Hide() end)
    glyphs[i] = glyph
  end
  glyphs[i].tex:SetTexture(texture)
  glyphs[i].tip = tip
  return glyphs[i]
end

local function SlotGroups(items, loc, scan)
  local groups, order, offered, seq = {}, {}, {}, 0
  local view = #items.MONSTER > 0 and ns.MonsterView(loc) or nil
  local function Group(key)
    if not groups[key] then
      groups[key] = { key = key, worn = {}, offered = {}, back = {} }
      order[#order + 1] = key
    end
    return groups[key]
  end
  for _, key in ipairs(SectionsByPriority()) do
    for i, item in ipairs(items[key] or {}) do
      offered[#offered + 1] = item
      local groupKey = ItemGroup(item)
      if groupKey then
        seq = seq + 1
        local entry = { item = item, section = key, index = i, kind = HELD[key], seq = seq,
          reason = ReasonIcon(key, item.id, loc, view) }
        local group = Group(groupKey)
        if item.equipped and GroupOf(item.equipped) == groupKey then
          group.worn[item.equipped] = group.worn[item.equipped] or entry
        else
          group.offered[#group.offered + 1] = entry
        end
      end
    end
  end
  local defaults = ns.db.showDefaultItems and ns.DefaultItems(offered, scan) or {}
  for i, item in ipairs(defaults) do
    local groupKey = ItemGroup(item)
    if groupKey then
      local entry = { item = item, section = "DEFAULT", index = i }
      if item.equipped and GroupOf(item.equipped) == groupKey then
        local group = groups[groupKey]
        if group and not group.worn[item.equipped] then group.worn[item.equipped] = entry end
      else
        local back = Group(groupKey).back
        back[#back + 1] = entry
      end
    end
  end
  table.sort(order, function(a, b) return (GROUP_ORDER[a] or 10 + a) < (GROUP_ORDER[b] or 10 + b) end)
  for _, key in ipairs(order) do
    table.sort(groups[key].offered, function(a, b)
      if (a.item.auto == true) ~= (b.item.auto == true) then return a.item.auto == true end
      return a.seq < b.seq
    end)
  end
  return groups, order
end

ns.SlotGroups = SlotGroups

local function Changes(items, loc, scan)
  local groups, order = SlotGroups(items, loc, scan)
  local better, back = {}, {}
  for _, key in ipairs(order) do
    for _, entry in ipairs(groups[key].offered) do better[#better + 1] = entry end
    for _, entry in ipairs(groups[key].back) do back[#back + 1] = entry end
  end
  return { { better, ns.ARROW_ICON, L.ARROW_TIP }, { back, ns.BACK_ICON, L.BACK_TIP } }
end

local function ShowEntry(entry, used, x, top, named)
  local _, small, rowHeight, cell = Sizes()
  local pool = entry.section == "DEFAULT" and defaultRows or list.sections[entry.section].rows
  local row = Row(pool, entry.index)
  used[row] = true
  row:ClearAllPoints()
  row:SetPoint("TOPLEFT", x, top)
  if named then
    row:SetHeight(rowHeight)
    row:SetPoint("RIGHT", -6, 0)
    row.border:SetPoint("LEFT", 2, 0)
    ApplyFont(row.text, small)
    row.text:SetText(entry.item.label)
    row.text:Show()
  else
    row:SetSize(cell, cell)
    row.border:SetPoint("LEFT", 0, 0)
    row.text:Hide()
  end
  row.border:SetSize(cell, cell)
  row.icon:SetSize(cell - 4, cell - 4)
  row.item, row.kind, row.plain = entry.item, entry.kind, entry.plain
  row.icon:SetTexture(entry.item.icon)
  row.border:SetShown(entry.worn == true)
  local badge = math.floor(cell * 0.42)
  row.badge:SetSize(badge, badge)
  row.badge:SetShown(entry.item.auto == true)
  row.reason:SetSize(math.floor(cell * 0.45), math.floor(cell * 0.45))
  row.reason:SetTexture(entry.reason)
  row.reason:SetShown(entry.reason ~= nil)
  MarkQueued(row, cell)
  UpdateCooldown(row)
  row:Show()
  return row
end

local function HideUnused(used, glyphCount)
  local pools = { defaultRows }
  for _, section in pairs(list.sections) do pools[#pools + 1] = section.rows end
  for _, pool in ipairs(pools) do
    for _, row in ipairs(pool) do
      if not used[row] then
        row.item = nil
        row:Hide()
      end
    end
  end
  for i = glyphCount + 1, #list.glyphs do list.glyphs[i]:Hide() end
end

local function HideTitles()
  for _, section in pairs(list.sections) do
    section.label:Hide()
    section.rule:Hide()
  end
  list.defaultLabel:Hide()
  list.defaultRule:Hide()
end

local function GlyphSize(cell)
  return math.floor(cell * 0.6 + 0.5)
end

local function ChangeList(items, width, scan)
  local _, _, rowHeight, cell = Sizes()
  local named = Names()
  local step = cell + 4
  local glyphSize = GlyphSize(cell)
  local start = 8 + glyphSize + 4
  local used, glyphCount, y = {}, 0, -2
  for _, set in ipairs(Changes(items, ns.Location(), scan)) do
    local entries = set[1]
    if #entries > 0 then
      glyphCount = glyphCount + 1
      local glyph = Glyph(glyphCount, set[2], set[3])
      glyph:SetSize(glyphSize, glyphSize)
      glyph:ClearAllPoints()
      glyph:SetPoint("LEFT", list, "TOPLEFT", 8, y - (named and rowHeight or cell) / 2)
      glyph:Show()
      local x, top = start, y
      for _, entry in ipairs(entries) do
        if named then
          ShowEntry(entry, used, start - 2, top, true)
          top = top - rowHeight
        else
          if x > start and x + cell > width - 8 then x, top = start, top - step end
          ShowEntry(entry, used, x, top)
          x = x + step
        end
      end
      y = named and top - 4 or top - step
    end
  end
  HideUnused(used, glyphCount)
  if glyphCount == 0 then return 0 end
  return -y + 2
end

local function PlaceTitle(label, rule, y, shown)
  label:SetShown(shown)
  rule:SetShown(shown)
  if not shown then return y end
  local _, small = Sizes()
  ApplyFont(label, small)
  label:ClearAllPoints()
  label:SetPoint("TOPLEFT", 8, y)
  rule:ClearAllPoints()
  rule:SetPoint("LEFT", label, "RIGHT", 6, 0)
  rule:SetPoint("RIGHT", list, "TOPRIGHT", -8, y - small / 2)
  return y - small - 4
end

local function RefreshList(width)
  local items, scan = ns.SectionItems()
  if ns.db.itemView == "CHANGES" then
    HideTitles()
    return ChangeList(items, width, scan)
  end
  for i = 1, #list.glyphs do list.glyphs[i]:Hide() end
  local y, any, offered = -2, false, {}
  for _, key in ipairs(SECTIONS) do
    local section, found = list.sections[key], items[key]
    local shown = #found > 0
    if key == "MONSTER" or key == "FAMILY" then
      local title = key == "MONSTER" and L.MONSTER_ITEMS or L.FAMILY_ITEMS
      local filter = monsterFilter and ns.CREATURES[monsterFilter].name
      section.label:SetText(filter and title .. " - " .. filter or title)
    end
    y = PlaceTitle(section.label, section.rule, (shown and any) and y - 6 or y, shown)
    y = Fill(section.rows, found, width, y, HELD[key])
    any = any or shown
    for _, item in ipairs(found) do offered[#offered + 1] = item end
  end
  local defaults = ns.db.showDefaultItems and ns.DefaultItems(offered, scan) or {}
  local shown = #defaults > 0
  y = PlaceTitle(list.defaultLabel, list.defaultRule, (shown and any) and y - 6 or y, shown)
  y = Fill(defaultRows, defaults, width, y)
  if not any and not shown then return 0 end
  return -y + 6
end

local function ButtonStates()
  FitIcon(header.list.tex, ns.db.showItems and ns.COLLAPSE_ICON or ns.EXPAND_ICON)
  header.auto:SetAlpha(ns.db.autoEquip and 1 or 0.45)
  FitIcon(lock.tex, ns.db.locked and ns.LOCK_ICON or ns.UNLOCK_ICON)
end

local function DockGrip()
  local right = FixedSides() ~= 2
  local corner = right and "BOTTOMRIGHT" or "BOTTOMLEFT"
  local sign = right and -1 or 1
  grip:ClearAllPoints()
  grip:SetPoint(corner)
  grip.side = right and "RIGHT" or "LEFT"
  for _, bar in ipairs(grip.bars) do
    bar:ClearAllPoints()
    bar:SetPoint(corner, grip, corner, sign, 1)
  end
  PaintGrip(grip)
end

function ns.ColorRGB(value, default)
  if type(value) ~= "string" or not value:match("^%x%x%x%x%x%x$") then value = default end
  return tonumber(value:sub(1, 2), 16) / 255, tonumber(value:sub(3, 4), 16) / 255, tonumber(value:sub(5, 6), 16) / 255
end

function ns.RefreshUI()
  if not frame or sizing then return end
  if not ns.db.showBiome or Concealed() then
    frame:Hide()
    return
  end
  if monsterFilter and not Shown(ns.Location(), monsterFilter) then monsterFilter = nil end
  ApplyScale()
  local strata = ns.db.frameStrata or "MEDIUM"
  if frame:GetFrameStrata() ~= strata then frame:SetFrameStrata(strata) end
  if frame.SetBackdropColor then
    local r, g, b = ns.ColorRGB(ns.db.bgColor, ns.DEFAULTS.bgColor)
    frame:SetBackdropColor(r, g, b, 1 - ns.db.bgTransparency / 100)
  end
  if frame.SetBackdropBorderColor then
    local r, g, b = ns.ColorRGB(ns.db.borderColor, ns.DEFAULTS.borderColor)
    frame:SetBackdropBorderColor(r, g, b, 1)
  end
  local bar, vertical = BarMode()
  SetBounds(bar)
  ButtonStates()
  header:ClearAllPoints()
  list:ClearAllPoints()
  if bar then
    header:SetAllPoints(frame)
    list:SetAllPoints(frame)
    frame.bar = W.RefreshBar(vertical)
    grip:Hide()
    local length = BarLength(frame.bar)
    if vertical then
      frame:SetSize(frame.bar.thick, length)
    else
      frame:SetSize(length, frame.bar.thick)
    end
  else
    frame.bar = nil
    for _, rule in ipairs(header.rules) do rule:Hide() end
    DockGrip()
    header:SetPoint("TOPLEFT")
    header:SetPoint("TOPRIGHT")
    local width = math.max(MIN_WIDTH, ns.db.frameWidth or ns.DEFAULTS.frameWidth)
    local headerHeight = RefreshHeader(width)
    local height = headerHeight
    list:SetPoint("TOPLEFT", 0, -headerHeight)
    list:SetPoint("BOTTOMRIGHT")
    if ns.db.showItems then
      height = headerHeight + RefreshList(width)
    end
    grip:SetShown(not ns.db.locked)
    local _, vy = FixedSides()
    frame:SetSize(math.ceil(width), Even(height, vy == 1))
  end
  list:SetShown(ns.db.showItems)
  RememberShown()
  ApplyHover()
  frame:Show()
  if not frame.anchored then
    frame.anchored = true
    if Reanchor() then ns.RefreshUI() end
  end
end

function ns.GetFrame() return frame end
function ns.GetBanner() return header end
function ns.GetItemsFrame() return list end
function ns.GetSlotMenu() return slotMenu end

W.SECTIONS, W.HELD, W.MAX_ICONS = SECTIONS, HELD, MAX_ICONS
W.Sizes, W.DotSize, W.BarMode = Sizes, DotSize, BarMode
W.BiomeKeys, W.BiomeIcon, W.MonsterIcon, W.FamilyIcon, W.HideIcon = BiomeKeys, BiomeIcon, MonsterIcon, FamilyIcon, HideIcon
W.HideTitles, W.PlaceTexts, W.Glyph, W.GlyphSize = HideTitles, PlaceTexts, Glyph, GlyphSize
W.ShowEntry, W.HideUnused, W.Changes, W.ReasonIcon = ShowEntry, HideUnused, Changes, ReasonIcon
W.ShowProvisional = ShowProvisional

ns.OnLogin(function()
  local ok, locked = pcall(InCombatLockdown)
  inCombat = ok and not Secret(locked) and locked == true
  Create()
  ns.RefreshUI()
end)

ns.On("PLAYER_REGEN_DISABLED", function()
  inCombat = true
  if ns.db.hideInCombat then ns.RefreshUI() end
end)
ns.On("PLAYER_REGEN_ENABLED", function()
  inCombat = false
  if ns.db.hideInCombat then ns.RefreshUI() end
end)

local SETTLE = 0.15
local refreshQueued, settling, lastChange = false, false, 0

local function Now()
  local ok, now = pcall(GetTime)
  return ok and type(now) == "number" and now or 0
end

function ns.RequestRefresh()
  if refreshQueued or settling then return end
  if not (C_Timer and C_Timer.After) then return ns.RefreshUI() end
  refreshQueued = true
  C_Timer.After(0, function()
    refreshQueued = false
    ns.RefreshUI()
  end)
end

local function Settle()
  if Now() - lastChange < SETTLE then
    C_Timer.After(0, Settle)
    return
  end
  settling = false
  if ns.ItemsChanged() then
    local ok, err = pcall(ns.RefreshUI)
    ns.ForgetScan()
    if not ok then error(err, 0) end
  end
end

local function RefreshWhenSettled()
  if not (frame and frame:IsShown() and ns.db.showItems) then return end
  lastChange = Now()
  if settling then return end
  if not (C_Timer and C_Timer.After) then return ns.RefreshUI() end
  settling = true
  C_Timer.After(0, Settle)
end

ns.OnPlaceChange(function() ns.RequestRefresh() end)
ns.OnStateChange(function() ns.RequestRefresh() end)

local function RefreshIfListShown()
  if frame and frame:IsShown() and ns.db.showItems then ns.RequestRefresh() end
end
ns.On("BAG_UPDATE_DELAYED", RefreshWhenSettled)
ns.On("PLAYER_EQUIPMENT_CHANGED", RefreshWhenSettled)

ns.On("BAG_UPDATE_COOLDOWN", function()
  if not (list and list:IsVisible()) then return end
  local pools = { defaultRows }
  for _, section in pairs(list.sections) do pools[#pools + 1] = section.rows end
  for _, pool in ipairs(pools) do
    for _, row in ipairs(pool) do
      if row:IsShown() then UpdateCooldown(row) end
    end
  end
end)

local waiting = false
ns.On("GET_ITEM_INFO_RECEIVED", function()
  if waiting or not ns.namesPending or not C_Timer then return end
  waiting = true
  C_Timer.After(0.2, function()
    waiting = false
    ns.namesPending = false
    RefreshIfListShown()
  end)
end)
