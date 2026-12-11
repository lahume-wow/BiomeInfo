local locale, metadata = ...

WoW = {
  printed = {},
  frames = {},
  timers = {},
  metadata = metadata or {},
}

function print(...)
  local parts = {}
  for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
  WoW.printed[#WoW.printed + 1] = table.concat(parts, " ")
end

function WoW.Chat()
  local text = table.concat(WoW.printed, "\n")
  return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end
function WoW.ClearChat() WoW.printed = {} end

function GetLocale() return locale or "enUS" end
WoW.units = {}
function UnitName(unit)
  if unit == "player" then return "Testchar" end
  local u = WoW.units[unit]
  return u and u.name
end
function UnitExists(unit) return unit == "player" or WoW.units[unit] ~= nil end
function UnitIsPlayer(unit)
  local u = WoW.units[unit]
  return unit == "player" or (u ~= nil and u.player == true)
end
function UnitCanAttack(_, unit)
  local u = WoW.units[unit]
  return u ~= nil and u.hostile ~= false
end
function UnitCreatureType(unit)
  local u = WoW.units[unit]
  return u and u.type
end
WoW.creatureTypes = { "Beast", "Dragonkin", "Demon", "Elemental", "Giant", "Undead", "Humanoid", "Critter", "Mechanical" }
C_CreatureInfo = {
  GetCreatureTypeInfo = function(id)
    local name = WoW.creatureTypes[id]
    return name and { name = name }
  end,
}
WoW.auras = {}
C_UnitAuras = {
  GetAuraDataByIndex = function(unit, index)
    if unit == "player" then return WoW.auras[index] end
  end,
}
WoW.clock = 1796900000
function time() return WoW.clock end
function date(fmt, t) return os.date(fmt, t or WoW.clock) end
WoW.screenshots = 0
function Screenshot() WoW.screenshots = WoW.screenshots + 1 end
WoW.now = 0
WoW.FRAME_TIME = 0.05
function GetTime() return WoW.now end
function CopyTable(t)
  local copy = {}
  for k, v in pairs(t) do copy[k] = type(v) == "table" and CopyTable(v) or v end
  return copy
end
C_AddOns = {
  GetAddOnMetadata = function(_, field) return WoW.metadata[field] end,
}
WoW.tickers = {}
WoW.nextFrame = {}
WoW.depth = 0
C_Timer = {
  After = function(delay, fn)
    if (delay or 0) <= 0 then
      WoW.nextFrame[#WoW.nextFrame + 1] = fn
    else
      WoW.timers[#WoW.timers + 1] = fn
    end
  end,
  NewTicker = function(interval, fn)
    WoW.tickers[#WoW.tickers + 1] = { interval = interval, fn = fn }
  end,
}
function WoW.EndFrame()
  for _ = 1, 20 do
    local pending = WoW.nextFrame
    if #pending == 0 then return end
    WoW.nextFrame = {}
    WoW.now = WoW.now + WoW.FRAME_TIME
    for _, fn in ipairs(pending) do fn() end
  end
end
function WoW.Step()
  local pending = WoW.nextFrame
  WoW.nextFrame = {}
  WoW.now = WoW.now + WoW.FRAME_TIME
  for _, fn in ipairs(pending) do fn() end
end
function WoW.Frame(fn, ...)
  WoW.depth = WoW.depth + 1
  local results = { pcall(fn, ...) }
  WoW.depth = WoW.depth - 1
  if not results[1] then error(results[2], 0) end
  if WoW.depth == 0 then WoW.EndFrame() end
  return unpack(results, 2)
end
function WoW.RunTimers()
  WoW.EndFrame()
  local pending = WoW.timers
  WoW.timers = {}
  for _, fn in ipairs(pending) do fn() end
  WoW.EndFrame()
end
function WoW.Tick(seconds)
  WoW.Frame(function()
    for _, ticker in ipairs(WoW.tickers) do
      for _ = 1, math.floor((seconds or ticker.interval) / ticker.interval + 0.5) do ticker.fn() end
    end
  end)
end

WoW.swimming, WoW.mounted = false, false
function IsSwimming() return WoW.swimming end
function IsMounted() return WoW.mounted end
function UnitOnTaxi(unit) return unit == "player" and WoW.onTaxi == true end
WoW.gameTime = { 14, 0 }
function GetGameTime()
  if WoW.gameTime == false then error("no clock") end
  return WoW.gameTime[1], WoW.gameTime[2]
end
function WoW.SetTime(hour, minute)
  WoW.gameTime = { hour, minute or 0 }
  WoW.Tick(0.5)
end

function hooksecurefunc(a, b, c)
  local tbl, name, hook = a, b, c
  if type(a) == "string" then tbl, name, hook = _G, a, b end
  local original = tbl[name]
  tbl[name] = function(...)
    local r = { original(...) }
    hook(...)
    return unpack(r)
  end
end

WoW.secrets = {}
function issecretvalue(v) return v ~= nil and WoW.secrets[v] == true end

WoW.place = { zone = "Elwynn Forest", subzone = "Goldshire" }
WoW.areaNames = {
  frFR = {
    [12] = "Forêt d'Elwynn",
    [618] = "Berceau-de-l'Hiver",
    [2255] = "Long-guet",
    [1581] = "Les Mortemines",
  },
}
WoW.maps = {}
C_Map = {
  GetAreaInfo = function(id)
    local names = WoW.areaNames[GetLocale()]
    return names and names[id]
  end,
  GetBestMapForUnit = function(unit) if unit == "player" then return WoW.mapID end end,
  GetMapInfo = function(id) return WoW.maps[id] end,
  GetPlayerMapPosition = function(_, unit)
    if unit == "player" and WoW.position then return { x = WoW.position[1], y = WoW.position[2] } end
  end,
}
function GetRealZoneText() return WoW.place.zone or "" end
function GetZoneText() return WoW.place.zone or "" end
function GetSubZoneText() return WoW.place.subzone or "" end
function IsInInstance()
  local inside = WoW.place.instance ~= nil
  return inside, inside and "party" or "none"
end
function GetInstanceInfo()
  local p = WoW.place
  return p.instance or p.zone, p.instance and "party" or "none", 0, "", 5, 0, false, p.instanceID or 0
end
function WoW.SetPlace(zone, subzone, instance, instanceID)
  WoW.place = { zone = zone, subzone = subzone, instance = instance, instanceID = instanceID }
  WoW.Fire("ZONE_CHANGED_NEW_AREA")
end

WoW.items = {
  [19120] = { name = "Rune of the Guard Captain", quality = 3, icon = 101, equipLoc = "INVTYPE_TRINKET" },
  [11302] = { name = "Uther's Strength", quality = 3, icon = 102, equipLoc = "INVTYPE_TRINKET" },
  [12930] = { name = "Briarwood Reed", quality = 3, icon = 103, equipLoc = "INVTYPE_TRINKET" },
  [287043] = { name = "Predaceous Band", quality = 4, icon = 104, equipLoc = "INVTYPE_FINGER" },
  [270226] = { name = "Golden Banana", quality = 3, icon = 105, equipLoc = "INVTYPE_TRINKET" },
  [279891] = { name = "Guidance of Ursoc", quality = 4, icon = 111, equipLoc = "INVTYPE_CLOAK" },
  [2042] = { name = "Staff of Westfall", quality = 2, icon = 106, equipLoc = "INVTYPE_2HWEAPON" },
  [6948] = { name = "Hearthstone", quality = 1, icon = 107 },
  [9999] = { name = "Plain Trinket", quality = 2, icon = 108, equipLoc = "INVTYPE_TRINKET" },
  [9998] = { name = "Plain Ring", quality = 2, icon = 109, equipLoc = "INVTYPE_FINGER" },
  [9997] = { name = "Plain Shield", quality = 2, icon = 110, equipLoc = "INVTYPE_SHIELD" },
  [9996] = { name = "Plain Charm", quality = 2, icon = 112, equipLoc = "INVTYPE_TRINKET" },
  [9995] = { name = "Plain Band", quality = 2, icon = 113, equipLoc = "INVTYPE_FINGER" },
  [9994] = { name = "Plain Sword", quality = 2, icon = 114, equipLoc = "INVTYPE_WEAPON" },
  [9993] = { name = "Odd Trinket", quality = 2, icon = 128, equipLoc = "INVTYPE_TRINKET" },
  [9992] = { name = "Odd Ring", quality = 2, icon = 129, equipLoc = "INVTYPE_FINGER" },
  [11122] = { name = "Carrot on a Stick", quality = 2, icon = 115, equipLoc = "INVTYPE_TRINKET" },
  [274648] = { name = "The Desert Rose", quality = 3, icon = 116, equipLoc = "INVTYPE_TRINKET" },
  [13209] = { name = "Seal of the Dawn", quality = 3, icon = 117, equipLoc = "INVTYPE_TRINKET" },
  [23206] = { name = "Mark of the Champion", quality = 4, icon = 118, equipLoc = "INVTYPE_TRINKET" },
  [1465] = { name = "Tigerbane", quality = 3, icon = 119, equipLoc = "INVTYPE_WEAPON" },
  [286568] = { name = "Blisterpaw Bones", quality = 3, icon = 120, equipLoc = "INVTYPE_TRINKET" },
  [13044] = { name = "Demonslayer", quality = 3, icon = 121, equipLoc = "INVTYPE_2HWEAPON" },
  [7052] = { name = "Azure Silk Belt", quality = 2, icon = 122, equipLoc = "INVTYPE_WAIST" },
  [9993] = { name = "Plain Belt", quality = 2, icon = 123, equipLoc = "INVTYPE_WAIST" },
  [9992] = { name = "Plain Pendant", quality = 2, icon = 124, equipLoc = "INVTYPE_NECK" },
  [6695] = { name = "Stygian Bone Amulet", quality = 3, icon = 125, equipLoc = "INVTYPE_NECK" },
  [287035] = { name = "Demon Worshipper's Necklace", quality = 3, icon = 126, equipLoc = "INVTYPE_NECK" },
  [280032] = { name = "Bolt's Charged Eyeball", quality = 3, icon = 127, equipLoc = "INVTYPE_TRINKET" },
  [9418] = { name = "Stoneslayer", quality = 3, icon = 128, equipLoc = "INVTYPE_2HWEAPON" },
  [10758] = { name = "X'caliboar", quality = 3, icon = 129, equipLoc = "INVTYPE_2HWEAPON" },
  [278203] = { name = "Moonwoven Leggings", quality = 4, icon = 130, equipLoc = "INVTYPE_LEGS" },
  [278545] = { name = "Dawnbloom Bracers", quality = 4, icon = 131, equipLoc = "INVTYPE_WRIST" },
  [18205] = { name = "Eskhandar's Collar", quality = 4, icon = 132, equipLoc = "INVTYPE_NECK" },
  [9991] = { name = "Plain Leggings", quality = 2, icon = 133, equipLoc = "INVTYPE_LEGS" },
  [9990] = { name = "Grove Leggings", quality = 3, icon = 134, equipLoc = "INVTYPE_LEGS" },
}

WoW.equipmentSets = {}
local function EquipmentSet(id)
  for _, set in ipairs(WoW.equipmentSets) do
    if set.id == id then return set end
  end
end
C_EquipmentSet = {
  GetEquipmentSetIDs = function()
    local ids = {}
    for _, set in ipairs(WoW.equipmentSets) do ids[#ids + 1] = set.id end
    return ids
  end,
  GetEquipmentSetInfo = function(id)
    local set = EquipmentSet(id)
    if set then return set.name, set.icon or 0, set.id end
  end,
  GetItemIDs = function(id)
    local set = EquipmentSet(id)
    if not set then return nil end
    local items = {}
    for slot, item in pairs(set.items) do items[slot] = item end
    return items
  end,
  GetIgnoredSlots = function(id)
    local set = EquipmentSet(id)
    return set and set.ignored or {}
  end,
  GetEquipmentSetID = function(name)
    for _, set in ipairs(WoW.equipmentSets) do
      if set.name == name then return set.id end
    end
  end,
  CreateEquipmentSet = function(name, icon)
    local id = 0
    for _, set in ipairs(WoW.equipmentSets) do id = math.max(id, set.id + 1) end
    local items = {}
    for slot, item in pairs(WoW.equipped) do items[slot] = item end
    WoW.equipmentSets[#WoW.equipmentSets + 1] = { id = id, name = name, icon = icon, items = items }
    WoW.Fire("EQUIPMENT_SETS_CHANGED")
  end,
  SaveEquipmentSet = function(id, icon)
    local set = EquipmentSet(id)
    if not set then return end
    set.items = {}
    for slot, item in pairs(WoW.equipped) do set.items[slot] = item end
    if icon then set.icon = icon end
    WoW.Fire("EQUIPMENT_SETS_CHANGED")
  end,
}

function WoW.GearManager()
  IconSelectorPopupFrameModes = { New = 0, Edit = 1 }
  CharacterFrame = CreateFrame("Frame", "CharacterFrame")
  CharacterFrame:Hide()
  PaperDollFrame = CreateFrame("Frame", "PaperDollFrame", CharacterFrame)
  PaperDollFrame.EquipmentManagerPane = CreateFrame("Frame", nil, PaperDollFrame)
  PaperDollFrame.EquipmentManagerPane:Hide()
  PaperDollFrame.EquipmentManagerPane.selectedSetID = 4
  PaperDollSidebarTab3 = CreateFrame("Button", "PaperDollSidebarTab3", PaperDollFrame)
  PaperDollSidebarTab3.Click = function() PaperDollFrame.EquipmentManagerPane:Show() end
  function ToggleCharacter(tab)
    if tab == "PaperDollFrame" then CharacterFrame:Show() end
  end
  local popup = CreateFrame("Frame", "GearManagerPopupFrame", PaperDollFrame)
  popup:Hide()
  function popup.Okay(name)
    if popup.mode == IconSelectorPopupFrameModes.New then C_EquipmentSet.CreateEquipmentSet(name, 777) end
    popup:Hide()
  end
  return popup
end
WoW.spec = 1
C_SpecializationInfo = { GetActiveSpecGroup = function() return WoW.spec end }
function GetRealmName() return "Testrealm" end
WoW.bags = { [0] = {}, [1] = {}, [2] = {}, [3] = {}, [4] = {} }
WoW.equipped = {}
WoW.inCombat = false
WoW.equipCalls = {}
NUM_BAG_SLOTS = 4

local QUALITY_HEX = { [1] = "ffffffff", [2] = "ff1eff00", [3] = "ff0070dd", [4] = "ffa335ee" }
local DEFAULT_SLOT = {
  INVTYPE_TRINKET = 13, INVTYPE_FINGER = 11, INVTYPE_NECK = 2, INVTYPE_CLOAK = 15,
  INVTYPE_2HWEAPON = 16, INVTYPE_WEAPON = 16, INVTYPE_SHIELD = 17, INVTYPE_LEGS = 7, INVTYPE_WRIST = 9,
}

WoW.cooldowns = {}
local function Cooldown(id)
  local cd = id and WoW.cooldowns[id]
  if cd then return cd[1], cd[2], 1 end
  return 0, 0, 1
end
function GetInventoryItemCooldown(unit, slot)
  if unit == "player" then return Cooldown(WoW.equipped[slot]) end
end

function InCombatLockdown() return WoW.inCombat end
function UnitIsDeadOrGhost(unit) return unit == "player" and WoW.dead == true end
function UnitCastingInfo(unit) if unit == "player" then return WoW.casting end end
function UnitChannelInfo(unit) if unit == "player" then return WoW.channeling end end
function IsShiftKeyDown() return WoW.shift == true end
function GetInventoryItemID(unit, slot) if unit == "player" then return WoW.equipped[slot] end end
function GetInventoryItemTexture(unit, slot)
  local item = unit == "player" and WoW.items[WoW.equipped[slot] or 0]
  return item and item.icon or nil
end
C_Container = {
  GetContainerNumSlots = function(bag) return WoW.bags[bag] and 16 or 0 end,
  GetContainerItemID = function(bag, slot) return WoW.bags[bag] and WoW.bags[bag][slot] end,
  GetContainerItemCooldown = function(bag, slot) return Cooldown(WoW.bags[bag] and WoW.bags[bag][slot]) end,
}
C_Item = {
  GetItemInfo = function(id)
    local it = WoW.items[id]
    if not it then return nil end
    return it.name, "|Hitem:" .. id .. "|h[" .. it.name .. "]|h", it.quality, 50, 45, "Armor", "Misc", 1,
      it.equipLoc or "", it.icon
  end,
  GetItemInfoInstant = function(id)
    local it = WoW.items[id]
    if not it then return nil end
    return id, "Armor", "Misc", it.equipLoc or "", it.icon
  end,
  GetItemQualityColor = function(q) return 1, 1, 1, QUALITY_HEX[q] or "ffffffff" end,
  RequestLoadItemDataByID = function() end,
  EquipItemByName = function(item, slot)
    WoW.equipCalls[#WoW.equipCalls + 1] = { item = item, slot = slot }
    WoW.Equip(item, slot)
  end,
}

function WoW.Give(id, where)
  if type(where) == "number" then
    WoW.equipped[where] = id
    return
  end
  for bag = 0, 4 do
    for slot = 1, 16 do
      if not WoW.bags[bag][slot] then
        WoW.bags[bag][slot] = id
        return
      end
    end
  end
end

function WoW.Equip(id, slot)
  local it = WoW.items[id]
  slot = slot or (it and DEFAULT_SLOT[it.equipLoc])
  if not slot then return end
  for from = 1, 19 do
    if WoW.equipped[from] == id and from ~= slot then
      WoW.equipped[from], WoW.equipped[slot] = WoW.equipped[slot], id
      WoW.Fire("PLAYER_EQUIPMENT_CHANGED", slot)
      return
    end
  end
  for bag = 0, 4 do
    for s = 1, 16 do
      if WoW.bags[bag][s] == id then
        WoW.bags[bag][s] = WoW.equipped[slot]
        WoW.equipped[slot] = id
        if it.equipLoc == "INVTYPE_2HWEAPON" and WoW.equipped[17] then
          WoW.Give(WoW.equipped[17])
          WoW.equipped[17] = nil
        end
        WoW.Fire("PLAYER_EQUIPMENT_CHANGED", slot)
        WoW.Fire("BAG_UPDATE_DELAYED")
        return
      end
    end
  end
end

function WoW.Texts(frame)
  local out = {}
  for _, w in ipairs(WoW.frames) do
    local p, inside = w, false
    while p do
      if p == frame then inside = true break end
      p = p._parent
    end
    if inside and w._kind == "FontString" and w._text and w:IsVisible() then out[#out + 1] = w._text end
  end
  return (table.concat(out, "\n"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

SlashCmdList = {}
UISpecialFrames = {}

local Widget = {}
local meta = {
  __index = function(_, key)
    if Widget[key] then return Widget[key] end
    if type(key) == "string" and key:match("^%u") then return function() end end
  end,
}

local function New(kind, name, parent)
  local w = setmetatable({ _kind = kind, _name = name, _parent = parent, _scripts = {},
                           _events = {}, _shown = true, _w = 0, _h = 0 }, meta)
  WoW.frames[#WoW.frames + 1] = w
  return w
end

function Widget:GetName() return self._name end
function Widget:GetParent() return self._parent end
function Widget:SetParent(parent) self._parent = parent end
function Widget:GetObjectType() return self._kind end
function Widget:Show()
  local was = self._shown
  self._shown = true
  if not was and self._scripts.OnShow then self._scripts.OnShow(self) end
end
function Widget:Hide()
  local was = self._shown
  self._shown = false
  if was and self._scripts.OnHide then self._scripts.OnHide(self) end
end
function Widget:SetShown(v) if v then self:Show() else self:Hide() end end
function Widget:IsShown() return self._shown end
function Widget:IsVisible()
  if not self._shown then return false end
  if self._parent and self._parent.IsVisible then return self._parent:IsVisible() end
  return true
end
function Widget:SetScript(name, fn) self._scripts[name] = fn end
function Widget:GetScript(name) return self._scripts[name] end
function Widget:HookScript(name, fn)
  local old = self._scripts[name]
  self._scripts[name] = function(...) if old then old(...) end fn(...) end
end
function Widget:RegisterEvent(event) self._events[event] = true end
function Widget:RegisterUnitEvent(event, unit)
  self._events[event] = true
  self._units = self._units or {}
  self._units[event] = unit
end
function Widget:UnregisterEvent(event) self._events[event] = nil end
function Widget:IsEventRegistered(event) return self._events[event] == true end
function Widget:SetText(text) self._text = text end
function Widget:GetText() return self._text end
function Widget:GetStringWidth() return #(self._text or "") * 6 end
function Widget:GetStringHeight()
  local width = self:GetStringWidth()
  if width == 0 then return 0 end
  if not self._w or self._w <= 0 then return 12 end
  return math.ceil(width / self._w) * 12
end
function Widget:SetChecked(v) self._checked = v and true or false end
function Widget:GetChecked() return self._checked end
function Widget:SetValue(v)
  self._value = v
  if self._scripts.OnValueChanged then self._scripts.OnValueChanged(self, v) end
end
function Widget:GetValue() return self._value end
function Widget:SetCooldown(start, duration) self._cooldown = { start, duration } end
function Widget:SetDesaturated(v) self._desaturated = v and true or false end
function Widget:IsMouseOver() return self._mouseOver == true end
function Widget:SetMotionScriptsWhileDisabled(on) self._motionWhileDisabled = on end
function Widget:IsDesaturated() return self._desaturated == true end
function Widget:SetFont(file, size, flags)
  if WoW.missingFonts and WoW.missingFonts[file] then return false end
  self._font = { file, size, flags }
  return true
end
function Widget:GetFont()
  if self._font then return self._font[1], self._font[2], self._font[3] end
end
function Widget:SetScale(s) self._scale = s end
function Widget:GetScale() return self._scale or 1 end
function Widget:SetBackdropColor(r, g, b, a) self._backdropColor = { r, g, b, a } end
function Widget:SetAlpha(a) self._alpha = a end
function Widget:SetFrameStrata(s) self._strata = s end
function Widget:GetFrameStrata() return self._strata or "MEDIUM" end
function Widget:SetVertexColor(r, g, b, a) self._vertex = { r, g, b, a or 1 } end
function Widget:GetVertexColor() return unpack(self._vertex or { 1, 1, 1, 1 }) end
function Widget:GetAlpha() return self._alpha or 1 end
function Widget:SetTexture(t) self._texture = t end
function Widget:SetColorTexture(r, g, b, a)
  self._texture = "color"
  self._color = { r, g, b, a }
end

ColorPickerFrame = {
  SetupColorPickerAndShow = function(self, info) self.info, self.rgb = info, nil end,
  GetColorRGB = function(self)
    if self.rgb then return self.rgb[1], self.rgb[2], self.rgb[3] end
    return self.info.r, self.info.g, self.info.b
  end,
  Raise = function() end,
}
function Widget:SetTextColor(r, g, b) self._textColor = { r, g, b } end
function Widget:SetEnabled(on) self._disabled = not on end
function Widget:Enable() self._disabled = nil end
function Widget:Disable() self._disabled = true end
function Widget:IsEnabled() return not self._disabled end
function Widget:GetTextColor() return unpack(self._textColor or { 1, 1, 1 }) end
function Widget:SetBackdropBorderColor(r, g, b, a) self._borderColor = { r, g, b, a } end
function Widget:GetBackdropBorderColor() return unpack(self._borderColor or { 1, 1, 1, 1 }) end
function Widget:GetTexture() return self._texture end
function Widget:SetSize(w, h) self._w, self._h = w, h end
function Widget:SetTexCoord(...) self._texCoord = { ... } end
function Widget:GetTexCoord() return unpack(self._texCoord or { 0, 1, 0, 1 }) end
function Widget:SetWidth(w) self._w = w end
function Widget:SetHeight(h) self._h = h end
function Widget:GetWidth() return self._w end
function Widget:GetHeight() return self._h end
function Widget:GetSize() return self._w, self._h end
function Widget:SetPoint(...)
  self._point = { ... }
  self._points = self._points or {}
  self._points[(...)] = self._point
end
function Widget:ClearAllPoints() self._points = {} end
function Widget:GetNumPoints()
  local n = 0
  for _ in pairs(self._points or {}) do n = n + 1 end
  return n
end
function Widget:GetPoint(i)
  local list = {}
  for _, p in pairs(self._points or {}) do list[#list + 1] = p end
  table.sort(list, function(a, b) return a[1] < b[1] end)
  local p = list[i or 1]
  if not p then return nil end
  if type(p[2]) ~= "table" then return p[1], self._parent, p[1], p[2] or 0, p[3] or 0 end
  return p[1], p[2], p[3] or p[1], p[4] or 0, p[5] or 0
end
local function Kids(self, regions)
  local out = {}
  for _, w in ipairs(WoW.frames) do
    local isRegion = w._kind == "FontString" or w._kind == "Texture"
    if w._parent == self and isRegion == regions then out[#out + 1] = w end
  end
  return unpack(out)
end
function Widget:GetChildren() return Kids(self, false) end
function Widget:GetRegions() return Kids(self, true) end

local function AnchorOffset(point, w, h)
  local x = point:find("LEFT") and 0 or (point:find("RIGHT") and w or w / 2)
  local y = point:find("BOTTOM") and 0 or (point:find("TOP") and h or h / 2)
  return x, y
end
local function Bottom(self)
  local p = self._point
  if not (p and p[2] == UIParent and type(p[3]) == "string") then return nil end
  local rx, ry = AnchorOffset(p[3], UIParent._w, UIParent._h)
  local ax, ay = AnchorOffset(p[1], self._w, self._h)
  return rx + (p[4] or 0) - ax, ry + (p[5] or 0) - ay
end
function Widget:GetLeft() return (Bottom(self)) end
function Widget:GetBottom() return select(2, Bottom(self)) end
function Widget:GetTop()
  local _, bottom = Bottom(self)
  return bottom and bottom + self._h
end
function Widget:SetFocus() self._focus = true end
function Widget:ClearFocus() self._focus = false end
function Widget:HasFocus() return self._focus == true end
function Widget:GetFrameLevel() return 1 end
function Widget:CreateFontString(name) return New("FontString", name, self) end
function Widget:CreateTexture(name) return New("Texture", name, self) end
function Widget:StartMoving() self._moving = true end
function Widget:StartSizing(point) self._sizing = point end
function Widget:StopMovingOrSizing() end

function CreateFrame(kind, name, parent, template)
  local w = New(kind, name, parent)
  w._template = template
  if name then _G[name] = w end
  return w
end

UIParent = New("Frame", "UIParent")
UIParent._w, UIParent._h = 1920, 1080
Minimap = New("Frame", "Minimap", UIParent)
Minimap._w, Minimap._h = 140, 140
function Minimap:GetCenter() return 1800, 900 end
function Minimap:GetEffectiveScale() return 1 end
AddonCompartmentFrame = New("Frame", "AddonCompartmentFrame", UIParent)
AddonCompartmentFrame.registered = {}
function AddonCompartmentFrame:RegisterAddon(info) self.registered[#self.registered + 1] = info end
WoW.cursor = { 0, 0 }
function GetCursorPosition() return WoW.cursor[1], WoW.cursor[2] end
GameTooltip = New("GameTooltip", "GameTooltip")
GameTooltip._lines = {}
function GameTooltip:SetOwner(owner, anchor)
  self._lines = {}
  self._owner, self._anchor = owner, anchor
end
function GameTooltip:ClearLines() self._lines = {} end
function GameTooltip:SetText(text) self._lines = { text } end
function GameTooltip:AddLine(text) self._lines[#self._lines + 1] = text end
Enum = { TooltipDataType = { Item = 0 } }
TooltipDataProcessor = { postCalls = {} }
function TooltipDataProcessor.AddTooltipPostCall(kind, fn)
  table.insert(TooltipDataProcessor.postCalls, { kind = kind, fn = fn })
end
function WoW.ItemTooltip(id)
  local it = WoW.items[id]
  GameTooltip._lines = { it and it.name or ("item " .. tostring(id)) }
  for _, call in ipairs(TooltipDataProcessor.postCalls) do
    if call.kind == Enum.TooltipDataType.Item then call.fn(GameTooltip, { id = id }) end
  end
  local extra = {}
  for i = 2, #GameTooltip._lines do extra[#extra + 1] = GameTooltip._lines[i] end
  return (table.concat(extra, "\n"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

function WoW.TooltipText(tip)
  local text = table.concat((tip or GameTooltip)._lines, "\n")
  return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

function WoW.Fire(event, ...)
  return WoW.Frame(function(...)
    for _, f in ipairs(WoW.frames) do
      local unit = f._units and f._units[event]
      if f._events[event] and f._scripts.OnEvent and (not unit or unit == ...) then f._scripts.OnEvent(f, event, ...) end
    end
  end, ...)
end

function WoW.Slash(line)
  local cmd, rest = line:match("^(/%S+)%s*(.-)$")
  for key, fn in pairs(SlashCmdList) do
    for i = 1, 9 do
      local s = _G["SLASH_" .. key .. i]
      if s and s:lower() == cmd:lower() then return WoW.Frame(fn, rest) end
    end
  end
  error("commande inconnue dans le test : " .. tostring(cmd))
end

function WoW.Click(w, mouseButton)
  if w._disabled then return end
  if w._kind == "CheckButton" then w._checked = not w._checked end
  assert(w._scripts.OnClick, "ce widget n'a pas de script OnClick")
  WoW.Frame(w._scripts.OnClick, w, mouseButton or "LeftButton")
end

function WoW.Type(editBox, text)
  editBox._text = text
  assert(editBox._scripts.OnEnterPressed, "cette zone n'a pas de script OnEnterPressed")
  WoW.Frame(editBox._scripts.OnEnterPressed, editBox)
end
