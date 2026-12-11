local _, ns = ...

local TICK = 0.5
local WATER_OPTIONS = { "ignoreWater", "waterDelay", "autoWater" }

local DAWN, DUSK = 5 * 60 + 30, 21 * 60

local state = { water = false, mounted = false, time = nil }
local listeners = {}
local seenWater, stableFor = false, 0
local timeKnown = false

local function Read(fn)
  if type(fn) ~= "function" then return false end
  local ok, value = pcall(fn)
  if not ok or (issecretvalue and issecretvalue(value)) then return false end
  return value and true or false
end

local function OnTaxi()
  return UnitOnTaxi and UnitOnTaxi("player")
end

local function Bound(value, fallback)
  return type(value) == "number" and value or fallback
end

function ns.DayBounds()
  return Bound(GAMETIME_DAWN, DAWN), Bound(GAMETIME_DUSK, DUSK)
end

local function ServerMinutes()
  if type(GetGameTime) ~= "function" then return nil end
  local ok, hour, minute = pcall(GetGameTime)
  if not ok or (issecretvalue and (issecretvalue(hour) or issecretvalue(minute))) then return nil end
  if type(hour) ~= "number" or type(minute) ~= "number" then return nil end
  return hour * 60 + minute
end

function ns.FormatMinutes(minutes)
  return ("%d:%02d"):format(math.floor(minutes / 60) % 24, minutes % 60)
end

function ns.ServerTime()
  local minutes = ServerMinutes()
  return minutes and ns.FormatMinutes(minutes)
end

local function Period()
  local minutes = ServerMinutes()
  if not minutes then return nil end
  local dawn, dusk = ns.DayBounds()
  if minutes >= dawn and minutes < dusk then return "DAY" end
  return "NIGHT"
end

function ns.InWater() return state.water end
function ns.Mounted() return state.mounted end
function ns.TimeOfDay() return state.time end
function ns.OnStateChange(fn) listeners[#listeners + 1] = fn end

function ns.CheckState(elapsed)
  if not ns.db then return end
  local changed = false
  local mounted = Read(IsMounted) and not Read(OnTaxi)
  if mounted ~= state.mounted then
    state.mounted = mounted
    changed = true
  end
  local period = Period()
  if not timeKnown then
    state.time, timeKnown = period, true
  elseif period ~= state.time then
    state.time = period
    changed = true
  end
  local ignore = ns.db.ignoreWater
  local water = not ignore and Read(IsSwimming)
  if water ~= seenWater then
    seenWater, stableFor = water, 0
  else
    stableFor = stableFor + (elapsed or 0)
  end
  local delay = tonumber(ns.db.waterDelay) or ns.DEFAULTS.waterDelay
  if water ~= state.water and (ignore or stableFor >= delay) then
    state.water = water
    changed = true
  end
  if changed then
    for _, fn in ipairs(listeners) do fn(state) end
  end
end

function ns.ResetWaterOptions()
  for _, key in ipairs(WATER_OPTIONS) do ns.db[key] = ns.DEFAULTS[key] end
  ns.CheckState(0)
end

ns.OnLogin(function()
  ns.CheckState(0)
  if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(TICK, function() ns.CheckState(TICK) end)
  end
end)

for _, event in ipairs({ "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED" }) do
  ns.On(event, function() ns.CheckState(0) end)
end
