local _, ns = ...
local L = ns.L

local LEFT = 18
local TILE_W, TILE_H, TILE_GAP = 82, 58, 6
local SMALL_W = 64
local ART_W, ART_H, ART_GAP = 40, 22, 3
local ROW_H = 18 + TILE_H + 6
local PREVIEW_W = 342
local GOLD = { 0.75, 0.62, 0.35 }
local GRAY = { 0.35, 0.35, 0.35 }
local RED = { 0.89, 0.29, 0.29 }
local BACKDROP = {
  bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  tile = true, tileSize = 16, edgeSize = 10,
  insets = { left = 2, right = 2, top = 2, bottom = 2 },
}
local RIGHT, LEFTWARD, UP, DOWN = 0, math.pi, math.pi / 2, -math.pi / 2

local tab = {}

local function Changed()
  ns.RefreshUI()
  ns.ReanchorWindow()
  ns.RefreshOptions()
end

local function Backdrop(frame, color, alpha)
  if not frame.SetBackdrop then return end
  frame:SetBackdrop(BACKDROP)
  frame:SetBackdropColor(0, 0, 0, alpha or 0.5)
  frame:SetBackdropBorderColor(color[1], color[2], color[3], 1)
end

local function Box(parent)
  local box = {}
  for i = 1, 4 do box[i] = parent:CreateTexture(nil, "ARTWORK") end
  function box.Set(x, y, w, h, color, alpha)
    local edges = { { x, y, w, 1 }, { x, y + h - 1, w, 1 }, { x, y, 1, h }, { x + w - 1, y, 1, h } }
    for i, edge in ipairs(edges) do
      local t = box[i]
      t:ClearAllPoints()
      t:SetPoint("TOPLEFT", parent, "TOPLEFT", edge[1], -edge[2])
      t:SetSize(math.max(1, edge[3]), math.max(1, edge[4]))
      t:SetColorTexture(color[1], color[2], color[3], alpha or 1)
      t:Show()
    end
  end
  function box.Hide()
    for i = 1, 4 do box[i]:Hide() end
  end
  return box
end

local function Arrow(texture, angle, color)
  texture:SetTexture(ns.ARROW_ICON)
  pcall(texture.SetRotation, texture, angle)
  texture:SetVertexColor(color[1], color[2], color[3], 1)
  texture:Show()
end

local function Tile(parent, width)
  width = width or TILE_W
  local b = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  b:SetSize(width, TILE_H)
  Backdrop(b, GRAY)
  b.art = CreateFrame("Frame", nil, b)
  b.art:SetSize(ART_W, ART_H)
  b.box = Box(b.art)
  b.box2 = Box(b.art)
  b.arrows = { b.art:CreateTexture(nil, "ARTWORK"), b.art:CreateTexture(nil, "ARTWORK") }
  for _, arrow in ipairs(b.arrows) do arrow:SetSize(16, 16) end
  b.icons = {}
  for i = 1, 4 do b.icons[i] = b.art:CreateTexture(nil, "ARTWORK") end
  b.dots = {}
  for i = 1, 3 do
    b.dots[i] = b.art:CreateTexture(nil, "OVERLAY")
    b.dots[i]:SetTexture(ns.DOT_ICON)
    b.dots[i]:SetVertexColor(1, 0.82, 0, 1)
  end
  b.letter = b.art:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  b.letter:SetPoint("CENTER")
  b.check = b:CreateTexture(nil, "OVERLAY")
  b.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  b.check:SetSize(14, 14)
  b.check:SetPoint("TOPRIGHT", 0, 0)
  b.check:Hide()
  b.label = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  b.label:SetWidth(width - 6)
  pcall(b.label.SetMaxLines, b.label, 2)
  return b
end

local function CenterTile(b)
  local textH = math.ceil(b.label:GetStringHeight() or 0)
  if textH < 10 then textH = 12 end
  local top = math.floor((TILE_H - ART_H - ART_GAP - textH) / 2 + 0.5)
  b.art:ClearAllPoints()
  b.art:SetPoint("TOP", 0, -top)
  b.label:ClearAllPoints()
  b.label:SetPoint("TOP", b.art, "BOTTOM", 0, -ART_GAP)
end

local function Clear(b)
  b.box.Hide()
  b.box2.Hide()
  for _, arrow in ipairs(b.arrows) do arrow:Hide() end
  for _, icon in ipairs(b.icons) do icon:Hide() end
  for _, dot in ipairs(b.dots) do dot:Hide() end
  b.letter:Hide()
