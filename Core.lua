local ADDON_NAME, ns = ...
local L = ns.L

ns.name = ADDON_NAME

local function Metadata(field)
  local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  if not get then return nil end
  local ok, value = pcall(get, ADDON_NAME, field)
  if ok and type(value) == "string" and value ~= "" then return value end
end

ns.title = Metadata("Title") or ADDON_NAME
local version = Metadata("Version")
ns.VERSION = (version and not version:find("@", 1, true)) and version or "dev"

local function Format(fmt, ...)
  fmt = tostring(fmt)
  if select("#", ...) == 0 then return fmt end
  local args = { ... }
  for i = 1, select("#", ...) do args[i] = tostring(args[i]) end
  return fmt:format(unpack(args))
end

function ns.Print(fmt, ...)
  print("|cff33ccff" .. ns.title .. "|r : " .. Format(fmt, ...))
end

function ns.Log(fmt, ...)
  if not ns.db or ns.db.chatMessages ~= false then ns.Print(fmt, ...) end
end

ns.DEFAULTS = {
  chatMessages = true,
}

local migrations = {}
function ns.Migrate(fn) migrations[#migrations + 1] = fn end

local function Merge(dst, src)
  for key, value in pairs(src) do
    if dst[key] == nil then
      dst[key] = type(value) == "table" and CopyTable(value) or value
    elseif type(value) == "table" and type(dst[key]) == "table" and next(value) ~= nil then
      Merge(dst[key], value)
    end
  end
end

local DB_NAME = ADDON_NAME .. "DB"

local function InitDB()
  local db = _G[DB_NAME]
  if type(db) ~= "table" then db = {} end
  for _, fn in ipairs(migrations) do fn(db) end
  Merge(db, ns.DEFAULTS)
  _G[DB_NAME] = db
  ns.db = db
end

local function Run(list, event, ...)
  if not list then return end
  for _, fn in ipairs(list) do
    local ok, err = pcall(fn, ...)
    if not ok then ns.Print("|cffff4444%s|r (%s)", tostring(err), event) end
  end
end

local handlers = {}
local eventFrame = CreateFrame("Frame")

function ns.On(event, fn)
  if not handlers[event] then
    handlers[event] = {}
    pcall(eventFrame.RegisterEvent, eventFrame, event)
  end
  table.insert(handlers[event], fn)
end

local unitFrames = {}

function ns.OnUnit(event, unit, fn)
  local f = unitFrames[unit]
  if not f then
    f = CreateFrame("Frame")
    f.handlers = {}
    f:SetScript("OnEvent", function(self, e, ...) Run(self.handlers[e], e, ...) end)
    unitFrames[unit] = f
  end
  if not f.handlers[event] then
    f.handlers[event] = {}
    if not (f.RegisterUnitEvent and pcall(f.RegisterUnitEvent, f, event, unit)) then
      pcall(f.RegisterEvent, f, event)
    end
  end
  table.insert(f.handlers[event], fn)
end

local loadCallbacks = {}
function ns.OnLoad(fn) loadCallbacks[#loadCallbacks + 1] = fn end
function ns.OnLogin(fn) ns.On("PLAYER_LOGIN", fn) end

eventFrame:SetScript("OnEvent", function(_, event, ...)
  if event == "ADDON_LOADED" and ... == ADDON_NAME then
    InitDB()
    for _, fn in ipairs(loadCallbacks) do fn() end
  end
  Run(handlers[event], event, ...)
end)
ns.On("ADDON_LOADED", function() end)

local commands, commandOrder = {}, {}
local slash = "/" .. ADDON_NAME:lower()

function ns.RegisterCommand(name, fn, help, usage)
  name = name:lower()
  if not commands[name] then commandOrder[#commandOrder + 1] = name end
  commands[name] = { fn = fn, help = help, usage = usage }
end

local function Help()
  ns.Print(L.HELP_TITLE)
  for _, name in ipairs(commandOrder) do
    local c = commands[name]
    print(("  %s %s%s - %s"):format(slash, name, c.usage and (" " .. c.usage) or "", c.help or ""))
  end
end

ns.RegisterCommand("options", function()
  if ns.ToggleOptions then ns.ToggleOptions() end
end, L.HELP_OPTIONS)
ns.RegisterCommand("version", function()
  ns.Print(L.VERSION, ns.VERSION)
end, L.HELP_VERSION)

local KEY = ADDON_NAME:upper()
_G["SLASH_" .. KEY .. "1"] = slash
SlashCmdList[KEY] = function(msg)
  local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = cmd:lower()
  if cmd == "" then
    if ns.DefaultCommand then return ns.DefaultCommand() end
    return Help()
  end
  if cmd == "help" or cmd == "?" then return Help() end
  local c = commands[cmd]
  if not c then
    ns.Print(L.UNKNOWN_COMMAND, cmd)
    return Help()
  end
  c.fn(rest)
end

ns.OnLoad(function()
  for i, alias in ipairs(ns.SLASH_ALIASES or {}) do
    _G["SLASH_" .. KEY .. (i + 1)] = alias
  end
end)
