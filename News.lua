local _, ns = ...
local L = ns.L

local WIDTH, HEIGHT = 700, 318
local STAGE_W, STAGE_H = 300, 120
local SLIDE_TIME = 0.25
local TAB_INDEX = { GENERAL = 1, DISPLAY = 2, EQUIPMENT = 3 }
local GOLD = { 0.75, 0.62, 0.35 }
local GRAY = { 0.45, 0.45, 0.45 }
local RED = { 0.89, 0.29, 0.29 }
local ITEM_ICONS = {
  "Interface\\Icons\\INV_Jewelry_Ring_03",
  "Interface\\Icons\\INV_Sword_04",
  "Interface\\Icons\\INV_Misc_Bag_08",
  "Interface\\Icons\\INV_Jewelry_Necklace_07",
  "Interface\\Icons\\INV_Misc_Gem_Pearl_04",
  "Interface\\Icons\\INV_Misc_Cape_02",
}
local COMBAT_ICON = "Interface\\Icons\\Ability_DualWield"
local QUEUED_ICON = "Interface\\Icons\\INV_Misc_PocketWatch_01"
local READY_ICON = "Interface\\RaidFrame\\ReadyCheck-Ready"
local CURSOR_ICON = "Interface\\CURSOR\\Point"
local FADED = 0.25

local news = {}

local function Seen()
  return ns.NEWS ~= nil and ns.db.newsSeen == ns.NEWS.version
end

local function Tex(stage, texture, layer)
  local t = stage:CreateTexture(nil, layer or "ARTWORK")
  if texture then t:SetTexture(texture) end
  return t
end

local function Color(stage, color, alpha, layer)
  local t = stage:CreateTexture(nil, layer or "ARTWORK")
  t:SetColorTexture(color[1], color[2], color[3], alpha or 1)
  return t
end

local function At(stage, t, x, y, w, h)
  t:ClearAllPoints()
  t:SetPoint("TOPLEFT", stage, "TOPLEFT", x, -y)
  t:SetSize(math.max(1, w), math.max(1, h))
end

local function Box(stage, color)
  local edges = {}
  for i = 1, 4 do edges[i] = Color(stage, color, 1, "OVERLAY") end
  return function(x, y, w, h, alpha)
    local spots = { { x, y, w, 1 }, { x, y + h - 1, w, 1 }, { x, y, 1, h }, { x + w - 1, y, 1, h } }
    for i, spot in ipairs(spots) do
      At(stage, edges[i], spot[1], spot[2], spot[3], spot[4])
      edges[i]:SetAlpha(alpha or 1)
    end
  end
end

local function Arrow(stage, angle, color)
  local t = Tex(stage, ns.ARROW_ICON, "OVERLAY")
  pcall(t.SetRotation, t, angle)
  t:SetVertexColor(color[1], color[2], color[3], 1)
  return t
end

local function Ease(p)
  p = math.max(0, math.min(1, p))
  return p * p * (3 - 2 * p)
end

local SCENES = {}

function SCENES.sign(stage, slide)
  local icon = Tex(stage, slide.icon or ns.LOGO_ICON)
  return function(t)
    At(stage, icon, STAGE_W / 2 - 32, STAGE_H / 2 - 32 + math.sin(t * 2.2) * 5, 64, 64)
  end
end