end

local function Icons(...)
  local list = { ... }
  return function(b)
    Clear(b)
    for i, spec in ipairs(list) do
      local icon = b.icons[i]
      icon:SetTexture(spec[1])
      icon:ClearAllPoints()
      icon:SetPoint("CENTER", b.art, "CENTER", spec[2] or 0, spec[3] or 0)
      icon:SetSize(spec[4] or 20, spec[4] or 20)
      icon:Show()
    end
  end
end

local function Presence(b)
  Icons({ ns.CREATURES.BEAST.icon, 0, 3, 16 })(b)
  for i, dot in ipairs(b.dots) do
    dot:ClearAllPoints()
    dot:SetPoint("CENTER", b.art, "CENTER", (i - 2) * 6, -9)
    dot:SetSize(4, 4)
    dot:Show()
  end
end

local function Lines(b)
  Clear(b)
  b.box.Set(4, 5, 32, 5, GOLD)
  b.box2.Set(4, 13, 22, 4, GRAY)
end

local function NameLines(b)
  Clear(b)
  local icon = b.icons[1]
  icon:SetTexture(ns.BIOMES.FOREST.icon)
  icon:ClearAllPoints()
  icon:SetPoint("LEFT", b.art, "LEFT", 0, 0)
  icon:SetSize(18, 18)
  icon:Show()
  b.box.Set(22, 7, 18, 3, GOLD)
  b.box2.Set(22, 13, 12, 3, GRAY)
end

local function Shape(w, h)
  return function(b)
    Clear(b)
    b.box.Set(math.floor((ART_W - w) / 2), math.floor((ART_H - h) / 2), w, h, GOLD)
  end
end

local function DoubleShape(b)
  Clear(b)
  b.box.Set(2, 2, 36, 8, GOLD)
  b.box2.Set(2, 12, 26, 8, GOLD)
end

local function Arrows(...)
  local list = { ... }
  return function(b)
    Clear(b)
    for i, spec in ipairs(list) do
      local arrow = b.arrows[i]
      arrow:ClearAllPoints()
      arrow:SetPoint("CENTER", b.art, "CENTER", spec[2] or 0, spec[3] or 0)
      Arrow(arrow, spec[1], GOLD)
    end
  end
end

local function Auto(b)
  Clear(b)
  b.letter:SetText("A")
  b.letter:Show()
end

local function Horizontal()
  return ns.db.layout == "HORIZONTAL" or ns.db.layout == "DOUBLE"
end

local function Bar()
  return ns.db.layout ~= "WINDOW"
end

local function Shapes()
  return {
    { value = "WINDOW", text = L.LAYOUT_WINDOW, draw = Shape(24, 18) },
    { value = "HORIZONTAL", text = L.MODE_HORIZONTAL, draw = Shape(36, 9) },
    { value = "DOUBLE", text = L.MODE_DOUBLE, draw = DoubleShape },
    { value = "VERTICAL", text = L.MODE_VERTICAL, draw = Shape(9, 22) },
  }
end

local function Growths()
  if Horizontal() then
    return {
      { value = "AUTO", text = L.AUTO_TILE, draw = Auto },
      { value = "RIGHT", text = L.GROW_RIGHT, draw = Arrows({ RIGHT }) },
      { value = "LEFT", text = L.GROW_LEFT, draw = Arrows({ LEFTWARD }) },
      { value = "CENTER", text = L.GROW_BOTH, draw = Arrows({ LEFTWARD, -9 }, { RIGHT, 9 }) },
    }
  end
  return {
    { value = "AUTO", text = L.AUTO_TILE, draw = Auto },
    { value = "DOWN", text = L.GROW_DOWN, draw = Arrows({ DOWN }) },
    { value = "UP", text = L.GROW_UP, draw = Arrows({ UP }) },
    { value = "CENTER", text = L.GROW_BOTH, draw = Arrows({ UP, 0, 6 }, { DOWN, 0, -6 }) },
  }
end

local function Readings()
  if ns.db.layout == "VERTICAL" then
    return {
      { value = "AUTO", text = L.AUTO_TILE, draw = Auto },
      { value = "NORMAL", text = L.READING_TTB, draw = Arrows({ DOWN }) },
      { value = "REVERSED", text = L.READING_BTT, draw = Arrows({ UP }) },
    }
  end
  return {
    { value = "AUTO", text = L.AUTO_TILE, draw = Auto },
    { value = "NORMAL", text = L.READING_LTR, draw = Arrows({ RIGHT }) },
    { value = "REVERSED", text = L.READING_RTL, draw = Arrows({ LEFTWARD }) },
  }
