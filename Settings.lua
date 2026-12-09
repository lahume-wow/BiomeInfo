local _, ns = ...
local L = ns.L

local COLUMN = 380
local CELL = 32
local GAP = 3
local PER_ROW = 10
local GRID_ROWS = 4
local LEFT = 18

local CATEGORIES = { "TERRAIN", "ENEMY", "ZONE", "WATER", "MOUNT" }
local PRIORITY = { "MOUNT", "WATER", "ZONE", "ENEMY", "TERRAIN" }
local CATEGORY_NAMES = {
  TERRAIN = L.CAT_TERRAIN, ENEMY = L.CAT_ENEMY, ZONE = L.CAT_ZONE, WATER = L.CAT_WATER, MOUNT = L.CAT_MOUNT,
}
local AUTO = {
  TERRAIN = { key = "autoTerrain", label = L.AUTO_TERRAIN },
  ENEMY = { key = "autoEnemy", label = L.AUTO_ENEMY },
  ZONE = { key = "autoZone", label = L.AUTO_ZONE },
  WATER = { key = "autoWater", label = L.AUTO_WATER },
  MOUNT = { key = "autoMount", label = L.AUTO_MOUNT },
}

local category = "TERRAIN"
local selected = ns.BIOME_ORDER[1]
local enemy = ns.CREATURE_ORDER[1]
local family = ns.FamiliesOfType(enemy)[1]
local grid, familyGrid

local function Root()
  return ns.GetOptionsFrame()
end

local function CurrentKey()
  if category == "TERRAIN" then return selected end
  if category == "ENEMY" then return enemy end
  return category
end

local function SetName(key)
  return (ns.BIOMES[key] or ns.CREATURES[key] or ns.FAMILIES[key]).name
end

local function SetIcon(key)
  return (ns.BIOMES[key] or ns.CREATURES[key]).icon
end

local function TextTab(parent, text)
  local b = CreateFrame("Button", nil, parent)
  b.text = b:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  b.text:SetPoint("CENTER", 0, 1)
  b.text:SetText(text)
  b:SetSize((b.text:GetStringWidth() or 60) + 20, 22)
  b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
  b.line = b:CreateTexture(nil, "ARTWORK")
  b.line:SetPoint("BOTTOMLEFT", 5, 0)
  b.line:SetPoint("BOTTOMRIGHT", -5, 0)
  b.line:SetHeight(2)
  b.line:SetColorTexture(1, 0.82, 0, 1)
  return b
end