function SCENES.layout(stage)
  local w, h = 170, 96
  local sx, sy = (STAGE_W - w) / 2, (STAGE_H - h) / 2
  Box(stage, GRAY)(sx, sy, w, h)
  for i = 1, 2 do
    At(stage, Color(stage, { 1, 1, 1 }, 0.15), sx + w * i / 3, sy, 1, h)
    At(stage, Color(stage, { 1, 1, 1 }, 0.15), sx, sy + h * i / 3, w, 1)
  end
  local fill = Color(stage, GOLD, 0.35)
  local frame = Box(stage, GOLD)
  local dot = Tex(stage, ns.DOT_ICON, "OVERLAY")
  dot:SetVertexColor(RED[1], RED[2], RED[3], 1)
  local arrows = { Arrow(stage, 0, RED), Arrow(stage, math.pi, RED) }
  local spots = { { 0.12, 0.15, 0, 0 }, { 0.88, 0.85, 2, 2 }, { 0.5, 0.15, 1, 0 } }
  return function(t)
    local period = 2.6
    local spot = spots[math.floor(t / period) % #spots + 1]
    local grow = Ease((t % period) / (period * 0.6))
    local ww, wh = 22 + 30 * grow, 12
    local px, py = sx + spot[1] * w, sy + spot[2] * h
    local left, top = px - ww * spot[3] / 2, py - wh * spot[4] / 2
    At(stage, fill, left, top, ww, wh)
    frame(left, top, ww, wh)
    At(stage, dot, px - 4, py - 4, 8, 8)
    local right = spot[3] ~= 2
    At(stage, arrows[1], left + ww + 2, top - 1, 14, 14)
    arrows[1]:SetShown(right)
    At(stage, arrows[2], left - 16, top - 1, 14, 14)
    arrows[2]:SetShown(spot[3] ~= 0)
  end
end

function SCENES.doubleBar(stage)
  local x, y = 40, 24
  local frame = Box(stage, GOLD)
  local back = Color(stage, { 0, 0, 0 }, 0.6, "BACKGROUND")
  local place = Color(stage, GRAY, 1)
  At(stage, place, x + 6, y + 9, 34, 6)
  local signs = { ns.BIOMES.FOREST.icon, ns.BIOMES.MOUNTAIN.icon, ns.CREATURES.BEAST.icon, ns.CREATURES.HUMANOID.icon }
  for i, icon in ipairs(signs) do At(stage, Tex(stage, icon), x + 46 + (i - 1) * 22 + (i > 2 and 8 or 0), y + 3, 18, 18) end
  local arrow = Tex(stage, ns.ARROW_ICON)
  local items = {}
  for i = 1, 4 do items[i] = Tex(stage, ITEM_ICONS[i]) end
  return function(t)
    local shown = math.min(4, math.floor((t % 5.5) / 0.9))
    local height = shown > 0 and 50 or 24
    At(stage, back, x, y, 220, height)
    frame(x, y, 220, height)
    arrow:SetShown(shown > 0)
    At(stage, arrow, x + 6, y + 31, 12, 12)
    for i, item in ipairs(items) do
      item:SetShown(i <= shown)
      At(stage, item, x + 22 + (i - 1) * 22, y + 28, 18, 18)
    end
  end
end

function SCENES.items(stage)
  local x, y, w = 70, 8, 160
  Box(stage, GOLD)(x, y, w, 104)
  At(stage, Color(stage, { 0, 0, 0 }, 0.6, "BACKGROUND"), x, y, w, 104)
  for i, icon in ipairs({ ns.BIOMES.FOREST.icon, ns.CREATURES.BEAST.icon, ns.CREATURES.UNDEAD.icon }) do
    At(stage, Tex(stage, icon), x + 8 + (i - 1) * 22, y + 8, 18, 18)
  end
  local label = stage:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  label:SetPoint("TOPRIGHT", stage, "TOPLEFT", x + w - 8, -(y + 12))
  local all, worn = {}, {}
  for i = 1, 6 do
    all[i] = Tex(stage, ITEM_ICONS[i])
    At(stage, all[i], x + 10 + ((i - 1) % 3) * 26, y + 38 + math.floor((i - 1) / 3) * 26, 22, 22)
  end
  for i = 1, 2 do
    worn[i] = Box(stage, { 1, 0.82, 0 })
  end
  local changes = { Tex(stage, ns.ARROW_ICON), Tex(stage, ITEM_ICONS[2]), Tex(stage, ITEM_ICONS[5]),
    Tex(stage, ns.BACK_ICON), Tex(stage, ITEM_ICONS[4]) }
  At(stage, changes[1], x + 10, y + 42, 14, 14)
  At(stage, changes[2], x + 30, y + 38, 22, 22)
  At(stage, changes[3], x + 56, y + 38, 22, 22)
  At(stage, changes[4], x + 10, y + 68, 14, 14)
  At(stage, changes[5], x + 30, y + 64, 22, 22)
  return function(t)
    local period = 2.8
    local phase = math.floor(t / period) % 2
    local fade = Ease((t % period) / 0.4)
    local a, b = phase == 0 and fade or 1 - fade, phase == 0 and 1 - fade or fade
    if (t % period) >= 0.4 then a, b = phase == 0 and 1 or 0, phase == 0 and 0 or 1 end
    for _, tex in ipairs(all) do tex:SetAlpha(a) end
    worn[1](x + 9, y + 37, 24, 24, a)
    worn[2](x + 35, y + 37, 24, 24, a)
    for _, tex in ipairs(changes) do tex:SetAlpha(b) end
    label:SetText(phase == 0 and L.ITEMS_ALL or L.ITEMS_CHANGES)
  end
end

function SCENES.queue(stage)
  local combat = Tex(stage, COMBAT_ICON)
  At(stage, combat, 40, 42, 36, 36)
  local slot = Box(stage, GOLD)
  slot(222, 40, 40, 40)
  local item = Tex(stage, ITEM_ICONS[1])
  local watch = Tex(stage, QUEUED_ICON, "OVERLAY")
  local ready = Tex(stage, READY_ICON, "OVERLAY")
  local border = Box(stage, { 1, 0.82, 0 })
  return function(t)
    local p = t % 5
    local fight = p < 2.2
    combat:SetAlpha(fight and 0.6 + 0.4 * math.abs(math.sin(p * 4)) or math.max(0, 1 - (p - 2.2) * 2))
    combat:SetVertexColor(1, fight and 0.5 or 1, fight and 0.5 or 1, 1)
    local move = Ease((p - 2.4) / 0.8)
    local ix = 124 + (224 - 124) * move
    At(stage, item, ix, 42, 36, 36)
    At(stage, watch, ix + 22, 38, 18, 18)
    watch:SetShown(p < 3.2)
    border(ix - 1, 41, 38, 38, p >= 3.2 and 1 or 0)
    At(stage, ready, ix + 22, 64, 18, 18)
    ready:SetShown(p >= 3.2)
  end
end

function SCENES.colors(stage)
  local x, y, w, h = 70, 14, 160, 92
  local fill = Color(stage, { 0, 0, 0 }, 0.9, "BACKGROUND")
  At(stage, fill, x, y, w, h)
  local edges = {}
  for i = 1, 4 do edges[i] = Color(stage, GOLD, 1, "OVERLAY") end
  local spots = { { x, y, w, 2 }, { x, y + h - 2, w, 2 }, { x, y, 2, h }, { x + w - 2, y, 2, h } }
  for i, spot in ipairs(spots) do At(stage, edges[i], spot[1], spot[2], spot[3], spot[4]) end
  for i, icon in ipairs({ ns.BIOMES.SNOWY.icon, ns.BIOMES.MOUNTAIN.icon, ns.CREATURES.GIANT.icon }) do
    At(stage, Tex(stage, icon), x + 12 + (i - 1) * 26, y + 14, 22, 22)
  end
  for i = 1, 3 do At(stage, Tex(stage, ITEM_ICONS[i + 2]), x + 12 + (i - 1) * 26, y + 50, 22, 22) end
  local backs = { { 0, 0, 0 }, { 0.04, 0.1, 0.22 }, { 0.14, 0.05, 0.1 } }
  local borders = { GOLD, { 0.78, 0.8, 0.85 }, { 0.75, 0.25, 0.25 } }
  return function(t)
    local period = 1.6
    local i = math.floor(t / period) % #backs + 1
    local j = i % #backs + 1
    local p = Ease((t % period) / period)
    local function Mix(a, b) return a[1] + (b[1] - a[1]) * p, a[2] + (b[2] - a[2]) * p, a[3] + (b[3] - a[3]) * p end
    local r, g, b = Mix(backs[i], backs[j])
    fill:SetColorTexture(r, g, b, 0.9)
    r, g, b = Mix(borders[i], borders[j])
    for _, edge in ipairs(edges) do edge:SetColorTexture(r, g, b, 1) end
  end
end

local function FadeAlpha(p)
  if p < 2.4 then return FADED end
  if p < 2.7 then return FADED + (1 - FADED) * Ease((p - 2.4) / 0.3) end
  if p < 4.4 then return 1 end
  return 1 - (1 - FADED) * Ease((p - 4.4) / 0.6)
end

local function CursorSpot(p, from, to)
  local m = 0
  if p >= 1.2 and p < 2.4 then m = Ease((p - 1.2) / 1.2) end
  if p >= 2.4 and p < 3.6 then m = 1 end
  if p >= 3.6 then m = 1 - Ease((p - 3.6) / 0.8) end
  return from[1] + (to[1] - from[1]) * m, from[2] + (to[2] - from[2]) * m
end

function SCENES.fade(stage)
  local x, y, w, h = 56, 44, 176, 32
  local back = Color(stage, { 0, 0, 0 }, 0.85, "BACKGROUND")
  At(stage, back, x, y, w, h)
  local frame = Box(stage, GOLD)
  local icons = {}
  for i, icon in ipairs({ ns.BIOMES.FOREST.icon, ns.CREATURES.BEAST.icon, ITEM_ICONS[1], ITEM_ICONS[2], ITEM_ICONS[6] }) do
    icons[i] = Tex(stage, icon)
    At(stage, icons[i], x + 8 + (i - 1) * 24 + (i > 2 and 12 or 0), y + 6, 20, 20)
  end
  local cursor = Tex(stage, CURSOR_ICON, "OVERLAY")
  return function(t)
    local p = t % 5
    local alpha = FadeAlpha(p)
    back:SetAlpha(alpha)
    frame(x, y, w, h, alpha)
    for _, icon in ipairs(icons) do icon:SetAlpha(alpha) end
    local cx, cy = CursorSpot(p, { STAGE_W - 30, STAGE_H - 24 }, { x + w * 0.62, y + h * 0.55 })
    At(stage, cursor, cx, cy, 20, 20)
  end
end

local SWAP_ITEMS = { ITEM_ICONS[1], ITEM_ICONS[4], ITEM_ICONS[5] }

local function SwapSpot(p, i, from, to)
  local start = 1.05 + (i - 1) * 0.15
  if p < start or p >= 4.2 then return from[1], from[2] end
  local m = Ease((p - start) / 0.6)
  return from[1] + (to[1] - from[1]) * m, from[2] + (to[2] - from[2]) * m
end

function SCENES.swap(stage)
  local cx, cy = 52, 60
  local button = Tex(stage, ns.DOT_ICON)
  local letter = stage:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  letter:SetPoint("CENTER", stage, "TOPLEFT", cx, -cy)
  letter:SetText("A")
  local bag = Color(stage, GRAY, 0.25, "BACKGROUND")
  At(stage, bag, 96, 76, 84, 28)
  local slots, items, from, to = {}, {}, {}, {}
  for i = 1, 3 do
    from[i] = { 100 + (i - 1) * 27, 79 }
    to[i] = { 194 + (i - 1) * 32, 22 }
    slots[i] = Box(stage, GOLD)
    items[i] = Tex(stage, SWAP_ITEMS[i])
  end
  return function(t)
    local p = t % 4.5
    local pressed = p >= 0.8 and p < 1.1
    local size = pressed and 32 or 38
    At(stage, button, cx - size / 2, cy - size / 2, size, size)
    if pressed then button:SetVertexColor(1, 0.82, 0, 1) else button:SetVertexColor(0.3, 0.3, 0.3, 1) end
    local alpha = 1
    if p >= 3.8 and p < 4.2 then alpha = 1 - Ease((p - 3.8) / 0.4) end
    if p >= 4.2 then alpha = Ease((p - 4.2) / 0.3) end
    for i, item in ipairs(items) do
      local x, y = SwapSpot(p, i, from[i], to[i])
      At(stage, item, x, y, 22, 22)
      item:SetAlpha(alpha)
      local landed = p >= 1.05 + (i - 1) * 0.15 + 0.6 and p < 4.2
      slots[i](to[i][1] - 2, to[i][2] - 2, 26, 26, landed and alpha or 0.35)
    end
  end
end

local DAY_ITEM_ICON = "Interface\\Icons\\INV_Bracer_03"
local NIGHT_ITEM_ICON = "Interface\\Icons\\INV_Pants_Cloth_02"
local PROVISIONAL_COLOR = { 1, 0.6, 0.17 }

function SCENES.dayNight(stage)
  local shade = Color(stage, { 0.02, 0.04, 0.12 }, 1, "BACKGROUND")
  At(stage, shade, 0, 0, STAGE_W, STAGE_H)
  local signs = { Tex(stage, ns.STATES.DAY.icon), Tex(stage, ns.STATES.NIGHT.icon) }
  for _, sign in ipairs(signs) do At(stage, sign, 62, 26, 56, 56) end
  local clock = stage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  clock:SetPoint("TOP", stage, "TOPLEFT", 90, -88)
  At(stage, Tex(stage, ns.ARROW_ICON), 140, 46, 16, 16)
  Box(stage, GOLD)(178, 30, 48, 48)
  local items = { Tex(stage, DAY_ITEM_ICON), Tex(stage, NIGHT_ITEM_ICON) }
  for _, item in ipairs(items) do At(stage, item, 182, 34, 40, 40) end
  local dawn, dusk = ns.DayBounds()
  return function(t)
    local p = t % 6
    local night = Ease((p - 2.6) / 0.6)
    if p >= 5.6 then night = 1 - Ease((p - 5.6) / 0.4) end
    shade:SetAlpha(0.45 * night)
    signs[1]:SetAlpha(1 - night)
    signs[2]:SetAlpha(night)
    items[1]:SetAlpha(1 - night)
    items[2]:SetAlpha(night)
    clock:SetText(ns.FormatMinutes(night >= 0.5 and dusk or dawn))
  end
end

local UP_ICON = "Interface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up"
local PRIORITY_KEYS = { "MOUNT", "WATER", "TIME", "TERRAIN" }
local PRIORITY_BARS = { 44, 30, 56, 38 }

function SCENES.priority(stage)
  local x, y, w, rowH = 80, 12, 140, 22
  local h = rowH * #PRIORITY_KEYS + 8
  At(stage, Color(stage, { 0, 0, 0 }, 0.6, "BACKGROUND"), x, y, w, h)
  Box(stage, GOLD)(x, y, w, h)
  for i = 1, #PRIORITY_KEYS do
    local rank = stage:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    rank:SetPoint("LEFT", stage, "TOPLEFT", x + 8, -(y + 4 + (i - 0.5) * rowH))
    rank:SetText(tostring(i))
  end
  local glow = Color(stage, GOLD, 0.25)
  local signs, bars = {}, {}
  for i, key in ipairs(PRIORITY_KEYS) do
    signs[i] = Tex(stage, ns.CATEGORY_ICONS[key])
    bars[i] = Color(stage, GRAY, 0.9)
  end
  local arrow = Tex(stage, UP_ICON, "OVERLAY")
  return function(t)
    local p = t % 5
    local m = Ease((p - 1.2) / 0.7)
    if p >= 3.6 then m = 1 - Ease((p - 3.6) / 0.7) end
    for i = 1, #PRIORITY_KEYS do
      local slot = i
      if i == 3 then slot = 3 - m elseif i == 2 then slot = 2 + m end
      local top = y + 4 + (slot - 1) * rowH
      At(stage, signs[i], x + 22, top + 3, 16, 16)
      At(stage, bars[i], x + 44, top + 9, PRIORITY_BARS[i], 4)
    end
    local moving = y + 4 + (2 - m) * rowH
    At(stage, glow, x + 2, moving + 1, w - 4, rowH - 2)
    At(stage, arrow, x + w + 6, moving + 3, 16, 16)
    arrow:SetAlpha((p >= 0.6 and p < 2.2) and 1 or 0.35)
  end
end

function SCENES.provisional(stage)
  local x, y, w, h = 70, 30, 160, 58
  At(stage, Color(stage, { 0, 0, 0 }, 0.6, "BACKGROUND"), x, y, w, h)
  Box(stage, GOLD)(x, y, w, h)
  At(stage, Color(stage, GRAY, 1), x + 8, y + 9, 70, 6)
  At(stage, Color(stage, GRAY, 0.6), x + 8, y + 19, 46, 4)
  for i, icon in ipairs({ ns.BIOMES.FOREST.icon, ns.BIOMES.MOUNTAIN.icon }) do
    At(stage, Tex(stage, icon), x + 8 + (i - 1) * 24, y + 30, 20, 20)
  end
  local dot = Tex(stage, ns.DOT_ICON, "OVERLAY")
  dot:SetVertexColor(PROVISIONAL_COLOR[1], PROVISIONAL_COLOR[2], PROVISIONAL_COLOR[3], 1)
  local mark = stage:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  mark:SetText("?")
  local cx, cy = x + 66, y + 40
  mark:SetPoint("CENTER", stage, "TOPLEFT", cx, -cy)
  return function(t)
    local p = t % 4
    local appear = Ease((p - 0.6) / 0.4)
    local pulse = p >= 1 and 1 + 0.12 * math.sin((p - 1) * 6) or 1
    local size = 16 * pulse
    At(stage, dot, cx - size / 2, cy - size / 2, size, size)
    dot:SetAlpha(appear)
    mark:SetAlpha(appear)
  end
end

local function KeyBindingsOpener()
  if Settings and Settings.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID then
    return function() Settings.OpenToCategory(Settings.KEYBINDINGS_CATEGORY_ID) end
  end
  if KeyBindingFrame_LoadUI and ShowUIPanel then
    return function()
      KeyBindingFrame_LoadUI()
      if KeyBindingFrame then ShowUIPanel(KeyBindingFrame) end
    end
  end
end

local function CanTry(slide)
  if not slide.tab then return false end
  if slide.tab == "KEYBINDINGS" then return KeyBindingsOpener() ~= nil end
  return TAB_INDEX[slide.tab] ~= nil
end

local function Targets(focus)
  local f = ns.GetOptionsFrame()
  if not (f and focus) then return {} end
  for _, cb in ipairs(f.checks or {}) do
    if cb.key == focus then return { cb, cb.label } end
  end
  local dropdown = f.dropdowns and f.dropdowns[focus]
  if dropdown then return { dropdown.button, dropdown.label } end
  local row = ns.GetLayoutTab and ns.GetLayoutTab()[focus]
  if row then
    local list = { row.label }
    for i = 1, #row do list[#list + 1] = row[i] end
    return list
  end
  local swatch = ns.ColorSwatch and ns.ColorSwatch(focus)
  if swatch then return { swatch, swatch.label } end
  if focus == "priority" and f.priorityRows then
    local list = {}
    for _, row in ipairs(f.priorityRows) do
      list[#list + 1] = row
      list[#list + 1] = row.up
      list[#list + 1] = row.down
    end
    return list
  end
  for _, b in ipairs(f.categories or {}) do
    if b.key == focus then
      ns.SelectEquipmentCategory(focus)
      local list = { b }
      if f.categoryAuto then list[#list + 1] = f.categoryAuto end
      if f.categoryAuto and f.categoryAuto.label then list[#list + 1] = f.categoryAuto.label end
      return list
    end
  end
  return {}
end

local flasher = CreateFrame("Frame")
flasher:Hide()
flasher:SetScript("OnUpdate", function(self, elapsed)
  self.t = (self.t or 0) + elapsed
  local done = self.t >= 1.6
  local alpha = done and 1 or 0.3 + 0.7 * math.abs(math.cos(self.t * 6))
  for _, widget in ipairs(self.targets or {}) do widget:SetAlpha(alpha) end
  if done then
    self:Hide()
    ns.RefreshOptions()
  end
end)

local function Flash(focus)
  flasher.targets = Targets(focus)
  flasher.t = 0
  flasher:Show()
end

local function MarkSeen()
  if not ns.NEWS then return end
  ns.db.newsSeen = ns.NEWS.version
  if news.glow then news.glow:Hide() end
end

local function PageButton(parent, prev)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(32, 32)
  local base = prev and "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-" or "Interface\\Buttons\\UI-SpellbookIcon-NextPage-"
  b:SetNormalTexture(base .. "Up")
  b:SetPushedTexture(base .. "Down")
  b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
  return b
end

local function Build(parent, y, x)
  local slides = ns.NEWS and ns.NEWS.slides or {}
  local root = CreateFrame("Frame", nil, parent)
  root:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 18, y)
  root:SetSize(WIDTH, HEIGHT)
  news.root = root

  local header = root:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  header:SetPoint("TOP", 0, -4)
  header:SetText(L.NEWS_HEADER:format(ns.NEWS and ns.NEWS.version or ns.VERSION))
  news.header = header

  local card = CreateFrame("Frame", nil, root)
  card:SetSize(WIDTH - 100, HEIGHT - 70)
  news.card = card
  local stages = {}
  news.stages = stages
  local scenes = {}
  for i, slide in ipairs(slides) do
    local stage = CreateFrame("Frame", nil, card)
    stage:SetSize(STAGE_W, STAGE_H)
    stage:SetPoint("TOP", card, "TOP", 0, 0)
    scenes[i] = (SCENES[slide.scene] or SCENES.sign)(stage, slide)
    stage:Hide()
    stages[i] = stage
  end
  local title = card:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOP", card, "TOP", 0, -(STAGE_H + 12))
  news.title = title
  local text = card:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  text:SetPoint("TOP", title, "BOTTOM", 0, -8)
  text:SetWidth(440)
  text:SetJustifyH("CENTER")
  news.text = text
  local try = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
  try:SetSize(120, 22)
  try:SetPoint("TOP", text, "BOTTOM", 0, -12)
  try:SetText(L.NEWS_TRY)
  news.try = try

  local prev, nextButton = PageButton(root, true), PageButton(root, false)
  prev:SetPoint("LEFT", root, "LEFT", 6, 10)
  nextButton:SetPoint("RIGHT", root, "RIGHT", -6, 10)
  news.prev, news.next = prev, nextButton

  local dots = {}
  for i = 1, #slides do
    local dot = root:CreateTexture(nil, "ARTWORK")
    dot:SetTexture(ns.DOT_ICON)
    dot:SetSize(9, 9)
    dot:SetPoint("BOTTOM", root, "BOTTOM", (i - (#slides + 1) / 2) * 16, 22)
    dots[i] = dot
  end
  news.dots = dots
  local counter = root:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  counter:SetPoint("BOTTOM", root, "BOTTOM", 0, 4)
  news.counter = counter

  local state = { index = 1, time = 0, slide = 1, from = 0 }
  news.state = state

  local function Place(offset, alpha)
    card:ClearAllPoints()
    card:SetPoint("TOP", root, "TOP", offset, -30)
    card:SetAlpha(alpha)
  end

  local function Show(index, direction)
    if #slides == 0 then return end
    state.index = (index - 1) % #slides + 1
    local slide = slides[state.index]
    for i, stage in ipairs(stages) do stage:SetShown(i == state.index) end
    title:SetText(slide.title)
    text:SetText(slide.text)
    try:SetShown(CanTry(slide))
    for i, dot in ipairs(dots) do
      if i == state.index then dot:SetVertexColor(1, 0.82, 0, 1) else dot:SetVertexColor(0.4, 0.4, 0.4, 1) end
    end
    counter:SetText(L.NEWS_COUNTER:format(state.index, #slides))
    state.time = 0
    state.from = (direction or 0) * 40
    state.slide = direction and 0 or 1
    Place(state.slide < 1 and state.from or 0, state.slide < 1 and 0 or 1)
    if scenes[state.index] then scenes[state.index](0) end
  end
  news.Show = Show

  prev:SetScript("OnClick", function() Show(state.index - 1, -1) end)
  nextButton:SetScript("OnClick", function() Show(state.index + 1, 1) end)
  try:SetScript("OnClick", function()
    local slide = slides[state.index]
    if not (slide and CanTry(slide)) then return end
    if slide.tab == "KEYBINDINGS" then
      local f = ns.GetOptionsFrame()
      if f then f:Hide() end
      pcall(KeyBindingsOpener())
      return
    end
    ns.SelectOptionsTab(TAB_INDEX[slide.tab])
    Flash(slide.focus)
  end)

  root:SetScript("OnUpdate", function(_, elapsed)
    state.time = state.time + elapsed
    if state.slide < 1 then
      state.slide = math.min(1, state.slide + elapsed / SLIDE_TIME)
      local p = Ease(state.slide)
      Place(state.from * (1 - p), p)
    end
    if scenes[state.index] then scenes[state.index](state.time) end
  end)

  parent:HookScript("OnShow", MarkSeen)
  Show(1)

  return function()
    local f = ns.GetOptionsFrame()
    if f and f.tabs and not news.glow then
      for _, tab in ipairs(f.tabs) do
        if tab.page == parent then
          local glow = CreateFrame("Frame", nil, tab.button)
          glow:SetAllPoints()
          glow.tex = glow:CreateTexture(nil, "BACKGROUND")
          glow.tex:SetAllPoints()
          glow.tex:SetColorTexture(1, 0.82, 0, 0.35)
          glow:SetScript("OnUpdate", function(self, elapsed)
            self.t = (self.t or 0) + elapsed
            self.tex:SetAlpha(0.3 + 0.3 * math.sin(self.t * 4))
          end)
          news.glow = glow
        end
      end
    end
    if news.glow then news.glow:SetShown(not Seen()) end
  end
end

function ns.BuildNewsTab(o)
  o:Tab(L.TAB_NEWS)
  o:Custom(HEIGHT, Build)
end

function ns.GetNewsTab() return news end

ns.Migrate(function(db)
  if next(db) == nil and ns.NEWS then db.newsAnnounced = ns.NEWS.version end
end)

ns.OnLogin(function()
  if not (ns.NEWS and #ns.NEWS.slides > 0) then return end
  if ns.db.newsAnnounced == ns.NEWS.version or Seen() then return end
  local function Announce()
    ns.db.newsAnnounced = ns.NEWS.version
    if ns.Notice then ns.Notice(L.NEWS_NOTICE:format(ns.title, ns.NEWS.version, #ns.NEWS.slides)) end
  end
  if C_Timer and C_Timer.After then C_Timer.After(4, Announce) else Announce() end
end)
