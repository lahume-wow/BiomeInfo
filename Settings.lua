local _, ns = ...
local L = ns.L

local COLUMN = 380
local CELL = 32
local GAP = 3
local PER_ROW = 10
local GRID_ROWS = 4
local LEFT = 18

local selected = ns.BIOME_ORDER[1]
local grid

local function SetName(key)
  return ns.BIOMES[key].name
end

local function SetIcon(key)
  return ns.BIOMES[key].icon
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

local function BuildSelector(parent, y, x)
  local left = x + LEFT
  local buttons = {}
  local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  label:SetPoint("TOPLEFT", left + 2, y - CELL - 8)

  local function Refresh()
    for _, b in ipairs(buttons) do b.border:SetShown(b.key == selected) end
    label:SetText(L.LIST_OF:format(SetName(selected)))
  end

  for i, key in ipairs(ns.BIOME_ORDER) do
    local b = Square(parent, CELL)
    b:SetPoint("TOPLEFT", left + (i - 1) * (CELL + GAP), y)
    b.icon:SetTexture(SetIcon(key))
    b.key = key
    b:SetScript("OnClick", function()
      selected = key
      if grid then grid.offset = 0 end
      ns.RefreshOptions()
    end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(SetName(key), 1, 1, 1)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    buttons[i] = b
  end
  parent.setButtons = buttons
  parent.setLabel = label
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

local function BuildGrid(parent, y, x)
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
      ns.ToggleSetEntry(selected, self.id)
      ns.RefreshOptions()
    end)
    cell:SetScript("OnEnter", CellTooltip)
    cell:SetScript("OnLeave", function() GameTooltip:Hide() end)
    g.cells[i] = cell
  end

  function g.Refresh()
    local candidates = ns.SetCandidates(selected, ns.db.gridShowMissing)
    local lines = math.ceil(#candidates / PER_ROW)
    g.offset = math.max(0, math.min(g.offset, lines - GRID_ROWS))
    for i, cell in ipairs(g.cells) do
      local c = candidates[g.offset * PER_ROW + i]
      cell.id = c and c.id
      if c then
        local rank = ns.SetIndex(selected, c.id)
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
      text = ns.db.gridShowMissing and L.GRID_EMPTY or L.GRID_NONE_OWNED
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
  parent.grid = g
  return g
end

local KEEP_SLOTS = { { "TRINKET", 13 }, { "TRINKET", 14 }, { "RING", 11 }, { "RING", 12 } }

local function SetChoices()
  local choices = { { value = "", text = L.NO_SET } }
  for _, set in ipairs(ns.EquipmentSets()) do
    choices[#choices + 1] = { value = set.name, text = set.name }
  end
  return choices
end

local function BuildKeep(spec)
  return function(parent, y, x)
    local left = x + LEFT + 2
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    label:SetPoint("TOPLEFT", left, y - 2)
    local squares = {}
    for i, entry in ipairs(KEEP_SLOTS) do
      local b = Square(parent, CELL)
      b:SetPoint("TOPLEFT", left + (i - 1) * (CELL + GAP) + (i > 2 and 12 or 0), y - 18)
      b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
      b.kind, b.slot = entry[1], entry[2]
      b:SetScript("OnClick", function(self)
        if not self.id then return end
        ns.SetKeptItem(spec, self.kind, self.id)
        ns.RefreshOptions()
      end)
      b:SetScript("OnEnter", CellTooltip)
      b:SetScript("OnLeave", function() GameTooltip:Hide() end)
      squares[i] = b
    end
    parent.keep = parent.keep or {}
    parent.keep[spec] = { label = label, squares = squares }

    return function()
      local gear = ns.DefaultGear(spec)
      local text = ""
      if gear then
        text = L.KEEP_WITH_BIOME
      elseif spec == 1 and #ns.EquipmentSets() == 0 then
        text = L.NO_SETS
      end
      label:SetText(text)
      local shown = false
      for _, b in ipairs(squares) do
        local id = gear and gear[b.slot]
        b.id = id
        if id then
          local _, icon = ns.ItemDisplay(id)
          local keep = ns.KeptItem(spec, b.kind) == id
          b.icon:SetTexture(icon)
          b.icon:SetAlpha(keep and 1 or 0.55)
          b.border:SetShown(keep)
          b:Show()
          shown = true
        else
          b:Hide()
        end
      end
      if shown then return CELL + 24 end
      if text ~= "" then return 20 end
      return 0
    end
  end
end

ns.DefineOptions(function(o)
  local refresh = { onChange = function() ns.RefreshUI() end }
  local percent = function(v) return v .. "%" end
  o:Header(L.SECTION_WINDOW)
  o:Checkbox("showBiome", L.SHOW_BIOME, nil, refresh)
  o:Checkbox("showZone", L.SHOW_ZONE, nil, refresh)
  o:Checkbox("showSubzone", L.SHOW_SUBZONE, nil, refresh)
  o:Checkbox("showBiomeNames", L.SHOW_BIOME_NAMES, nil, refresh)
  o:Checkbox("showItems", L.SHOW_ITEMS, nil, refresh)
  o:Checkbox("showDefaultItems", L.SHOW_DEFAULT_ITEMS, nil, refresh)
  o:Checkbox("itemNames", L.ITEM_NAMES, nil, refresh)
  o:Checkbox("locked", L.LOCK_WINDOWS, nil, refresh)
  o:Checkbox("minimapButton", L.MINIMAP_BUTTON, nil, { onChange = function() ns.RefreshMinimap() end })
  o:Checkbox("itemTooltip", L.ITEM_TOOLTIP_OPTION)
  o:Dropdown("clickMode", L.CLICK_MODE, {
    { value = "BUTTONS", text = L.CLICK_BUTTONS },
    { value = "MENU", text = L.CLICK_MENU },
  })
  o:Slider("iconSize", L.ICON_SIZE, 16, 48, 2, refresh)
  o:Dropdown("font", L.FONT, ns.FontChoices, {
    onChange = refresh.onChange,
    preview = function(fs, choice) pcall(fs.SetFont, fs, ns.FontFile(choice.value), 12, "") end,
  })
  o:Slider("fontSize", L.FONT_SIZE, 8, 20, 1, refresh)
  o:Slider("scale", L.SCALE, 50, 200, 5, { onChange = refresh.onChange, format = percent })
  o:Slider("bgTransparency", L.BG_TRANSPARENCY, 0, 100, 5, { onChange = refresh.onChange, format = percent })

  o:Column()
  o:Header(L.SECTION_EQUIPMENT)
  o:Checkbox("autoEquip", L.AUTO_EQUIP, L.AUTO_EQUIP_TIP, { onChange = ns.SetAutoEquip })
  o:Checkbox("gridShowMissing", L.SHOW_MISSING)
  o:Space(4)
  o:Custom(CELL + 30, BuildSelector)
  o:Custom(GRID_ROWS * (CELL + GAP) + 28, function(parent, y, x)
    grid = BuildGrid(parent, y, x)
    return grid.Refresh
  end)

  o:Header(L.SECTION_DEFAULT)
  o:Hint(L.DEFAULT_HINT)
  for spec = 1, 2 do
    o:Dropdown("defaultSet" .. spec, L.SPEC_SET:format(spec), SetChoices, {
      get = function() return ns.Character().specs[spec].set or "" end,
      set = function(v) ns.Character().specs[spec].set = v ~= "" and v or nil end,
      onChange = function()
        ns.RefreshOptions()
        ns.RefreshUI()
      end,
    })
    o:Custom(CELL + 24, BuildKeep(spec))
  end
end, { columnWidth = COLUMN })

ns.On("BAG_UPDATE_DELAYED", function() ns.RefreshOptions() end)