local function BuildCategories(parent, y, x)
  local buttons, left = {}, x + LEFT - 4
  local names = {}
  for i, key in ipairs(PRIORITY) do names[i] = CATEGORY_NAMES[key] end
  local priority = parent:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  priority:SetPoint("TOPLEFT", x + LEFT, y)
  priority:SetText(L.PRIORITY .. " " .. table.concat(names, " > "))
  local paused = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
  paused:SetPoint("TOPLEFT", x + LEFT, y - 14)
  paused:SetTextColor(1, 0.5, 0.25)
  paused:SetText(L.AUTO_PAUSED)
  for _, key in ipairs(CATEGORIES) do
    local b = TextTab(parent, CATEGORY_NAMES[key])
    b.left = left
    left = left + b:GetWidth() + 4
    b.key = key
    b:SetScript("OnClick", function()
      category = key
      if grid then grid.offset = 0 end
      ns.RefreshOptions()
    end)
    buttons[#buttons + 1] = b
  end
  Root().categories = buttons
  Root().priority = priority
  Root().paused = paused
  return function()
    local off = not ns.db.autoEquip
    paused:SetShown(off)
    local top = y - 16 - (off and 14 or 0)
    for _, b in ipairs(buttons) do
      local current = b.key == category
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", b.left, top)
      b.line:SetShown(current)
      if current then
        b.text:SetTextColor(1, 1, 1)
      else
        b.text:SetTextColor(1, 0.82, 0)
      end
    end
    return y - top + 30
  end
end

local function Square(parent, size)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(size, size)
  b.border = b:CreateTexture(nil, "BACKGROUND")
  b.border:SetAllPoints()
  b.border:SetColorTexture(1, 0.82, 0, 1)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetPoint("TOPLEFT", 2, -2)
  b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
  return b
end

local function Check(parent, x, y, text)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPLEFT", x, y)
  cb.label = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  cb.label:SetPoint("LEFT", cb, "RIGHT", 2, 1)
  cb.label:SetText(text or "")
  return cb
end

local function Seconds(value)
  return L.SECONDS:format(("%.1f"):format(value))
end

local function BuildWater(parent, y, x)
  local left = x + LEFT
  local water = {}
  water.ignore = Check(parent, left - 2, y - 26, L.IGNORE_WATER)
  water.ignore:SetScript("OnClick", function(self)
    ns.db.ignoreWater = self:GetChecked() and true or false
    ns.CheckState(0)
    ns.RefreshUI()
    ns.RefreshOptions()
  end)

  water.label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  water.label:SetPoint("TOPLEFT", left + 4, y - 58)
  water.label:SetText(L.WATER_DELAY)
  local slider = CreateFrame("Slider", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  slider:SetOrientation("HORIZONTAL")
  slider:SetSize(110, 16)
  slider:SetPoint("TOPLEFT", left + 200, y - 56)
  if slider.SetBackdrop then
    slider:SetBackdrop({
      bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
      edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
      tile = true, tileSize = 8, edgeSize = 8,
      insets = { left = 3, right = 3, top = 6, bottom = 6 },
    })
  end
  slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
  slider:SetMinMaxValues(0, 5)
  slider:SetValueStep(0.5)
  if slider.SetObeyStepDuringDrag then slider:SetObeyStepDuringDrag(true) end
  slider.valueText = slider:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  slider.valueText:SetPoint("LEFT", slider, "RIGHT", 6, 0)
  slider:SetScript("OnValueChanged", function(self, value)
    value = math.floor(value / 0.5 + 0.5) * 0.5
    self.valueText:SetText(Seconds(value))
    ns.db.waterDelay = value
  end)
  water.delay = slider

  water.reset = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  water.reset:SetSize(170, 22)
  water.reset:SetPoint("TOPLEFT", left, y - 84)
  water.reset:SetText(L.RESET_WATER)
  water.reset:SetScript("OnClick", function()
    ns.ResetWaterOptions()
    ns.RefreshUI()
    ns.RefreshOptions()
  end)

  Root().water = water
  return function(shown)
    for _, widget in pairs({ water.ignore, water.label, water.delay, water.reset }) do widget:SetShown(shown) end
    if shown then
      water.ignore:SetChecked(ns.db.ignoreWater and true or false)
      slider:SetValue(ns.db.waterDelay)
      slider.valueText:SetText(Seconds(ns.db.waterDelay))
    end
  end
end

local function BuildSelector(parent, y, x)
  local left = x + LEFT
  local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  local RefreshWater = BuildWater(parent, y, x)

  local function Row(keys, top, onClick)
    local row = {}
    for i, key in ipairs(keys) do
      local b = Square(parent, CELL)
      b:SetPoint("TOPLEFT", left + (i - 1) * (CELL + GAP), top)
      b.icon:SetTexture(SetIcon(key))
      b.key = key
      b:SetScript("OnClick", function()
        onClick(key)
        if grid then grid.offset = 0 end
        ns.RefreshOptions()
      end)
      b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(SetName(key), 1, 1, 1)
        GameTooltip:Show()
      end)
      b:SetScript("OnLeave", function() GameTooltip:Hide() end)
      row[i] = b
    end
    return row
  end
  local buttons = Row(ns.BIOME_ORDER, y - 30, function(key) selected = key end)
  local enemyButtons = Row(ns.CREATURE_ORDER, y - 30, function(key) enemy = key end)

  local auto = Check(parent, left - 2, y)
  auto:SetScript("OnClick", function(self)
    local setting = AUTO[category]
    if not setting then return end
    ns.db[setting.key] = self:GetChecked() and true or false
    if ns.db[setting.key] then ns.EquipSets(false) end
    ns.RefreshUI()
    ns.RefreshOptions()
  end)
  Root().categoryAuto = auto

  local noInstance = Check(parent, left + 18, y - 26, L.MOUNT_NO_INSTANCE)
  noInstance:SetScript("OnClick", function(self)
    ns.db.mountNoInstance = self:GetChecked() and true or false
    ns.EquipSets(false)
    ns.RefreshUI()
  end)
  Root().mountNoInstance = noInstance

  local function Refresh()
    local isTerrain, isEnemy = category == "TERRAIN", category == "ENEMY"
    for _, b in ipairs(buttons) do
      b:SetShown(isTerrain)
      b.border:SetShown(b.key == selected)
    end
    for _, b in ipairs(enemyButtons) do
      b:SetShown(isEnemy)
      b.border:SetShown(b.key == enemy)
    end
    local top = (isTerrain or isEnemy) and y - 30 or y
    label:SetShown(isTerrain or isEnemy)
    label:ClearAllPoints()
    label:SetPoint("TOPLEFT", (isEnemy and enemyButtons or buttons)[1], "BOTTOMLEFT", 2, -8)
    label:SetText(L.LIST_OF:format(SetName(isEnemy and enemy or selected)))
    RefreshWater(category == "WATER")
    local isMount = category == "MOUNT"
    noInstance:SetShown(isMount)
    noInstance:SetChecked(ns.db.mountNoInstance and true or false)
    local setting = AUTO[category]
    auto:SetShown(setting ~= nil)
    if setting then
      auto.label:SetText(setting.label)
      auto:SetChecked(ns.db[setting.key] and true or false)
    end
    if isTerrain or isEnemy then return y - top + CELL + 30 end
    if isMount then return 56 end
    return category == "WATER" and 114 or 30
  end

  Root().setButtons = buttons
  Root().enemyButtons = enemyButtons
  Root().setLabel = label
  return Refresh
end

local function CellTooltip(cell)
  if cell.id == nil then return end
  GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
  if type(cell.id) == "number" then
    GameTooltip:SetItemByID(cell.id)
  else
    GameTooltip:SetText(cell.id, 1, 1, 1)
  end
  GameTooltip:Show()
end

local function BuildGrid(parent, y, x, keyOf, noneText)
  local g = { cells = {}, offset = 0 }
  local box = CreateFrame("Frame", nil, parent)
  box:SetPoint("TOPLEFT", x + LEFT - 4, y)
  box:SetSize(PER_ROW * (CELL + GAP) + 5, GRID_ROWS * (CELL + GAP) + 5)
  local bg = box:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, 0.35)
  local counter = parent:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  counter:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 4, -6)
  g.box, g.counter = box, counter

  for i = 1, PER_ROW * GRID_ROWS do
    local cell = Square(box, CELL)
    local column, line = (i - 1) % PER_ROW, math.floor((i - 1) / PER_ROW)
    cell:SetPoint("TOPLEFT", 4 + column * (CELL + GAP), -4 - line * (CELL + GAP))
    cell.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    cell.rank = cell:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    cell.rank:SetPoint("BOTTOMRIGHT", -2, 2)
    cell:SetScript("OnClick", function(self)
      if self.id == nil then return end
      ns.ToggleSetEntry(keyOf(), self.id)
      ns.RefreshOptions()
      ns.RefreshUI()
    end)
    cell:SetScript("OnEnter", CellTooltip)
    cell:SetScript("OnLeave", function() GameTooltip:Hide() end)
    g.cells[i] = cell
  end

  function g.Refresh()
    local key = keyOf()
    local candidates = ns.SetCandidates(key, ns.db.gridShowMissing)
    local lines = math.ceil(#candidates / PER_ROW)
    g.offset = math.max(0, math.min(g.offset, lines - GRID_ROWS))
    for i, cell in ipairs(g.cells) do
      local c = candidates[g.offset * PER_ROW + i]
      cell.id = c and c.id
      if c then
        local rank = ns.SetIndex(key, c.id)
        cell.icon:SetTexture(c.icon)
        cell.icon:SetDesaturated(not c.owned)
        cell.icon:SetAlpha(rank and 1 or 0.55)
        cell.border:SetShown(rank ~= nil)
        cell.rank:SetText(rank and tostring(rank) or "")
        cell:Show()
      else
        cell:Hide()
      end
    end
    local text = ""
    if #candidates == 0 then
      text = not ns.db.gridShowMissing and noneText() or L.GRID_EMPTY
    elseif lines > GRID_ROWS then
      text = L.SCROLL_HINT
    end
    counter:SetText(text)
    local rows = math.min(lines, GRID_ROWS)
    box:SetHeight(math.max(1, rows * (CELL + GAP) + 5))
    box:SetShown(rows > 0)
    local height = rows > 0 and rows * (CELL + GAP) + 5 or 0
    if text ~= "" then height = height + 22 end
    return height + 6
  end

  box:EnableMouseWheel(true)
  box:SetScript("OnMouseWheel", function(_, delta)
    g.offset = math.max(0, g.offset - delta)
    g.Refresh()
  end)
  return g
end

local function GridNone()
  if category == "TERRAIN" then return L.GRID_NONE_OWNED end
  if category == "ENEMY" then return L.GRID_NONE_ENEMY end
end

local function BuildFamilies(parent, y, x)
  local title = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  title:SetPoint("TOPLEFT", x + LEFT + 2, y)
  title:SetText(L.FAMILY_ITEMS)
  local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  local buttons = {}
  for _, key in ipairs(ns.FAMILY_ORDER) do
    local b = Square(parent, CELL)
    b.icon:SetTexture(ns.FAMILIES[key].icon)
    b.key = key
    b:SetScript("OnClick", function()
      family = key
      familyGrid.offset = 0
      ns.RefreshOptions()
    end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(ns.FAMILIES[key].name, 1, 1, 1)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    buttons[#buttons + 1] = b
  end
  familyGrid = BuildGrid(parent, y, x, function() return family end, function() return L.GRID_NONE_FAMILY end)
  local root = Root()
  root.familyTitle, root.familyButtons, root.familyLabel, root.familyGrid = title, buttons, label, familyGrid

  return function()
    local keys = category == "ENEMY" and ns.FamiliesOfType(enemy) or {}
    local listed = {}
    for _, key in ipairs(keys) do listed[key] = true end
    if #keys > 0 and not listed[family] then
      family = keys[1]
      familyGrid.offset = 0
    end
    title:SetShown(#keys > 0)
    label:SetShown(#keys > 0)
    local shown = 0
    for _, b in ipairs(buttons) do
      local visible = listed[b.key] == true
      b:SetShown(visible)
      if visible then
        local column, line = shown % PER_ROW, math.floor(shown / PER_ROW)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", title, "TOPLEFT", -2 + column * (CELL + GAP), -20 - line * (CELL + GAP))
        b.border:SetShown(b.key == family)
        shown = shown + 1
      end
    end
    if #keys == 0 then
      familyGrid.box:Hide()
      familyGrid.counter:SetText("")
      return 0
    end
    local below = -20 - math.ceil(shown / PER_ROW) * (CELL + GAP) + GAP
    label:ClearAllPoints()
    label:SetPoint("TOPLEFT", title, "TOPLEFT", 0, below - 8)
    label:SetText(L.LIST_OF:format(ns.FAMILIES[family].name))
    local top = below - 30
    familyGrid.box:ClearAllPoints()
    familyGrid.box:SetPoint("TOPLEFT", title, "TOPLEFT", -6, top)
    return -top + familyGrid.Refresh()
  end
end

local KEEP_SLOTS = { { "TRINKET", 13 }, { "TRINKET", 14 }, { "RING", 11 }, { "RING", 12 } }

local NEW_SET = "\001new"

local function SetChoices()
  local choices = { { value = "", text = L.NO_SET } }
  for _, set in ipairs(ns.EquipmentSets()) do
    choices[#choices + 1] = { value = set.name, text = set.name }
  end
  choices[#choices + 1] = { value = NEW_SET, text = L.SAVE_GEAR }
  return choices
end

local function SetIcon(name)
  for _, set in ipairs(ns.EquipmentSets()) do
    if set.name == name then return set.icon end
  end
end

local function NewSet(spec)
  local options = Root()
  local opened = ns.NewEquipmentSet(spec, function()
    options:Show()
    ns.RefreshOptions()
    ns.RefreshUI()
  end)
  if opened then
    GameTooltip:Hide()
    options:Hide()
  end
  ns.RefreshOptions()
  ns.RefreshUI()
end

local function Tip(owner, title, text)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(title, 1, 1, 1)
  GameTooltip:AddLine(text, 1, 0.82, 0, true)
  GameTooltip:Show()
end

local CARD_H = 46
local CARD_W = COLUMN - LEFT - 8
local KEEP = 28

local function BuildCard(spec)
  return function(parent, y, x)
    local card = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    card:SetPoint("TOPLEFT", x + LEFT - 4, y)
    card:SetSize(CARD_W, CARD_H)
    if card.SetBackdrop then
      card:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
      })
      card:SetBackdropColor(0, 0, 0, 0.35)
    end

    local icon = Square(card, 34)
    icon:SetPoint("LEFT", 6, 0)
    icon.border:SetColorTexture(0.4, 0.4, 0.4, 1)
    icon.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    icon:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    icon.plus = icon:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    icon.plus:SetPoint("CENTER", 0, 1)
    icon.plus:SetText("+")

    local title = card:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, -2)
    title:SetText(L.SPEC_SET:format(spec))

    local pick = CreateFrame("Button", nil, card)
    pick:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 4, 0)
    pick:SetHeight(16)
    pick:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    pick.text = pick:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    pick.text:SetPoint("LEFT", 4, 0)
    pick.text:SetJustifyH("LEFT")
    pick.text:SetWordWrap(false)

    local menu = ns.AttachMenu(pick, SetChoices, {
      get = function() return ns.Character().specs[spec].set or "" end,
      set = function(v)
        if v == NEW_SET then return NewSet(spec) end
        ns.Character().specs[spec].set = v ~= "" and v or nil
      end,
      onChange = function()
        ns.RefreshOptions()
        ns.RefreshUI()
      end,
    })
    pick:SetScript("OnEnter", function(self) Tip(self, L.SPEC_SET:format(spec), L.CHOOSE_SET_TIP) end)
    pick:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local squares = {}
    for i, entry in ipairs(KEEP_SLOTS) do
      local b = Square(card, KEEP)
      b:SetPoint("RIGHT", -8 - (4 - i) * (KEEP + GAP) - (i <= 2 and 8 or 0), 0)
      b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
      b.kind, b.slot = entry[1], entry[2]
      b:SetScript("OnClick", function(self)
        if not self.id then return end
        ns.SetKeptItem(spec, self.kind, self.id)
        ns.RefreshOptions()
      end)
      b:SetScript("OnEnter", function(self)
        CellTooltip(self)
        GameTooltip:AddLine(L.KEEP_TIP, 0.2, 1, 0.2, true)
        GameTooltip:Show()
      end)
      b:SetScript("OnLeave", function() GameTooltip:Hide() end)
      squares[i] = b
    end

    local root = Root()
    root.cards = root.cards or {}
    root.cards[spec] = { card = card, icon = icon, title = title, pick = pick, squares = squares,
                         menu = menu.menu, rows = menu.rows }

    icon:SetScript("OnClick", function()
      if ns.DefaultGear(spec) then menu.Open() else NewSet(spec) end
    end)
    icon:SetScript("OnEnter", function(self)
      local name = ns.DefaultGear(spec) and ns.Character().specs[spec].set
      if name then Tip(self, name, L.CHOOSE_SET_TIP) else Tip(self, L.SAVE_GEAR, L.SAVE_GEAR_TIP) end
    end)
    icon:SetScript("OnLeave", function() GameTooltip:Hide() end)

    return function()
      local name = ns.Character().specs[spec].set
      local gear = ns.DefaultGear(spec)
      if card.SetBackdropBorderColor then
        if ns.ActiveSpec() == spec then
          card:SetBackdropBorderColor(1, 0.82, 0, 0.9)
        else
          card:SetBackdropBorderColor(0.5, 0.5, 0.5, 0.8)
        end
      end
      icon.plus:SetShown(not gear)
      if gear then
        icon.icon:SetTexture(SetIcon(name) or "Interface\\Icons\\INV_Misc_QuestionMark")
        pick.text:SetText(name)
        pick.text:SetTextColor(1, 1, 1)
      else
        icon.icon:SetColorTexture(0, 0, 0, 0.6)
        pick.text:SetText(L.NO_SET_WARN)
        pick.text:SetTextColor(1, 0.6, 0.2)
      end
      local shown = false
      for _, b in ipairs(squares) do
        local id = gear and gear[b.slot]
        b.id = id
        if id then
          local _, texture = ns.ItemDisplay(id)
          local keep = ns.KeptItem(spec, b.kind) == id
          b.icon:SetTexture(texture)
          b.icon:SetAlpha(keep and 1 or 0.55)
          b.border:SetShown(keep)
          b:Show()
          shown = true
        else
          b:Hide()
        end
      end
      local width = shown and CARD_W - 46 - 4 * (KEEP + GAP) - 24 or CARD_W - 54
      pick:SetWidth(width)
      pick.text:SetWidth(width - 6)
    end
  end
end

local swatches = {}

function ns.ColorSwatch(key) return swatches[key] end

local function Hex(r, g, b)
  local function Byte(v) return math.max(0, math.min(255, math.floor((tonumber(v) or 0) * 255 + 0.5))) end
  return string.format("%02X%02X%02X", Byte(r), Byte(g), Byte(b))
end

local function ColorChanged()
  ns.RefreshUI()
  ns.RefreshOptions()
end

local function PickColor(key)
  local picker = ColorPickerFrame
  if type(picker) ~= "table" or not picker.GetColorRGB then return end
  local old = ns.db[key]
  local r, g, b = ns.ColorRGB(old, ns.DEFAULTS[key])
  local function Apply()
    ns.db[key] = Hex(picker:GetColorRGB())
    ColorChanged()
  end
  local function Cancel()
    ns.db[key] = old
    ColorChanged()
  end
  if picker.SetupColorPickerAndShow then
    picker:SetupColorPickerAndShow({ r = r, g = g, b = b, hasOpacity = false, swatchFunc = Apply, cancelFunc = Cancel })
  else
    picker.hasOpacity, picker.opacityFunc = false, nil
    picker.func, picker.cancelFunc = Apply, Cancel
    picker.previousValues = { r = r, g = g, b = b }
    picker:SetColorRGB(r, g, b)
    if ShowUIPanel then ShowUIPanel(picker) else picker:Show() end
  end
  if picker.Raise then picker:Raise() end
end

local function ColorRow(key, label)
  return function(parent, y, x)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("TOPLEFT", x + 20, y - 4)
    fs:SetText(label)
    local swatch = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    swatch:SetSize(40, 16)
    swatch:SetPoint("TOPLEFT", x + COLUMN - 175, y - 3)
    if swatch.SetBackdrop then
      swatch:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 8 })
      swatch:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    end
    swatch.color = swatch:CreateTexture(nil, "ARTWORK")
    swatch.color:SetPoint("TOPLEFT", 3, -3)
    swatch.color:SetPoint("BOTTOMRIGHT", -3, 3)
    swatch.label = fs
    swatch:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    swatch:SetScript("OnClick", function(_, button)
      if button == "RightButton" then
        ns.db[key] = ns.DEFAULTS[key]
        ColorChanged()
      else
        PickColor(key)
      end
    end)
    swatch:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(label, 1, 1, 1)
      GameTooltip:AddLine(L.COLOR_TIP, 0.6, 0.6, 0.6, true)
      GameTooltip:Show()
    end)
    swatch:SetScript("OnLeave", function() GameTooltip:Hide() end)
    swatches[key] = swatch
    return function()
      swatch.color:SetColorTexture(ns.ColorRGB(ns.db[key], ns.DEFAULTS[key]))
    end
  end
