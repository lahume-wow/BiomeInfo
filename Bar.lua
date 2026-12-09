local _, ns = ...
local L = ns.L
local W = ns.Widgets
local FixedSides = ns.Position.FixedSides

local PAD, GAP = 6, 4
local LOCK = 14
local LOCK_SIDE, LOCK_TOP, LOCK_BOTTOM = 3, 1, 2

local function Rule(i)
  local header = ns.GetBanner()
  local rules = header.rules
  if not rules[i] then
    rules[i] = header:CreateTexture(nil, "ARTWORK")
    rules[i]:SetColorTexture(0.75, 0.62, 0.35, 0.5)
  end
  return rules[i]
end

local function Reversed(vertical)
  local order = ns.db.readingOrder
  if order == "NORMAL" then return false end
  if order == "REVERSED" then return true end
  local hx, vy = FixedSides()
  if vertical then return vy == 2 end
  return hx == 2
end

local ROW_GAP = 4

local function BarItems(loc)
  local ops = {}
  if not ns.db.showItems then return ops end
  local items, scan = ns.SectionItems()
  if ns.db.itemView == "CHANGES" then
    for _, set in ipairs(W.Changes(items, loc, scan)) do
      if #set[1] > 0 then
        ops[#ops + 1] = { block = true }
        ops[#ops + 1] = { texture = set[2], tip = set[3] }
        for _, entry in ipairs(set[1]) do ops[#ops + 1] = { entry = entry } end
      end
    end
    return ops
  end
  local offered = {}
  local view = #items.MONSTER > 0 and ns.MonsterView(loc) or nil
  for _, key in ipairs(W.SECTIONS) do
    if #items[key] > 0 then ops[#ops + 1] = { block = true } end
    for i, item in ipairs(items[key]) do
      offered[#offered + 1] = item
      ops[#ops + 1] = { entry = { item = item, section = key, index = i, kind = W.HELD[key],
        worn = item.equipped ~= nil, reason = W.ReasonIcon(key, item.id, loc, view) } }
    end
  end
  local defaults = ns.db.showDefaultItems and ns.DefaultItems(offered, scan) or {}
  if #defaults > 0 then
    ops[#ops + 1] = { block = true }
    ops[#ops + 1] = { texture = ns.BACK_ICON, tip = L.BACK_TIP }
    for i, item in ipairs(defaults) do
      ops[#ops + 1] = { entry = { item = item, section = "DEFAULT", index = i, worn = item.equipped ~= nil } }
    end
  end
  return ops
end

function W.RefreshBar(vertical)
  local header, lock, monsterFilter = ns.GetBanner(), ns.GetFrame().lock, ns.MonsterFilter()
  local loc = ns.Location()
  local iconSize = ns.db.iconSize
  local size, small, _, cell = W.Sizes()
  local below = ns.db.showPresence and W.DotSize(iconSize) + 2 or 0
  local line = math.max(cell, iconSize)
  local mid = line / 2
  local overhang = vertical and 0 or math.max(0, mid + iconSize / 2 + below - line)
  local ruleCount, glyphCount, used = 0, 0, {}
  local reversed = Reversed(vertical)
  W.HideTitles()
  local ops = BarItems(loc)
  local split = ns.db.layout == "DOUBLE" and #ops > 0
  local ends = PAD + math.floor(overhang + 0.5)
  local headerRow = { base = 0, overhang = overhang, thick = line + 2 * overhang, pos = ends, any = false }
  local itemsRow = headerRow
  if split then
    itemsRow = { base = 0, overhang = 0, thick = line, pos = ends, any = false }
    local _, vy = FixedSides()
    if vy == 2 then
      headerRow.base = itemsRow.thick + ROW_GAP
    else
      itemsRow.base = headerRow.thick + ROW_GAP
    end
  end
  local row = headerRow

  local function Put(widget, main, cross, offset)
    widget:ClearAllPoints()
    if vertical and reversed then
      widget:SetPoint("BOTTOMLEFT", cross, main + (offset or 0))
    elseif vertical then
      widget:SetPoint("TOPLEFT", cross, -main)
    elseif reversed then
      widget:SetPoint("TOPRIGHT", -main, -cross)
    else
      widget:SetPoint("TOPLEFT", main, -cross)
    end
  end
  local function At(widget, length, crossSize, size)
    Put(widget, row.pos, row.base + PAD + row.overhang + math.floor(mid - crossSize / 2 + 0.5), length - (size or length))
    row.pos = row.pos + length + GAP
  end
  local function Block()
    if row.any then
      ruleCount = ruleCount + 1
      local rule = Rule(ruleCount)
      if vertical then
        rule:SetSize(row.thick, 1)
      else
        rule:SetSize(1, row.thick)
      end
      Put(rule, row.pos + 2, row.base + PAD)
      rule:Show()
      row.pos = row.pos + 9
    end
    row.any = true
  end

  local showZone, showSubzone = W.PlaceTexts(loc)
  showZone, showSubzone = showZone and not vertical, showSubzone and not vertical
  header.title:SetShown(showZone)
  header.subzone:SetShown(showSubzone)
  if showZone or showSubzone then Block() end
  if showZone then At(header.title, math.ceil(header.title:GetStringWidth() or 0) + 2, size) end
  if showSubzone then At(header.subzone, math.ceil(header.subzone:GetStringWidth() or 0), small) end

  Block()
  local keys = W.BiomeKeys(loc)
  for i = 1, W.MAX_ICONS do
    local key, icon = keys[i], header.icons[i]
    if key ~= nil then
      W.BiomeIcon(icon, key, iconSize, false)
      At(icon, iconSize, iconSize)
    else
      W.HideIcon(icon)
    end
  end

  local view = ns.MonsterView(loc)
  ns.MarkViewShown(view)
  local monsters = ns.db.showMonsterTypes and ns.ShownMonsterTypes(loc) or {}
  local families = monsterFilter and ns.FamiliesAt(loc, monsterFilter) or {}
  local placed = 0
  if #monsters > 0 then Block() end
  for i, icon in ipairs(header.monsterIcons) do
    local key = monsters[i]
    if key then
      W.MonsterIcon(icon, key, view, iconSize, false)
      icon:SetHitRectInsets(0, 0, 0, -below)
      At(icon, vertical and iconSize + below or iconSize, iconSize, iconSize)
      if key == monsterFilter then
        for f, family in ipairs(families) do
          W.FamilyIcon(header.familyIcons[f], family, iconSize, false)
          At(header.familyIcons[f], iconSize, iconSize)
          placed = f
        end
      end
    else
      W.HideIcon(icon)
    end
  end
  for f = placed + 1, #header.familyIcons do W.HideIcon(header.familyIcons[f]) end

  row = itemsRow
  local glyphSize = W.GlyphSize(cell)
  for _, op in ipairs(ops) do
    if op.block then
      Block()
    elseif op.texture then
      glyphCount = glyphCount + 1
      local glyph = W.Glyph(glyphCount, op.texture, op.tip)
      glyph:SetSize(glyphSize, glyphSize)
      At(glyph, glyphSize, glyphSize)
      glyph:Show()
    else
      At(W.ShowEntry(op.entry, used, 0, 0), cell, cell)
    end
  end
  W.HideUnused(used, glyphCount)
  for i = ruleCount + 1, #header.rules do header.rules[i]:Hide() end

  local length = headerRow.pos - GAP + ends
  if split then length = math.max(length, itemsRow.pos - GAP + ends) end
  row = headerRow
  row.pos = row.pos + 2
  for _, button in ipairs(W.TrayButtons()) do At(button, W.BUTTON, W.BUTTON) end
  At(lock, LOCK, LOCK)
  W.ButtonStates()
  local empty = vertical and (reversed and LOCK_TOP or LOCK_BOTTOM) or LOCK_SIDE
  local thick = headerRow.thick + (split and ROW_GAP + itemsRow.thick or 0)
  return { vertical = vertical, reversed = reversed, length = length,
    hoverLength = math.max(length, row.pos - GAP + ends - empty), thick = math.ceil(thick + 2 * PAD) }
end

W.Reversed = Reversed

function ns.ReadingReversed()
  local bar, vertical = W.BarMode()
  return bar and Reversed(vertical) or false
end