end

local function GrowKey()
  return Horizontal() and "growX" or "growY"
end

local function TileTip(owner, title, detail, enabled, why)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(title, 1, 1, 1, 1, true)
  if detail then GameTooltip:AddLine(detail, nil, nil, nil, true) end
  if why and enabled and not enabled() then GameTooltip:AddLine(why(), 1, 0.5, 0.25, true) end
  GameTooltip:Show()
end

local function Hoverable(b, show)
  pcall(b.SetMotionScriptsWhileDisabled, b, true)
  b:SetScript("OnEnter", show)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function TileRow(name, title, tip, choices, get, set, enabled, why)
  return function(parent, y, x)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", x + LEFT, y)
    label:SetText(title)
    local row = { label = label }
    for i = 1, 4 do
      local b = Tile(parent)
      b:SetPoint("TOPLEFT", x + LEFT + (i - 1) * (TILE_W + TILE_GAP), y - 18)
      b:SetScript("OnClick", function(self)
        if self.value == nil or (enabled and not enabled()) then return end
        set(self.value)
        Changed()
      end)
      Hoverable(b, function(self) TileTip(self, title, tip, enabled, why) end)
      row[i] = b
    end
    tab[name] = row
    return function()
      local list = choices()
      local on = not enabled or enabled()
      if on then label:SetTextColor(1, 0.82, 0) else label:SetTextColor(0.5, 0.5, 0.5) end
      for i, b in ipairs(row) do
        local choice = list[i]
        b.value = choice and choice.value
        b:SetShown(choice ~= nil)
        if choice then
          b.label:SetText(choice.text)
          CenterTile(b)
          choice.draw(b)
          b.selected = choice.value == get()
          Backdrop(b, b.selected and GOLD or GRAY, b.selected and 0.75 or 0.5)
          b:SetEnabled(on)
          b:SetAlpha(on and 1 or 0.4)
        end
      end
    end
  end
end

local function ToggleRow(name, title, toggles, width)
  return function(parent, y, x)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", x + LEFT, y)
    label:SetText(title)
    local row = { label = label }
    for i, toggle in ipairs(toggles) do
      local b = Tile(parent, width)
      b:SetPoint("TOPLEFT", x + LEFT + (i - 1) * (width + TILE_GAP), y - 18)
      b.key = toggle.key
      b:SetScript("OnClick", function()
        if toggle.enabled and not toggle.enabled() then return end
        ns.db[toggle.key] = not ns.db[toggle.key]
        ns.RefreshUI()
        ns.RefreshOptions()
      end)
      Hoverable(b, function(self) TileTip(self, toggle.tip, toggle.detail, toggle.enabled, toggle.why) end)
      row[i] = b
    end
    tab[name] = row
    return function()
      for i, b in ipairs(row) do
        local toggle = toggles[i]
        local on = not toggle.enabled or toggle.enabled()
        b.label:SetText(toggle.text)
        CenterTile(b)
        toggle.draw(b)
        b.selected = ns.db[toggle.key] and true or false
        b.check:SetShown(b.selected)
        Backdrop(b, b.selected and GOLD or GRAY, b.selected and 0.75 or 0.5)
        b:SetEnabled(on)
        b:SetAlpha(on and 1 or 0.4)
      end
    end
  end
end

local function Types() return ns.db.showMonsterTypes end
local function ItemsOn() return ns.db.showItems end

local function ShapeName()
  for _, shape in ipairs(Shapes()) do
    if shape.value == ns.db.layout then return shape.text end
  end
  return ns.db.layout
end

local function OnlyWindow() return L.DISABLED_SHAPE:format(ShapeName()) end
local function NeedsTypes() return L.DISABLED_NEEDS:format(L.TILE_TYPES) end
local function NeedsItems() return L.DISABLED_CHOICE:format(L.ITEMS_SHOWN, L.ITEMS_NONE) end
local function OnlyBars() return L.DISABLED_SHAPE:format(L.LAYOUT_WINDOW) end

