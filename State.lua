local _, ns = ...

local TICK = 0.5
local WATER_OPTIONS = { "ignoreWater", "waterDelay", "autoWater" }

local state = { water = false, mounted = false }
local listeners = {}
local seenWater, stableFor = false, 0

local function Read(fn)
  if type(fn) ~= "function" then return false end
  local ok, value = pcall(fn)
  if not ok or (issecretvalue and issecretvalue(value)) then return false end
  return value and true or false
end

local function OnTaxi()
  return UnitOnTaxi and UnitOnTaxi("player")
end

function ns.InWater() return state.water end
function ns.Mounted() return state.mounted end
function ns.OnStateChange(fn) listeners[#listeners + 1] = fn end

function ns.CheckState(elapsed)
  if not ns.db then return end
  local changed = false
  local mounted = Read(IsMounted) and not Read(OnTaxi)
  if mounted ~= state.mounted then
    state.mounted = mounted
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
