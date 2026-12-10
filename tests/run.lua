local filter = arg and arg[1]

local function Lines(cmd)
  local out, p = {}, io.popen(cmd)
  for line in p:lines() do out[#out + 1] = line end
  p:close()
  return out
end

local function ReadFile(path)
  local f = assert(io.open(path, "rb"))
  local s = f:read("*a")
  f:close()
  return s
end

local toc = Lines("ls *.toc 2>/dev/null")[1]
assert(toc, "aucun fichier .toc : lancez ce script depuis la racine du dépôt")
local ADDON = toc:gsub("%.toc$", "")
local files, metadata = {}, {}
for line in ReadFile(toc):gmatch("[^\r\n]+") do
  local key, value = line:match("^##%s*([%w%-_]+)%s*:%s*(.-)%s*$")
  if key then
    metadata[key] = value
  elseif not line:match("^%s*#") and line:match("%S") then
    files[#files + 1] = (line:gsub("\\", "/"):gsub("%s+$", ""))
  end
end

local failures, warnings, passed = {}, {}, 0
local function Fail(msg) failures[#failures + 1] = msg end
local function Warn(msg) warnings[#warnings + 1] = msg end

local function Load(locale, savedVariables, overrides)
  local env = setmetatable({}, { __index = _G })
  env._G = env
  local mock = assert(loadfile("tests/wowmock.lua"))
  setfenv(mock, env)
  local meta = metadata
  if overrides then
    meta = {}
    for key, value in pairs(metadata) do meta[key] = value end
    for key, value in pairs(overrides) do meta[key] = value end
  end
  mock(locale, meta)
  local dbName = metadata.SavedVariables
  if dbName and savedVariables then env[dbName] = savedVariables end
  local ns = {}
  for _, file in ipairs(files) do
    if not file:match("%.lua$") then
      error(file .. " : seuls les fichiers .lua sont gérés par les tests")
    end
    local chunk, err = loadfile(file)
    if not chunk then error(err, 0) end
    setfenv(chunk, env)
    chunk(ADDON, ns)
  end
  env.WoW.Fire("ADDON_LOADED", ADDON)
  env.WoW.Fire("PLAYER_LOGIN")
  return env, ns
end

local LANGS = { "enUS", "enGB", "frFR", "deDE", "esES", "esMX", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW" }
local env, ns
local translations = {}
for _, lang in ipairs(LANGS) do
  local ok, e, n = pcall(Load, lang)
  if not ok then
    Fail(("chargement en %s : %s"):format(lang, tostring(e)))
  else
    local ok2, err2 = pcall(function()
      e.WoW.Slash("/" .. ADDON:lower() .. " help")
      if n.ToggleOptions then n.ToggleOptions(); n.ToggleOptions() end
    end)
    if not ok2 then Fail(("aide ou options en %s : %s"):format(lang, tostring(err2))) end
    if lang == "enUS" then env, ns = e, n end
    local texts = n.LOCALES and n.LOCALES[lang]
    if texts and texts ~= n.LOCALES.enUS then translations[lang] = texts end
  end
end

if ns and ns.LOCALES then
  local en = ns.LOCALES.enUS
  local function Placeholders(s)
    local t = {}
    for p in tostring(s):gmatch("%%[%d%.]*[sdif]") do t[#t + 1] = p end
    return table.concat(t, " ")
  end
  for lang, texts in pairs(translations) do
    do
      local missing = 0
      for key in pairs(en) do if texts[key] == nil then missing = missing + 1 end end
      for key, text in pairs(texts) do
        if en[key] == nil then
          Fail(("traduction %s : clé %s absente de enUS"):format(lang, key))
        elseif Placeholders(text) ~= Placeholders(en[key]) then
          Fail(("traduction %s.%s : %q au lieu de %q"):format(lang, key, Placeholders(text), Placeholders(en[key])))
        end
      end
      if missing > 0 then Warn(("%s : %d texte(s) affiché(s) en anglais"):format(lang, missing)) end
    end
  end
  local used = {}
  for _, file in ipairs(files) do
    if not file:match("Locales") then
      local code = ReadFile(file):gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", "")
      for key in code:gmatch("L%.([%u_][%u%d_]*)") do
        used[key] = true
        if en[key] == nil then Fail(("%s : L.%s n'existe pas dans enUS"):format(file, key)) end
      end
    end
  end
  for key in pairs(en) do
    if not used[key] then Warn("clé enUS jamais utilisée dans le code : " .. key) end
  end
end

local T = {}
function T.eq(actual, expected, msg)
  if actual ~= expected then
    error(("%s\n      attendu : %s\n      obtenu  : %s"):format(msg or "valeurs différentes",
          tostring(expected), tostring(actual)), 2)
  end
end
function T.ok(value, msg) if not value then error(msg or "condition fausse", 2) end end
function T.contains(text, part, msg)
  if not tostring(text):find(part, 1, true) then
    error(("%s\n      texte : %s\n      cherché : %s"):format(msg or "texte absent", tostring(text), part), 2)
  end
end
T.load = function(locale, saved, meta) return Load(locale or "enUS", saved, meta) end
T.ADDON = ADDON

for _, path in ipairs(Lines("ls tests/test_*.lua 2>/dev/null")) do
  local chunk, err = loadfile(path)
  if not chunk then
    Fail(err)
  else
    local tests = chunk(T)
    if type(tests) ~= "table" then Fail(path .. " doit se terminer par « return tests »") end
    local names = {}
    for name in pairs(tests or {}) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
      if not filter or name:find(filter, 1, true) then
        local ok, e = pcall(tests[name], T)
        if ok then passed = passed + 1 else Fail(("%s › %s\n      %s"):format(path, name, tostring(e))) end
      end
    end
  end
end

table.sort(warnings)
for _, w in ipairs(warnings) do print("  avertissement : " .. w) end
for _, f in ipairs(failures) do print("  ÉCHEC : " .. f) end
print(("%s : %d test(s) réussi(s), %d échec(s), %d avertissement(s)"):format(ADDON, passed, #failures, #warnings))
os.exit(#failures == 0 and 0 or 1)