end

ns.DefineOptions(function(o)
  local refresh = { onChange = function() ns.RefreshUI() end }
  local percent = function(v) return v .. "%" end
  local typeSub = { onChange = refresh.onChange, indent = 20, enabled = function() return ns.db.showMonsterTypes end }
  local itemSub = { onChange = refresh.onChange, indent = 20, enabled = function() return ns.db.showItems end }
  o:Tab(L.SECTION_WINDOW)
  o:Header(L.SECTION_GENERAL)
  o:Checkbox("showBiome", L.SHOW_BIOME, nil, refresh)
  o:Checkbox("locked", L.LOCK_WINDOWS, nil, refresh)
  o:Checkbox("minimapButton", L.MINIMAP_BUTTON, nil, { onChange = function() ns.RefreshMinimap() end })
  o:Checkbox("chatMessages", L.CHAT_MESSAGES, L.CHAT_MESSAGES_TIP)
  o:Checkbox("noticePlacing", L.MOVE_NOTICE, L.MOVE_NOTICE_TIP, {
    get = function() return ns.PlacingNotice() end,
    set = function(on) ns.PlaceNotice(on) end,
  })
  o:Header(L.SECTION_DISPLAY)
  o:Dropdown("layout", L.LAYOUT, {
    { value = "WINDOW", text = L.LAYOUT_WINDOW },
    { value = "HORIZONTAL", text = L.MODE_HORIZONTAL },
    { value = "VERTICAL", text = L.MODE_VERTICAL },
  }, refresh)
  o:Checkbox("showNames", L.SHOW_NAMES, L.SHOW_NAMES_TIP, {
    onChange = refresh.onChange,
    enabled = function() return ns.db.layout == "WINDOW" end,
  })
  o:Header(L.SECTION_CONTENT)
  o:Checkbox("showPlace", L.SHOW_PLACE, L.SHOW_PLACE_TIP, refresh)
  o:Checkbox("showMonsterTypes", L.SHOW_MONSTER_TYPES, nil, refresh)
  o:Checkbox("showPresence", L.SHOW_PRESENCE, nil, typeSub)
  o:Checkbox("topMonsterTypes", L.TOP_MONSTER_TYPES, nil, typeSub)
  o:Dropdown("itemView", L.ITEMS_SHOWN, {
    { value = "NONE", text = L.ITEMS_NONE },
    { value = "CHANGES", text = L.ITEMS_CHANGES },
    { value = "ALL", text = L.ITEMS_ALL },
  }, {
    onChange = refresh.onChange,
    tooltip = L.ITEMS_SHOWN_TIP,
    get = function() return ns.db.showItems and ns.db.itemView or "NONE" end,
    set = function(value)
      ns.db.showItems = value ~= "NONE"
      if value ~= "NONE" then ns.db.itemView = value end
    end,
  })
  o:Checkbox("showMonsterItems", L.SHOW_MONSTER_ITEMS, nil, itemSub)
  o:Checkbox("showFamilyItems", L.SHOW_FAMILY_ITEMS, nil, itemSub)
  o:Checkbox("showDefaultItems", L.SHOW_DEFAULT_ITEMS, nil, itemSub)
  o:Header(L.SECTION_REPORT)
  o:Checkbox("reportUnknown", L.REPORT_UNKNOWN, L.REPORT_UNKNOWN_TIP, {
    onChange = function(on) if on then ns.NoteUnknownPlace() end end,
  })

  o:Column()
  o:Header(L.SECTION_CLICKS)
  o:Checkbox("itemTooltip", L.ITEM_TOOLTIP_OPTION)
  o:Dropdown("clickMode", L.CLICK_MODE, {
    { value = "BUTTONS", text = L.CLICK_BUTTONS },
    { value = "MENU", text = L.CLICK_MENU },
  })
  o:Header(L.SECTION_STYLE)
  o:Dropdown("frameStrata", L.WINDOW_LAYER, {
    { value = "BACKGROUND", text = L.LAYER_BACKGROUND },
    { value = "LOW", text = L.LAYER_LOW },
    { value = "MEDIUM", text = L.LAYER_MEDIUM },
    { value = "HIGH", text = L.LAYER_HIGH },
    { value = "DIALOG", text = L.LAYER_TOP },
  }, refresh)
  o:Slider("iconSize", L.ICON_SIZE, 16, 48, 2, refresh)
  o:Dropdown("font", L.FONT, ns.FontChoices, {
    onChange = refresh.onChange,
    preview = function(fs, choice) pcall(fs.SetFont, fs, ns.FontFile(choice.value), 12, "") end,
  })
  o:Slider("fontSize", L.FONT_SIZE, 8, 20, 1, refresh)
  o:Slider("scale", L.SCALE, 50, 200, 5, { onChange = refresh.onChange, format = percent })
  o:Slider("bgTransparency", L.BG_TRANSPARENCY, 0, 100, 5, { onChange = refresh.onChange, format = percent })
  o:Custom(26, ColorRow("bgColor", L.BG_COLOR))
  o:Custom(26, ColorRow("borderColor", L.BORDER_COLOR))

  o:Tab(L.SECTION_EQUIPMENT)
  o:Header(L.SECTION_LISTS)
  o:Hint(L.LISTS_HINT)
  o:Checkbox("gridShowMissing", L.SHOW_MISSING)
  o:Space(6)
  o:Custom(46, BuildCategories)
  o:Custom(CELL + 60, BuildSelector)
  o:Custom(GRID_ROWS * (CELL + GAP) + 28, function(parent, y, x)
    grid = BuildGrid(parent, y, x, CurrentKey, GridNone)
    Root().grid = grid
    return grid.Refresh
  end)
  o:Custom(0, BuildFamilies)

  o:Column()
  o:Header(L.SECTION_DEFAULT)
  o:Hint(L.DEFAULT_HINT)
  for spec = 1, 2 do
    o:Custom(CARD_H + 6, BuildCard(spec))
  end
end, { columnWidth = COLUMN })

ns.On("BAG_UPDATE_DELAYED", function() ns.RefreshOptions() end)
