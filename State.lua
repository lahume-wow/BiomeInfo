local _, ns = ...

local WATER_DELAY = 1.5
local TICK = 0.5

local state = { water = false, mounted = false }
local listeners = {}
local seenWater, stableFor = false, 0

local function Read(fn)
  if type(fn) ~= "function" then return false end
  local ok, value = pcall(fn)
  if not ok or (issecretvalue and issecretvalue(value)) then return false end
  return value and true or false
end

function ns.InWater() return state.water end
function ns.Mounted() return state.mounted end
function ns.OnStateChange(fn) listeners[#listeners + 1] = fn end

function ns.CheckState(elapsed)
  local changed = false
  local mounted = Read(IsMounted)
  if mounted ~= state.mounted then
    state.mounted = mounted
    changed = true
  end
  local water = Read(IsSwimming)
  if water ~= seenWater then
    seenWater, stableFor = water, 0
  else
    stableFor = stableFor + (elapsed or 0)
  end
  if water ~= state.water and stableFor >= WATER_DELAY then
    state.water = water
    changed = true
  end
  if changed then
    for _, fn in ipairs(listeners) do fn(state) end
  end
end

ns.OnLogin(function()
  ns.CheckState(0)
  if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(TICK, function() ns.CheckState(TICK) end)
  end
end)

ns.On("PLAYER_MOUNT_DISPLAY_CHANGED", function() ns.CheckState(0) end)