local function ShowToggles()
  return {
    { key = "showNames", text = L.TILE_NAMES, tip = L.SHOW_NAMES, detail = L.SHOW_NAMES_TIP, draw = NameLines,
      enabled = function() return ns.db.layout == "WINDOW" end, why = OnlyWindow },
    { key = "showPlace", text = L.TILE_PLACE, tip = L.SHOW_PLACE, detail = L.SHOW_PLACE_TIP, draw = Lines },
    { key = "showMonsterTypes", text = L.TILE_TYPES, tip = L.SHOW_MONSTER_TYPES,
      draw = Icons({ ns.CREATURES.BEAST.icon, -10, 0, 18 }, { ns.CREATURES.UNDEAD.icon, 10, 0, 18 }) },
    { key = "showPresence", text = L.TILE_PRESENCE, tip = L.SHOW_PRESENCE, draw = Presence, enabled = Types,
      why = NeedsTypes },
    { key = "topMonsterTypes", text = L.TILE_TOP3, tip = L.TOP_MONSTER_TYPES, enabled = Types, why = NeedsTypes,
      draw = Icons({ ns.CREATURES.BEAST.icon, -13, 0, 12 }, { ns.CREATURES.UNDEAD.icon, 0, 0, 12 },
        { ns.CREATURES.HUMANOID.icon, 13, 0, 12 }) },
  }
end

local function ExtraToggles()
  return {
    { key = "showMonsterItems", text = L.TILE_VS_TYPES, tip = L.SHOW_MONSTER_ITEMS, enabled = ItemsOn, why = NeedsItems,
      draw = Icons({ ns.CREATURES.BEAST.icon, -8, 0, 18 }, { "Interface\\Icons\\INV_Sword_04", 10, -4, 14 }) },
    { key = "showFamilyItems", text = L.TILE_VS_FAMILIES, tip = L.SHOW_FAMILY_ITEMS, enabled = ItemsOn, why = NeedsItems,
      draw = Icons({ ns.FAMILIES.DINOSAUR.icon, -8, 0, 18 }, { "Interface\\Icons\\INV_Sword_04", 10, -4, 14 }) },
    { key = "showDefaultItems", text = L.TILE_PUT_BACK, tip = L.SHOW_DEFAULT_ITEMS, enabled = ItemsOn, why = NeedsItems,
      draw = Icons({ ns.BACK_ICON, -9, 0, 14 }, { "Interface\\Icons\\INV_Jewelry_Necklace_07", 9, 0, 18 }) },
  }
end

local function Empty(b)
  Clear(b)
  b.box.Set(6, 2, 28, 18, GRAY)
end

local function ItemChoices()
  return {
    { value = "NONE", text = L.ITEMS_NONE, draw = Empty },
    { value = "CHANGES", text = L.ITEMS_CHANGES,
      draw = Icons({ ns.ARROW_ICON, -10, 0, 12 }, { "Interface\\Icons\\INV_Jewelry_Ring_03", 8, 0, 18 }) },
    { value = "ALL", text = L.ITEMS_ALL,
      draw = Icons({ "Interface\\Icons\\INV_Jewelry_Ring_03", -14, 0, 14 }, { "Interface\\Icons\\INV_Sword_04", 0, 0, 14 },
        { "Interface\\Icons\\INV_Misc_Bag_08", 14, 0, 14 }) },
  }
end

local function Edge(hx, vy)
  if Horizontal() then
    return ({ [0] = L.EDGE_LEFT, [1] = L.EDGE_MIDDLE, [2] = L.EDGE_RIGHT })[hx]
  end
  return ({ [0] = L.EDGE_TOP, [1] = L.EDGE_MIDDLE, [2] = L.EDGE_BOTTOM })[vy]
end

local function Caption(parent, y, x)
  local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", x + LEFT, y - 4)
  fs:SetWidth(4 * TILE_W + 3 * TILE_GAP)
  fs:SetJustifyH("LEFT")
  tab.caption = fs
  return function()
    local hx, vy = ns.FixedPoint()
    local auto = ns.db[GrowKey()] == "AUTO"
    local text = (auto and L.FIXED_AUTO or L.FIXED_SET):format(Edge(hx, vy))
    if Bar() and ns.ReadingReversed() then text = text .. " " .. L.READING_REVERSED end
    fs:SetText(text)
  end
end

local function Line(parent)
  local t = parent:CreateTexture(nil, "BORDER")
  t:SetColorTexture(1, 1, 1, 0.18)
  return t
end

