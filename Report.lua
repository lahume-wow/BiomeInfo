local _, ns = ...
local L = ns.L

local copyFrame

local function MapID()
  local get = C_Map and C_Map.GetBestMapForUnit
  if not get then return nil end
  local ok, id = pcall(get, "player")
  if ok and not (issecretvalue and issecretvalue(id)) and type(id) == "number" then return id end
end

local function Describe(entry)
  local parts = { L.WHERE_ZONE:format(entry.zone ~= "" and entry.zone or "-") }
  if entry.subzone ~= "" then parts[#parts + 1] = L.WHERE_SUBZONE:format(entry.subzone) end
  if entry.instance ~= "" then
    parts[#parts + 1] = L.WHERE_INSTANCE:format(entry.instance, tostring(entry.instanceID or "?"))
  end
  if entry.map then parts[#parts + 1] = L.WHERE_MAP:format(tostring(entry.map)) end
  return table.concat(parts, " | ")
end

function ns.NoteUnknownPlace(loc)
  loc = loc or ns.Location()
  if not ns.db.reportUnknown or loc.place then return end
  if not (loc.zone or loc.subzone or loc.instance) then return end
  local key = table.concat({ loc.zone or "", loc.subzone or "", loc.instance or "" }, "|")
  if ns.db.unknownPlaces[key] then return end
  ns.db.unknownPlaces[key] = {
    zone = loc.zone or "",
    subzone = loc.subzone or "",
    instance = loc.instance or "",
    instanceID = loc.instanceID,
    map = MapID(),
  }
  ns.Log(L.UNKNOWN_NOTED, loc.name or "?")
end

local function CreateCopyFrame()
  local f = CreateFrame("Frame", nil, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  f:SetSize(480, 240)
  f:SetPoint("CENTER")
  f:SetFrameStrata("DIALOG")
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  if f.SetBackdrop then
    f:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 32, edgeSize = 32,
      insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
  end
  f.title = f:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  f.title:SetPoint("TOP", 0, -16)
  f.hint = f:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  f.hint:SetPoint("BOTTOM", 0, 16)
  f.hint:SetText(L.COPY_HINT)
  local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", -6, -6)

  local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 20, -38)
  scroll:SetPoint("BOTTOMRIGHT", -36, 34)
  local edit = CreateFrame("EditBox", nil, scroll)
  edit:SetMultiLine(true)
  edit:SetAutoFocus(false)
  edit:SetFontObject(ChatFontNormal)
  edit:SetWidth(420)
  edit:SetScript("OnEscapePressed", function() f:Hide() end)
  scroll:SetScrollChild(edit)
  f.edit = edit
  return f
end

function ns.ShowCopyText(title, text)
  copyFrame = copyFrame or CreateCopyFrame()
  copyFrame.title:SetText(title)
  copyFrame.edit:SetText(text)
  copyFrame:Show()
  copyFrame.edit:SetFocus()
  copyFrame.edit:HighlightText()
end

function ns.ShowUnknownPlaces()
  local lines = {}
  for _, entry in pairs(ns.db.unknownPlaces) do lines[#lines + 1] = Describe(entry) end
  if #lines == 0 then
    ns.Print(L.UNKNOWN_NONE)
    return
  end
  table.sort(lines)
  ns.ShowCopyText(L.UNKNOWN_TITLE, table.concat(lines, "\n"))
end

function ns.GetCopyFrame() return copyFrame end

ns.OnPlaceChange(function(loc) ns.NoteUnknownPlace(loc) end)

ns.RegisterCommand("unknown", function(rest)
  if rest == "clear" then
    ns.db.unknownPlaces = {}
    ns.Print(L.UNKNOWN_CLEARED)
    return
  end
  ns.ShowUnknownPlaces()
end, L.HELP_UNKNOWN)
