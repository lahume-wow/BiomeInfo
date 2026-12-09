local _, ns = ...

local SIZE = 10
local MIN_SPAWNS = 12

local decoded = {}

local function Grid(zoneID)
  if decoded.zone == zoneID then return decoded.grid end
  local source = ns.MONSTER_GRID[zoneID]
  local grid = false
  if source then
    grid = {}
    for key, data in pairs(source) do
      local counts = {}
      for i = 1, #data - 3, 4 do
        counts[tonumber(data:sub(i, i + 1), 36)] = tonumber(data:sub(i + 2, i + 3), 36)
      end
      grid[key] = counts
    end
  end
  decoded.zone, decoded.grid = zoneID, grid
  return grid
end

local function Secret(v)
  return issecretvalue and issecretvalue(v)
end

local function Position(mapID)
  if not (C_Map and C_Map.GetPlayerMapPosition) then return nil end
  local ok, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
  if not ok or Secret(pos) or type(pos) ~= "table" then return nil end
  local x, y = pos.x, pos.y
  if Secret(x) or Secret(y) then return nil end
  if (x == nil or y == nil) and pos.GetXY then
    local got
    got, x, y = pcall(pos.GetXY, pos)
    if not got or Secret(x) or Secret(y) then return nil end
  end
  if type(x) ~= "number" or type(y) ~= "number" then return nil end
  if x < 0 or x > 1 or y < 0 or y > 1 or (x == 0 and y == 0) then return nil end
  return x, y
end

local function Cell(v)
  return math.min(SIZE - 1, math.floor(v * SIZE))
end

local function Around(grid, cx, cy, radius)
  local counts, total = {}, 0
  for key, cells in pairs(grid) do
    local n = 0
    for y = math.max(0, cy - radius), math.min(SIZE - 1, cy + radius) do
      for x = math.max(0, cx - radius), math.min(SIZE - 1, cx + radius) do
        n = n + (cells[x + y * SIZE] or 0)
      end
    end
    counts[key] = n
    total = total + n
  end
  return counts, total
end

local rank = {}
for i, key in ipairs(ns.CREATURE_ORDER) do rank[key] = i end

local function Build(loc, counts, total)
  local zone = loc.monsterShares
  local monsters, set, shares = {}, {}, {}
  for _, key in ipairs(loc.monsters) do
    local share = math.floor((counts[key] or 0) * 100 / total + 0.5)
    if share == 0 and (counts[key] or 0) > 0 then share = 1 end
    monsters[#monsters + 1] = key
    shares[key] = share
    set[key] = share > 0 and ns.PresenceLevel(share) or 0
  end
  table.sort(monsters, function(a, b)
    if shares[a] ~= shares[b] then return shares[a] > shares[b] end
    if zone[a] ~= zone[b] then return zone[a] > zone[b] end
    return rank[a] < rank[b]
  end)
  return { monsters = monsters, monsterSet = set, monsterShares = shares, zoneShares = zone, nearby = true }
end

local cache = {}

function ns.MonsterView(loc)
  loc = loc or ns.Location()
  if loc.instance or not loc.place or #loc.monsters == 0 then return loc end
  local zoneID = loc.place.parent or loc.place.id
  local grid = Grid(zoneID)
  if not grid then return loc end
  local mapID = ns.ZoneMapID(zoneID)
  local x, y
  if mapID then x, y = Position(mapID) end
  if not x then return loc end
  local cx, cy = Cell(x), Cell(y)
  local cell = cx + cy * SIZE
  if cache.loc == loc and cache.cell == cell then return cache.view end
  local counts, total = Around(grid, cx, cy, 1)
  if total < MIN_SPAWNS then counts, total = Around(grid, cx, cy, 2) end
  local view = total >= MIN_SPAWNS and Build(loc, counts, total) or loc
  cache.loc, cache.cell, cache.view = loc, cell, view
  return view
end

local shown, shownKey

local function ViewKey(view)
  local parts = { view.nearby and "+" or "-" }
  for _, key in ipairs(view.monsters) do parts[#parts + 1] = key .. (view.monsterSet[key] or 0) end
  return table.concat(parts, ",")
end

function ns.MarkViewShown(view)
  shown, shownKey = view, ViewKey(view)
end

local function Watch()
  if not (ns.db.showMonsterTypes or ns.db.showMonsterItems) then return end
  local frame = ns.GetFrame and ns.GetFrame()
  if not (frame and frame:IsShown()) then return end
  local view = ns.MonsterView()
  if view == shown then return end
  local key = ViewKey(view)
  shown = view
  if key == shownKey then return end
  shownKey = key
  if ns.RefreshUI then ns.RefreshUI() end
end

ns.OnLogin(function()
  if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(1, Watch) end
end)