local function Preview(parent, y, x)
  local title = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  title:SetPoint("TOPLEFT", x + LEFT, y)
  title:SetText(L.PREVIEW)
  local screen = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  screen:SetPoint("TOPLEFT", x + LEFT, y - 18)
  screen:SetSize(PREVIEW_W, math.floor(PREVIEW_W * 9 / 16))
  Backdrop(screen, GRAY, 0.8)
  screen:RegisterForClicks("LeftButtonUp")
  screen.thirds = { Line(screen), Line(screen), Line(screen), Line(screen) }
  screen.fill = screen:CreateTexture(nil, "ARTWORK")
  screen.fill:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.3)
  screen.box = Box(screen)
  screen.dot = screen:CreateTexture(nil, "OVERLAY")
  screen.dot:SetTexture(ns.DOT_ICON)
  screen.dot:SetVertexColor(RED[1], RED[2], RED[3], 1)
  screen.dot:SetSize(9, 9)
  screen.arrows = { screen:CreateTexture(nil, "OVERLAY"), screen:CreateTexture(nil, "OVERLAY") }
  for _, arrow in ipairs(screen.arrows) do arrow:SetSize(14, 14) end
  local hint = parent:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  hint:SetPoint("TOPLEFT", screen, "BOTTOMLEFT", 0, -4)
  hint:SetText(L.PREVIEW_HINT)
  tab.preview = screen

  function screen.PlaceAt(fx, fy)
    local left, _, _, _, screenWidth, screenHeight = ns.WindowRect()
    if not left or screenWidth == 0 then return end
    ns.PlaceWindowAt(fx * screenWidth, fy * screenHeight)
    ns.RefreshOptions()
  end

  local function Cursor()
    local cx, cy = GetCursorPosition()
    local scale = screen:GetEffectiveScale() or 1
    local left, bottom = screen:GetLeft(), screen:GetBottom()
    if not (cx and left and bottom) then return nil end
    return (cx / scale - left) / screen:GetWidth(), (cy / scale - bottom) / screen:GetHeight()
  end

  screen:SetScript("OnClick", function(self)
    local fx, fy = Cursor()
    if fx then self.PlaceAt(fx, fy) end
  end)

  local Refresh
  local handle = CreateFrame("Button", nil, screen)
  handle:SetFrameLevel((screen:GetFrameLevel() or 0) + 2)
  handle:RegisterForClicks("LeftButtonUp")
  screen.handle = handle

  function screen.StartDrag(fx, fy)
    local left, bottom, _, _, screenWidth, screenHeight = ns.WindowRect()
    if not (left and fx) or screenWidth == 0 then return end
    screen.grab = { fx * screenWidth - left, fy * screenHeight - bottom, fx, fy }
    screen.moved = false
  end

  function screen.DragTo(fx, fy)
    local left, _, w, h, screenWidth, screenHeight = ns.WindowRect()
    local grab = screen.grab
    if not (grab and left and fx) then return end
    if not screen.moved and math.abs((fx - grab[3]) * PREVIEW_W) < 2 and math.abs((fy - grab[4]) * PREVIEW_W) < 2 then
      return
    end
    screen.moved = true
    local x = math.max(0, math.min(screenWidth - w, fx * screenWidth - grab[1]))
    local y = math.max(0, math.min(screenHeight - h, fy * screenHeight - grab[2]))
    ns.MoveWindow(x, y)
    Refresh()
  end

  function screen.StopDrag()
    if not screen.grab then return end
    screen.grab = nil
    if not screen.moved then return end
    ns.ReanchorWindow()
    ns.RefreshOptions()
  end

  handle:SetScript("OnMouseDown", function(_, button)
    if button == "LeftButton" then screen.StartDrag(Cursor()) end
  end)
  handle:SetScript("OnMouseUp", function() screen.StopDrag() end)
  handle:SetScript("OnUpdate", function()
    if screen.grab then screen.DragTo(Cursor()) end
  end)
  handle:SetScript("OnEnter", function() screen.fill:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.55) end)
  handle:SetScript("OnLeave", function() screen.fill:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.3) end)

  function Refresh()
    local left, bottom, w, h, screenWidth, screenHeight = ns.WindowRect()
    local height = math.floor(PREVIEW_W * 9 / 16)
    if left and screenWidth > 0 and screenHeight > 0 then
      height = math.floor(PREVIEW_W * screenHeight / screenWidth + 0.5)
    end
    screen:SetHeight(height)
    if not left or screenWidth == 0 then
      screen.fill:Hide()
      screen.box.Hide()
      screen.dot:Hide()
      for _, arrow in ipairs(screen.arrows) do arrow:Hide() end
      return 18 + height + 22
    end
    local kx, ky = PREVIEW_W / screenWidth, height / screenHeight
    local wx, wy = left * kx, (screenHeight - bottom - h) * ky
    local ww, wh = math.max(3, w * kx), math.max(3, h * ky)
    screen.fill:ClearAllPoints()
    screen.fill:SetPoint("TOPLEFT", screen, "TOPLEFT", wx, -wy)
    screen.fill:SetSize(ww, wh)
    screen.fill:Show()
    screen.box.Set(wx, wy, ww, wh, GOLD)
    local grip = math.max(ww, 12)
    local gripH = math.max(wh, 12)
    handle:ClearAllPoints()
    handle:SetPoint("TOPLEFT", screen, "TOPLEFT", wx - (grip - ww) / 2, -(wy - (gripH - wh) / 2))
    handle:SetSize(grip, gripH)
    local hx, vy = ns.FixedPoint()
    screen.dot:ClearAllPoints()
    screen.dot:SetPoint("CENTER", screen, "TOPLEFT", wx + ww * hx / 2, -(wy + wh * vy / 2))
    screen.dot:Show()
    local auto = ns.db[GrowKey()] == "AUTO"
    local horizontal = Horizontal()
    for i, t in ipairs(screen.thirds) do
      t:ClearAllPoints()
      if i <= 2 then
        t:SetSize(1, height)
        t:SetPoint("TOPLEFT", screen, "TOPLEFT", math.floor(PREVIEW_W * i / 3), 0)
      else
        t:SetSize(PREVIEW_W, 1)
        t:SetPoint("TOPLEFT", screen, "TOPLEFT", 0, -math.floor(height * (i - 2) / 3))
      end
      t:SetShown(auto)
    end
    local specs = {}
    if horizontal then
      if hx ~= 2 then specs[#specs + 1] = { RIGHT, wx + ww + 9, wy + wh / 2 } end
      if hx ~= 0 then specs[#specs + 1] = { LEFTWARD, wx - 9, wy + wh / 2 } end
    else
      if vy ~= 2 then specs[#specs + 1] = { DOWN, wx + ww / 2, wy + wh + 9 } end
      if vy ~= 0 then specs[#specs + 1] = { UP, wx + ww / 2, wy - 9 } end
    end
    for i, arrow in ipairs(screen.arrows) do
      local spec = specs[i]
      if spec then
        arrow:ClearAllPoints()
        arrow:SetPoint("CENTER", screen, "TOPLEFT", spec[2], -spec[3])
        Arrow(arrow, spec[1], RED)
      else
        arrow:Hide()
      end
    end
    return 18 + height + 22
  end

  screen:SetScript("OnUpdate", function(self, elapsed)
    self.wait = (self.wait or 0) + elapsed
    if self.wait < 0.25 then return end
    self.wait = 0
    Refresh()
  end)
  return Refresh
end

function ns.BuildLayoutTiles(o)
  o:Custom(ROW_H, TileRow("shape", L.SHAPE, L.SHAPE_TIP, Shapes,
    function() return ns.db.layout end,
    function(value) ns.db.layout = value end))
  o:Custom(ROW_H, TileRow("grow", L.GROW, L.GROW_TIP, Growths,
    function() return ns.db[GrowKey()] end,
    function(value) ns.db[GrowKey()] = value end))
  o:Custom(ROW_H, TileRow("reading", L.READING, L.READING_TIP, Readings,
    function() return ns.db.readingOrder end,
    function(value) ns.db.readingOrder = value end,
    Bar, OnlyBars))
  o:Custom(40, Caption)
end

function ns.BuildContentTiles(o)
  o:Custom(ROW_H, ToggleRow("show", L.SECTION_CONTENT, ShowToggles(), SMALL_W))
  o:Custom(ROW_H, TileRow("items", L.ITEMS_SHOWN, L.ITEMS_SHOWN_TIP, ItemChoices,
    function() return ns.db.showItems and ns.db.itemView or "NONE" end,
    function(value)
      ns.db.showItems = value ~= "NONE"
      if value ~= "NONE" then ns.db.itemView = value end
    end))
  o:Custom(ROW_H, ToggleRow("extra", L.TILE_EXTRA, ExtraToggles(), TILE_W))
end

function ns.BuildLayoutPreview(o)
  o:Custom(18 + math.floor(PREVIEW_W * 9 / 16) + 22, Preview)
end

function ns.GetLayoutTab() return tab end
