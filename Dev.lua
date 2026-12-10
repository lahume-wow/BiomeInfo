local _, ns = ...
if ns.VERSION ~= "dev" then return end

local W = 380
local AREA_MAX = 30000
local ROWS = 16
local ROW_H = 20
local SQUARE = 30
local SQUARE_GAP = 4
local MINI = 14
local BUFF_LINES = 6
local SHOT_WAIT = 1
local LIST_H = 30 + ROWS * ROW_H + 8 + 34
local SHEET_H = 440

local areaCache = {}
local current, selected, pinned
local lastBuffs = {}
local auraQueued, shooting, typeNames
local listOffset = 0
local widgets = {}

local function Say(text)
  print("|cff33ccff" .. ns.title .. " dev|r: " .. text)
end

local function Secret(v)
  return issecretvalue and issecretvalue(v)
end

local function Survey()
  local s = ns.db.devSurvey
  if type(s) ~= "table" then
    s = {}
    ns.db.devSurvey = s
  end
  s.entries = s.entries or {}
  s.order = s.order or {}
  return s
end

local function Stored()
  local s = ns.db and ns.db.devSurvey
  if type(s) ~= "table" then return {}, {} end
  return s.entries or {}, s.order or {}
end

local function Recording()
  local s = ns.db and ns.db.devSurvey
  return type(s) == "table" and s.recording == true
end

local function Count()
  local _, order = Stored()
  return #order
end

local function Copy(list)
  local out = {}
  for i, v in ipairs(list or {}) do out[i] = v end
  return out
end

