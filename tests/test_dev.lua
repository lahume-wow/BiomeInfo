local T = ...
local tests = {}

local HYJAL = 16597

local function Load(saved, meta)
  local env, ns = T.load("enUS", saved, meta)
  env.WoW.areaNames.enUS = { [HYJAL] = "Hyjal Summit", [16607] = "Ruins", [16608] = "Camp" }
  return env, ns
end

local function Hyjal(env, subzone)
  env.WoW.SetPlace("Hyjal Summit", subzone, "Hyjal Summit", 1234)
end

local function Entry(ns, subzone)
  local s = ns.db.devSurvey
  for _, key in ipairs(s.order) do
    local e = s.entries[key]
    if e.subzone == subzone then return e, key end
  end
end

local function OpenDev(env, ns)
  env.WoW.Slash("/biome dev")
  return ns.GetDevTab()
end

tests["relevé: rien sans Start, et rien du tout dans une version publiée"] = function()
  local env, ns = Load()
  Hyjal(env, "Ruins")
  T.eq(ns.db.devSurvey, nil, "pas de relevé sans Start")
  local released, rns = Load(nil, { Version = "1.4.1" })
  T.eq(rns.BuildDevTab, nil, "pas d'onglet Dev")
  T.eq(rns.GetDevTab, nil)
  rns.ToggleOptions()
  T.eq(#rns.GetOptionsFrame().tabs, 4)
  released.WoW.Slash("/biome dev start")
  Hyjal(released, "Ruins")
  T.eq(rns.db.devSurvey, nil, "aucune donnée")
end

tests["relevé: Start relève l'endroit actuel, puis chaque nouvelle sous-zone"] = function()
  local env, ns = Load()
  Hyjal(env, "Ruins")
  env.WoW.ClearChat()
  env.WoW.Slash("/biome dev start")
  local s = ns.db.devSurvey
  T.eq(s.recording, true)
  T.eq(#s.order, 1, "l'endroit actuel tout de suite")
  local ruins = Entry(ns, "Ruins")
  T.eq(ruins.areas[1], 16607, "le numéro de la sous-zone")
  T.eq(ruins.place.id, HYJAL, "le lieu reconnu par l'addon")
  T.contains(env.WoW.Chat(), "Hyjal Summit > Ruins #16607")
  Hyjal(env, "Camp")
  T.eq(#s.order, 2)
  Hyjal(env, "Ruins")
  T.eq(#s.order, 2, "un endroit déjà relevé n'est pas ajouté deux fois")
  T.eq(ruins.visits, 2)
  Hyjal(env, "")
  T.ok(Entry(ns, ""), "l'endroit sans sous-zone a sa ligne")
  local dev = OpenDev(env, ns)
  T.ok(ns.GetOptionsFrame():IsShown())
  T.ok(dev.rows[1]:IsVisible(), "/biome dev ouvre l'onglet Dev")
  T.contains(dev.rows[1].text:GetText(), "no subzone", "le plus récent en haut")
  T.contains(dev.rows[2].text:GetText(), "Camp")
  T.contains(dev.rows[3].text:GetText(), "Ruins")
  T.contains(dev.rows[3].text:GetText(), "#16607")
  T.eq(dev.sheet.title:GetText(), "Hyjal Summit (no subzone)", "la fiche suit l'endroit actuel")
  env.WoW.Click(dev.rows[3])
  T.eq(dev.sheet.title:GetText(), "Hyjal Summit > Ruins", "un clic ouvre la fiche")
  Hyjal(env, "Camp")
  T.eq(dev.sheet.title:GetText(), "Hyjal Summit > Ruins", "une fiche ouverte à la main reste affichée")
  env.WoW.Click(dev.rows[2])
  Hyjal(env, "Ruins")
  T.eq(dev.sheet.title:GetText(), "Hyjal Summit > Ruins", "la fiche de l'endroit actuel suit de nouveau")
end

tests["relevé: la fiche note biomes, description, types, monstres et buffs"] = function()
  local env, ns = Load()
  Hyjal(env, "Ruins")
  env.WoW.Slash("/biome dev start")
  local sheet = OpenDev(env, ns).sheet
  local ruins = Entry(ns, "Ruins")
  env.WoW.Click(sheet.biomes.SNOWY)
  T.eq(ruins.biomes.SNOWY, true)
  T.ok(sheet.biomes.SNOWY.on)
  env.WoW.Click(sheet.biomes.SNOWY)
  T.eq(ruins.biomes.SNOWY, nil, "un second clic décoche")
  T.ok(not sheet.biomes.SNOWY.on)

  sheet.edit._text = "neige à droite"
  sheet.edit._scripts.OnTextChanged(sheet.edit, true)
  T.eq(ruins.text, "neige à droite")

  env.WoW.units.target = { name = "Snow Giant", type = "Giant" }
  env.WoW.Fire("PLAYER_TARGET_CHANGED")
  T.eq(ruins.types.GIANT, true, "le type du monstre ciblé est coché")
  T.eq(ruins.seen["Snow Giant"], "GIANT")
  T.contains(sheet.seen:GetText(), "Snow Giant")
  T.ok(sheet.types.GIANT.on)
  env.WoW.Click(sheet.types.GIANT)
  T.eq(ruins.types.GIANT, nil)
  env.WoW.units.mouseover = { name = "Stone Giant", type = "Giant" }
  env.WoW.Fire("UPDATE_MOUSEOVER_UNIT")
  T.eq(ruins.seen["Stone Giant"], "GIANT")
  T.eq(ruins.types.GIANT, nil, "un type décoché à la main reste décoché")
  env.WoW.units.target = { name = "Somebody", type = "Humanoid", player = true }
  env.WoW.Fire("PLAYER_TARGET_CHANGED")
  T.eq(ruins.seen.Somebody, nil, "les joueurs sont ignorés")
  env.WoW.units.target = { name = "Guard", type = "Humanoid", hostile = false }
  env.WoW.Fire("PLAYER_TARGET_CHANGED")
  T.eq(ruins.seen.Guard, nil, "les PNJ amicaux aussi")

  env.WoW.auras = { { spellId = 1318000, name = "Authority", icon = 135 } }
  env.WoW.ClearChat()
  Hyjal(env, "Camp")
  T.contains(env.WoW.Chat(), "+Authority", "le buff apparu est signalé en entrant")
  local camp = Entry(ns, "Camp")
  T.ok(camp.buffs[1318000])
  T.eq(ruins.buffs[1318000], nil)
  T.contains(sheet.buffs[1].text:GetText(), "Authority")
  T.contains(sheet.buffs[1].text:GetText(), "new here", "absent ailleurs")
  env.WoW.auras = { { spellId = 1318000, name = "Authority", icon = 135 }, { spellId = 7, name = "Food", icon = 1 } }
  env.WoW.Fire("UNIT_AURA", "player")
  T.eq(camp.buffs[7], nil, "les buffs sont lus un peu après")
  env.WoW.RunTimers()
  T.ok(camp.buffs[7])
end

tests["relevé: capture d'écran, fenêtre cachée le temps de la prendre"] = function()
  local env, ns = Load()
  Hyjal(env, "Ruins")
  env.WoW.Slash("/biome dev start")
  local dev = OpenDev(env, ns)
  local f = ns.GetOptionsFrame()
  env.WoW.Click(dev.sheet.shot)
  T.eq(env.WoW.screenshots, 1)
  T.ok(not f:IsShown(), "fenêtre cachée pendant la capture")
  local ruins = Entry(ns, "Ruins")
  T.eq(#ruins.shots, 1)
  T.eq(ruins.shots[1].at, env.WoW.clock)
  T.contains(ruins.shots[1].file, "WoWScrnShot_")
  env.WoW.Fire("SCREENSHOT_SUCCEEDED")
  T.ok(f:IsShown(), "la fenêtre revient")
  T.contains(dev.sheet.shots:GetText(), "1 screenshot")
  T.contains(dev.rows[1].tags:GetText(), "1 shot")
  env.WoW.Slash("/biome dev shot")
  T.eq(env.WoW.screenshots, 2)
  T.ok(not f:IsShown())
  env.WoW.RunTimers()
  T.ok(f:IsShown(), "elle revient même sans signal du jeu")
end

tests["relevé: Stop, Clear, et reprise après une déconnexion"] = function()
  local saved = {}
  local env, ns = Load(saved)
  Hyjal(env, "Ruins")
  env.WoW.Slash("/biome dev start")
  local dev = OpenDev(env, ns)
  T.eq(dev.toggle:GetText(), "Stop")
  T.ok(not dev.clear:IsEnabled(), "Clear grisé pendant un relevé")

  local env2, ns2 = Load(saved)
  T.contains(env2.WoW.Chat(), "survey resumed — 1 places")
  local s = ns2.db.devSurvey
  T.eq(#s.order, 2, "l'endroit où l'on réapparaît est relevé")
  T.ok(Entry(ns2, "Ruins"), "la liste est intacte")
  Hyjal(env2, "Camp")
  T.eq(#s.order, 3, "le relevé continue")
  env2.WoW.Slash("/biome dev stop")
  T.eq(s.recording, false)
  Hyjal(env2, "Tower")
  T.eq(#s.order, 3, "plus rien après Stop")
  env2.WoW.Slash("/biome dev start")
  T.eq(#s.order, 4, "Start reprend la même liste")
  env2.WoW.Slash("/biome dev stop")
  local dev2 = OpenDev(env2, ns2)
  T.eq(dev2.toggle:GetText(), "Start")
  T.ok(dev2.clear:IsEnabled())
  env2.WoW.Click(dev2.clear)
  T.eq(ns2.db.devSurvey, nil, "seul Clear efface")
  T.ok(dev2.empty:IsShown())
end

tests["relevé: export en JSON pour l'admin"] = function()
  local env, ns = Load()
  Hyjal(env, "Ruins")
  env.WoW.Slash("/biome dev start")
  Entry(ns, "Ruins").text = 'brume "épaisse"'
  local dev = OpenDev(env, ns)
  env.WoW.Click(dev.copy)
  local copy = ns.GetCopyFrame()
  T.ok(copy:IsShown())
  T.contains(copy.title:GetText(), "survey")
  local text = copy.edit:GetText()
  T.contains(text, '"survey":1')
  T.contains(text, '"subzone":"Ruins"')
  T.contains(text, '"areas":[16607]')
  T.contains(text, '"text":"brume \\"épaisse\\""')
  T.contains(ns.DevExport(), '"key":"Hyjal Summit|Ruins|Hyjal Summit"')
  T.contains(text, '"key":"Hyjal Summit||Ruins||Hyjal Summit"', "le jeu affiche || comme un seul |")
  T.eq(select(2, text:gsub("{", "")), select(2, text:gsub("}", "")), "accolades équilibrées")
  T.eq(select(2, text:gsub("%[", "")), select(2, text:gsub("%]", "")), "crochets équilibrés")
end

return tests