local function AreaIDs(name)
  if not name or name == "" then return {} end
  if not areaCache[name] then
    local ids = {}
    local get = C_Map and C_Map.GetAreaInfo
    if get then
      pcall(function()
        for id = 1, AREA_MAX do
          if get(id) == name then ids[#ids + 1] = id end
        end
      end)
    end
    areaCache[name] = ids
  end
  return Copy(areaCache[name])
end

local function Names(loc)
  local zone, subzone, instance = loc.zone or "", loc.subzone or "", loc.instance or ""
  if subzone == zone or subzone == instance then subzone = "" end
  return zone, subzone, instance
end

local function KeyOf(loc)
  local zone, subzone, instance = Names(loc)
  return table.concat({ zone, subzone, instance }, "|")
end

local function Label(e)
  local zone = e.zone ~= "" and e.zone or e.instance
  if e.subzone ~= "" then return zone .. " > " .. e.subzone end
  return zone .. " (no subzone)"
end

local function AreaText(e)
  if not e.areas or #e.areas == 0 then return "" end
  local ids = {}
  for i, id in ipairs(e.areas) do ids[i] = tostring(id) end
  return " #" .. table.concat(ids, "/")
end

local function Position(mapID)
  if not (mapID and C_Map and C_Map.GetPlayerMapPosition) then return nil end
  local ok, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
  if not ok or Secret(pos) or type(pos) ~= "table" then return nil end
  local x, y = pos.x, pos.y
  if (x == nil or y == nil) and pos.GetXY then
    local got
    got, x, y = pcall(pos.GetXY, pos)
    if not got then return nil end
  end
  if type(x) ~= "number" or type(y) ~= "number" or Secret(x) or Secret(y) then return nil end
  return { math.floor(x * 1000 + 0.5) / 1000, math.floor(y * 1000 + 0.5) / 1000 }
end

local function ReadAuras()
  local found = {}
  local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
  for i = 1, 255 do
    local id, name, icon
    if get then
      local ok, aura = pcall(get, "player", i, "HELPFUL")
      if not ok or aura == nil then break end
      if not Secret(aura) and type(aura) == "table" then
        id, name, icon = aura.spellId, aura.name, aura.icon
      end
    elseif UnitBuff then
      local ok, n, ic, _, _, _, _, _, _, sid = pcall(UnitBuff, "player", i)
      if not ok or n == nil then break end
      id, name, icon = sid, n, ic
    else
      break
    end
    if type(id) == "number" and not Secret(id) and not Secret(name) then
      found[id] = { name = type(name) == "string" and name or tostring(id), icon = not Secret(icon) and icon or nil }
    end
  end
  return found
end

local function ReadItems(e)
  e.items = e.items or {}
  if not GetInventoryItemID then return end
  for slot = 1, 19 do
    local ok, id = pcall(GetInventoryItemID, "player", slot)
    local item = ok and type(id) == "number" and not Secret(id) and ns.Item(id)
    if item and #item.list > 0 then e.items[id] = Copy(item.list) end
  end
end

local function NoteBuffs(e, announce)
  local now = ReadAuras()
  local changes = {}
  for id, buff in pairs(now) do
    e.buffs[id] = buff
    if announce and not lastBuffs[id] then changes[#changes + 1] = "+" .. buff.name end
  end
  if announce then
    for id, buff in pairs(lastBuffs) do
      if not now[id] then changes[#changes + 1] = "-" .. buff.name end
    end
  end
  lastBuffs = now
  table.sort(changes)
  return changes
end

local function NewEntry(loc)
  local zone, subzone, instance = Names(loc)
  local e = {
    zone = zone, subzone = subzone, instance = instance, instanceID = loc.instanceID, map = loc.mapID,
    areas = AreaIDs(subzone), pos = Position(loc.mapID),
    biomes = {}, types = {}, off = {}, seen = {}, buffs = {}, items = {}, shots = {}, text = "",
    first = time(), visits = 0,
  }
  local place = loc.place
  if place then e.place = { id = place.id, parent = place.parent, biomes = Copy(place.list) } end
  return e
end

local function Refresh()
  ns.RefreshOptions()
end

local function Record(loc)
  loc = loc or ns.Location()
  if not loc or not (loc.zone or loc.subzone or loc.instance) then return end
  local s = Survey()
  local key = KeyOf(loc)
  local e = s.entries[key]
  local fresh = e == nil
  if fresh then
    e = NewEntry(loc)
    s.entries[key] = e
    s.order[#s.order + 1] = key
  end
  e.visits = (e.visits or 0) + 1
  e.last = time()
  current = key
  if not pinned then selected = key end
  ReadItems(e)
  local changes = NoteBuffs(e, true)
  if fresh then
    local line = Label(e) .. AreaText(e)
    if #changes > 0 then line = line .. " — " .. table.concat(changes, " ") end
    Say(line)
  end
  Refresh()
end

local function TypeKey(text)
  if type(text) ~= "string" then return nil end
  if not typeNames then
    typeNames = {}
    local get = C_CreatureInfo and C_CreatureInfo.GetCreatureTypeInfo
    for _, key in ipairs(ns.CREATURE_ORDER) do
      local creature = ns.CREATURES[key]
      typeNames[creature.name:lower()] = key
      if get then
        local ok, info = pcall(get, creature.typeID)
        if ok and type(info) == "table" and type(info.name) == "string" then typeNames[info.name:lower()] = key end
      end
    end
  end
  return typeNames[text:lower()]
end

local function Ask(fn, ...)
  if not fn then return nil end
  local ok, value = pcall(fn, ...)
  if ok and not Secret(value) then return value end
end

local function NoteUnit(unit)
  if not (Recording() and current) then return end
  local e = Survey().entries[current]
  if not e then return end
  if not Ask(UnitExists, unit) or Ask(UnitIsPlayer, unit) or not Ask(UnitCanAttack, "player", unit) then return end
  local name, kind = Ask(UnitName, unit), Ask(UnitCreatureType, unit)
  if type(name) ~= "string" then return end
  local key = TypeKey(kind)
  local changed = false
  if e.seen[name] == nil then
    e.seen[name] = key or (type(kind) == "string" and kind) or "?"
    changed = true
  end
  if key and not e.off[key] and not e.types[key] then
    e.types[key] = true
    changed = true
  end
  if changed then Refresh() end
end

local function Finish()
  if not shooting then return end
  local reopen = shooting.reopen
  shooting = nil
  local f = ns.GetOptionsFrame()
  if reopen and f then f:Show() end
  Refresh()
end

local function Shot(key)
  key = key or selected or current
  local e = key and Stored()[key]
  if not e or shooting then return end
  local f = ns.GetOptionsFrame()
  local reopen = f and f:IsShown() or false
  if reopen then f:Hide() end
  shooting = { reopen = reopen }
  C_Timer.After(0, function()
    local at = time()
    e.shots = e.shots or {}
    e.shots[#e.shots + 1] = { at = at, file = date("WoWScrnShot_%m%d%y_%H%M%S", at) }
    if not (Screenshot and pcall(Screenshot)) then
      Finish()
      return
    end
    C_Timer.After(SHOT_WAIT, Finish)
  end)
end

local function Start()
  local s = Survey()
  s.recording = true
  s.started = s.started or time()
  lastBuffs = ReadAuras()
  Say(("survey started — %d places"):format(#s.order))
  Record(ns.Location())
end

local function Stop()
  local s = Survey()
  s.recording = false
  Say(("survey stopped — %d places"):format(#s.order))
  Refresh()
end

local function Clear()
  if Recording() then
    Say("stop the survey before clearing it")
    return
  end
  ns.db.devSurvey = nil
  current, selected, pinned = nil, nil, nil
  lastBuffs, listOffset = {}, 0
  Say("survey cleared")
  Refresh()
end

local function JsonString(s)
  return '"' .. s:gsub('[%c"\\]', function(c)
    if c == '"' then return '\\"' end
    if c == "\\" then return "\\\\" end
    if c == "\n" then return "\\n" end
    if c == "\r" then return "\\r" end
    if c == "\t" then return "\\t" end
    return ("\\u%04x"):format(c:byte())
  end) .. '"'
end

local function IsArray(t)
  local n = 0
  for k in pairs(t) do
    if type(k) ~= "number" then return false end
    n = n + 1
  end
  return n == #t
end

local function Json(v)
  local kind = type(v)
  if kind == "string" then return JsonString(v) end
  if kind == "number" then
    if v ~= v or v == math.huge or v == -math.huge then return "null" end
    return tostring(v)
  end
  if kind == "boolean" then return tostring(v) end
  if kind ~= "table" then return "null" end
  local parts = {}
  if IsArray(v) then
    for i = 1, #v do parts[i] = Json(v[i]) end
    return "[" .. table.concat(parts, ",") .. "]"
  end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  for _, k in ipairs(keys) do parts[#parts + 1] = JsonString(tostring(k)) .. ":" .. Json(v[k]) end
  return "{" .. table.concat(parts, ",") .. "}"
end

function ns.DevExport()
  local entries, order = Stored()
  local list = {}
  for _, key in ipairs(order) do
    local e = entries[key]
    if e then
      local copy = { key = key }
      for k, v in pairs(e) do copy[k] = v end
      list[#list + 1] = copy
    end
  end
  local s = ns.db.devSurvey
  return Json({
    survey = 1,
    version = ns.VERSION,
    started = type(s) == "table" and s.started or nil,
    recording = Recording(),
    entries = list,
  })
end

local function Tip(owner, text)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(text, 1, 1, 1)
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Toggle(parent, icon, tip)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(SQUARE, SQUARE)
  b.border = b:CreateTexture(nil, "BACKGROUND")
  b.border:SetAllPoints()
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetPoint("TOPLEFT", 2, -2)
  b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
  b.icon:SetTexture(icon)
  Tip(b, tip)
  return b
end

local function Paint(b, on)
  b.on = on and true or false
  b.icon:SetDesaturated(not on)
  b.icon:SetAlpha(on and 1 or 0.45)
  if on then
    b.border:SetColorTexture(1, 0.82, 0, 1)
  else
    b.border:SetColorTexture(0.3, 0.3, 0.3, 1)
  end
end

local function MiniIcons(parent, count)
  local list = {}
  for i = 1, count do
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetSize(MINI, MINI)
    t:Hide()
    list[i] = t
  end
  return list
end

local function ShowMini(list, keys, anchor, relative, x)
  for i, t in ipairs(list) do
    local key = keys[i]
    if key and ns.BIOMES[key] then
      t:SetTexture(ns.BIOMES[key].icon)
      t:ClearAllPoints()
      t:SetPoint("LEFT", anchor, relative, x + (i - 1) * (MINI + 2), 0)
      t:Show()
    else
      t:Hide()
    end
  end
end

local function Chosen(set, order)
  local list = {}
  for _, key in ipairs(order) do
    if set and set[key] then list[#list + 1] = key end
  end
  return list
end

local function Select(key)
  selected = key
  pinned = key ~= current
  Refresh()
end

local function BuildList(parent, y, x)
  local left = x + 18
  local status = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  status:SetPoint("TOPLEFT", left, y - 4)
  local toggle = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  toggle:SetSize(80, 22)
  toggle:SetPoint("TOPLEFT", x + W - 98, y)
  toggle:SetScript("OnClick", function()
    if Recording() then Stop() else Start() end
  end)

  local boxH = ROWS * ROW_H + 8
  local box = CreateFrame("Frame", nil, parent)
  box:SetSize(W - 36, boxH)
  box:SetPoint("TOPLEFT", left, y - 30)
  local bg = box:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, 0.35)
  local empty = box:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  empty:SetPoint("TOPLEFT", 8, -8)
  empty:SetPoint("TOPRIGHT", -8, -8)
  empty:SetJustifyH("LEFT")
  empty:SetText("Press Start, then walk: each new subzone is added here.")

  local rows = {}
  for i = 1, ROWS do
    local row = CreateFrame("Button", nil, box)
    row:SetSize(W - 44, ROW_H)
    row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * ROW_H)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.sel = row:CreateTexture(nil, "BACKGROUND")
    row.sel:SetAllPoints()
    row.sel:SetColorTexture(1, 0.82, 0, 0.18)
    row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.text:SetPoint("LEFT", 4, 0)
    row.text:SetWidth(160)
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)
    row.minis = MiniIcons(row, #ns.BIOME_ORDER)
    row.tags = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    row.tags:SetPoint("RIGHT", -4, 0)
    row:SetScript("OnClick", function(self) if self.key then Select(self.key) end end)
    rows[i] = row
  end
  box:EnableMouseWheel(true)
  box:SetScript("OnMouseWheel", function(_, delta)
    listOffset = math.max(0, listOffset - delta)
    Refresh()
  end)

  local copy = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  copy:SetSize(110, 22)
  copy:SetPoint("TOPLEFT", left, y - 30 - boxH - 8)
  copy:SetText("Copy survey")
  copy:SetScript("OnClick", function()
    ns.ShowCopyText(ns.title .. " survey", (ns.DevExport():gsub("|", "||")))
  end)
  local clear = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  clear:SetSize(80, 22)
  clear:SetPoint("LEFT", copy, "RIGHT", 8, 0)
  clear:SetText("Clear")
  clear:SetScript("OnClick", Clear)

  widgets.status, widgets.toggle, widgets.rows, widgets.copy, widgets.clear = status, toggle, rows, copy, clear
  widgets.box, widgets.empty = box, empty

  return function()
    local entries, order = Stored()
    local recording = Recording()
    if recording then
      status:SetText(("|cff40ff40Recording|r — %d places"):format(#order))
      toggle:SetText("Stop")
    else
      status:SetText(("|cff999999Stopped|r — %d places"):format(#order))
      toggle:SetText("Start")
    end
    clear:SetEnabled(not recording and #order > 0)
    copy:SetEnabled(#order > 0)
    empty:SetShown(#order == 0)
    listOffset = math.min(listOffset, math.max(0, #order - ROWS))
    for i, row in ipairs(rows) do
      local key = order[#order - listOffset - i + 1]
      local e = key and entries[key]
      row.key = e and key or nil
      if e then
        local name = e.subzone ~= "" and e.subzone or ((e.zone ~= "" and e.zone or e.instance) .. " (no subzone)")
        if key == current and recording then name = "|cff40ff40" .. name .. "|r" end
        row.text:SetText(name .. "|cff888888" .. AreaText(e) .. "|r")
        ShowMini(row.minis, Chosen(e.biomes, ns.BIOME_ORDER), row, "LEFT", 168)
        local tags = {}
        if e.shots and #e.shots > 0 then tags[#tags + 1] = #e.shots .. " shot" .. (#e.shots > 1 and "s" or "") end
        if e.text and e.text ~= "" then tags[#tags + 1] = "note" end
        row.tags:SetText(table.concat(tags, " · "))
        row.sel:SetShown(key == selected)
        row:Show()
      else
        row:Hide()
      end
    end
  end
end

local function Header(parent, text, x, y)
  local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetText(text)
  return fs
end

local function NewHere(id)
  local entries, order = Stored()
  local with = 0
  for _, key in ipairs(order) do
    local e = entries[key]
    if e and e.buffs and e.buffs[id] then with = with + 1 end
  end
  return #order > 1 and with < #order
end

local function BuildSheet(parent, y, x)
  local left = x + 18
  local sheet = {}
  local parts = {}
  local function Part(obj)
    parts[#parts + 1] = obj
    return obj
  end

  sheet.title = Part(parent:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge"))
  sheet.title:SetPoint("TOPLEFT", left, y - 4)
  sheet.title:SetWidth(W - 36)
  sheet.title:SetJustifyH("LEFT")
  sheet.title:SetWordWrap(false)
  sheet.where = Part(parent:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall"))
  sheet.where:SetPoint("TOPLEFT", left, y - 24)

  Part(Header(parent, "Biomes (your guess)", left, y - 44))
  sheet.biomes = {}
  for i, key in ipairs(ns.BIOME_ORDER) do
    local b = Part(Toggle(parent, ns.BIOMES[key].icon, ns.BIOMES[key].name))
    b:SetPoint("TOPLEFT", left + (i - 1) * (SQUARE + SQUARE_GAP), y - 60)
    b.key = key
    b:SetScript("OnClick", function(self)
      local e = sheet.entry
      if not e then return end
      e.biomes[self.key] = not e.biomes[self.key] or nil
      Refresh()
    end)
    sheet.biomes[key] = b
  end
  sheet.today = Part(parent:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall"))
  sheet.today:SetPoint("TOPLEFT", left, y - 98)
  sheet.today:SetText("Addon today:")
  sheet.todayIcons = MiniIcons(parent, #ns.BIOME_ORDER)
  for _, t in ipairs(sheet.todayIcons) do Part(t) end

  Part(Header(parent, "Buffs here", left, y - 118))
  sheet.buffs = {}
  for i = 1, BUFF_LINES do
    local icon = Part(parent:CreateTexture(nil, "ARTWORK"))
    icon:SetSize(16, 16)
    icon:SetPoint("TOPLEFT", left, y - 134 - (i - 1) * 18)
    local text = Part(parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"))
    text:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    text:SetWidth(W - 60)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    sheet.buffs[i] = { icon = icon, text = text }
  end

  Part(Header(parent, "Monsters", left, y - 246))
  sheet.types = {}
  for i, key in ipairs(ns.CREATURE_ORDER) do
    local b = Part(Toggle(parent, ns.CREATURES[key].icon, ns.CREATURES[key].name))
    b:SetPoint("TOPLEFT", left + (i - 1) * (SQUARE + SQUARE_GAP), y - 262)
    b.key = key
    b:SetScript("OnClick", function(self)
      local e = sheet.entry
      if not e then return end
      if e.types[self.key] then
        e.types[self.key] = nil
        e.off[self.key] = true
      else
        e.types[self.key] = true
        e.off[self.key] = nil
      end
      Refresh()
    end)
    sheet.types[key] = b
  end
  sheet.seen = Part(parent:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall"))
  sheet.seen:SetPoint("TOPLEFT", left, y - 298)
  sheet.seen:SetWidth(W - 36)
  sheet.seen:SetJustifyH("LEFT")

  Part(Header(parent, "Description", left, y - 330))
  local box = Part(CreateFrame("Frame", nil, parent))
  box:SetSize(W - 36, 56)
  box:SetPoint("TOPLEFT", left, y - 346)
  local bg = box:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0, 0, 0, 0.35)
  local edit = CreateFrame("EditBox", nil, box)
  edit:SetMultiLine(true)
  edit:SetAutoFocus(false)
  edit:SetMaxLetters(500)
  if ChatFontNormal then edit:SetFontObject(ChatFontNormal) end
  edit:SetPoint("TOPLEFT", 6, -6)
  edit:SetPoint("BOTTOMRIGHT", -6, 6)
  edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  edit:SetScript("OnTextChanged", function(self, user)
    if user and sheet.entry then sheet.entry.text = self:GetText() or "" end
  end)
  edit:SetScript("OnEditFocusLost", function() Refresh() end)
  box:EnableMouse(true)
  box:SetScript("OnMouseDown", function() edit:SetFocus() end)
  sheet.edit = edit

  sheet.shot = Part(CreateFrame("Button", nil, parent, "UIPanelButtonTemplate"))
  sheet.shot:SetSize(110, 22)
  sheet.shot:SetPoint("TOPLEFT", left, y - 410)
  sheet.shot:SetText("Screenshot")
  sheet.shot:SetScript("OnClick", function() Shot(sheet.key) end)
  sheet.shots = Part(parent:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall"))
  sheet.shots:SetPoint("LEFT", sheet.shot, "RIGHT", 8, 0)

  sheet.empty = parent:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  sheet.empty:SetPoint("TOPLEFT", left, y - 4)
  sheet.empty:SetWidth(W - 36)
  sheet.empty:SetJustifyH("LEFT")
  sheet.empty:SetText("No subzone yet. Each place you cross while recording gets a sheet here: biomes, monsters, "
    .. "description and screenshots.")
  widgets.sheet = sheet

  return function()
    local entries = Stored()
    local key = selected and entries[selected] and selected or nil
    local e = key and entries[key]
    sheet.key, sheet.entry = key, e
    sheet.empty:SetShown(e == nil)
    for _, obj in ipairs(parts) do obj:SetShown(e ~= nil) end
    if not e then return end
    sheet.title:SetText(Label(e))
    local where = AreaText(e) ~= "" and AreaText(e):sub(2) or "no area number"
    if key == current and Recording() then where = where .. "  |cff40ff40(you are here)|r" end
    sheet.where:SetText(where)
    for _, b in pairs(sheet.biomes) do Paint(b, e.biomes[b.key]) end
    ShowMini(sheet.todayIcons, e.place and e.place.biomes or {}, sheet.today, "RIGHT", 6)
    local buffs = {}
    for id, buff in pairs(e.buffs or {}) do buffs[#buffs + 1] = { id = id, name = buff.name, icon = buff.icon, new = NewHere(id) } end
    table.sort(buffs, function(a, b)
      if a.new ~= b.new then return a.new end
      return a.name < b.name
    end)
    for i, line in ipairs(sheet.buffs) do
      local buff = buffs[i]
      if buff then
        line.icon:SetTexture(buff.icon or ns.MISSING_ITEM_ICON)
        line.text:SetText(buff.name .. (buff.new and "  |cff40ff40new here|r" or ""))
      end
      line.icon:SetShown(buff ~= nil)
      line.text:SetShown(buff ~= nil)
    end
    if #buffs == 0 then
      sheet.buffs[1].text:SetText("|cff888888none|r")
      sheet.buffs[1].text:Show()
    end
    for _, b in pairs(sheet.types) do Paint(b, e.types[b.key]) end
    local seen = {}
    for name in pairs(e.seen or {}) do seen[#seen + 1] = name end
    table.sort(seen)
    sheet.seen:SetText(#seen > 0 and ("Seen: " .. table.concat(seen, ", ")) or "Target or hover monsters to note them.")
    if not edit:HasFocus() then edit:SetText(e.text or "") end
    local shots = e.shots and #e.shots or 0
    sheet.shots:SetText(shots == 0 and "" or (shots .. " screenshot" .. (shots > 1 and "s" or "")))
  end
end

function ns.BuildDevTab(o)
  o:Tab("Dev")
  o:Header("Survey")
  o:Custom(LIST_H, BuildList)
  o:Column()
  o:Space(6)
  o:Custom(SHEET_H, BuildSheet)
end

function ns.GetDevTab() return widgets end

local function OpenTab()
  local f = ns.GetOptionsFrame()
  if not (f and f:IsShown()) then ns.ToggleOptions() end
  f = ns.GetOptionsFrame()
  if f and f.tabs then ns.SelectOptionsTab(#f.tabs) end
end

ns.RegisterCommand("dev", function(rest)
  local cmd = (rest or ""):lower()
  if cmd == "start" then
    Start()
  elseif cmd == "stop" then
    Stop()
  elseif cmd == "shot" then
    Shot(current)
  elseif cmd == "" then
    OpenTab()
  else
    Say("unknown: " .. cmd .. " (start, stop, shot)")
  end
end, "survey tool, dev copy only: start, stop, shot")

ns.OnPlaceChange(function(loc)
  if Recording() then Record(loc) end
end)

ns.OnUnit("UNIT_AURA", "player", function()
  if not Recording() or auraQueued then return end
  auraQueued = true
  C_Timer.After(0.5, function()
    auraQueued = nil
    local e = current and Survey().entries[current]
    if e and Recording() then
      NoteBuffs(e)
      Refresh()
    end
  end)
end)

ns.On("PLAYER_TARGET_CHANGED", function() NoteUnit("target") end)
ns.On("UPDATE_MOUSEOVER_UNIT", function() NoteUnit("mouseover") end)
ns.On("PLAYER_EQUIPMENT_CHANGED", function()
  local e = Recording() and current and Survey().entries[current]
  if e then
    ReadItems(e)
    Refresh()
  end
end)
ns.On("SCREENSHOT_SUCCEEDED", Finish)
ns.On("SCREENSHOT_FAILED", Finish)

ns.OnLoad(function()
  if not Recording() then return end
  lastBuffs = ReadAuras()
  Say(("survey resumed — %d places"):format(Count()))
end)

ns.OnLogin(function()
  if Recording() then Record(ns.Location()) end
end)
