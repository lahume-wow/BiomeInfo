local T = ...
local tests = {}

local SEAL, MARK, TIGERBANE, BLISTERPAW, DEMONSLAYER = 13209, 23206, 1465, 286568, 13044

local function Types(ns)
  return table.concat(ns.Location().monsters, ",")
end

local function Shown(pool)
  local ids = {}
  for _, row in ipairs(pool) do
    if row:IsShown() then ids[#ids + 1] = row.item.id end
  end
  return table.concat(ids, " ")
end

local function Icons(ns)
  local labels = {}
  for _, icon in ipairs(ns.GetBanner().monsterIcons) do
    if icon:IsShown() then labels[#labels + 1] = icon.label end
  end
  return table.concat(labels, ",")
end

local function Mount(env, value)
  env.WoW.mounted = value
  env.WoW.Fire("PLAYER_MOUNT_DISPLAY_CHANGED")
end

tests["monstres: tous les types du lieu, du plus présent au moins présent"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(Types(ns), "BEAST,UNDEAD,HUMANOID,DEMON,DRAGONKIN,ELEMENTAL")
  local set = ns.Location().monsterSet
  T.eq(set.BEAST, 3)
  T.eq(set.UNDEAD, 3)
  T.eq(set.HUMANOID, 3)
  T.eq(set.DEMON, 1)
  T.eq(set.GIANT, nil)
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(Types(ns), "HUMANOID,BEAST")
  ns.MONSTERS[12].DRAGONKIN = 0
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(ns.Location().monsterSet.DRAGONKIN, 1, "seulement des rares ou des boss : un point")
  ns.MONSTERS[12].DRAGONKIN = nil
  env.WoW.SetPlace("Winterspring", "Everlook")
  T.eq(Types(ns), "BEAST,HUMANOID,DEMON,DRAGONKIN,GIANT,UNDEAD", "la sous-zone prend les types de sa zone")
  T.eq(ns.Location().monsterSet.DEMON, 2)
  env.WoW.SetPlace("The Deadmines", nil, "The Deadmines", 36)
  T.eq(Types(ns), "HUMANOID,MECHANICAL,BEAST")
  env.WoW.SetPlace("The Shaper's Terrace", "")
  T.eq(Types(ns), "BEAST,ELEMENTAL,GIANT")
  env.WoW.SetPlace("Nowhere", "")
  T.eq(Types(ns), "")
end

tests["monstres: une sous-zone qui a ses propres types les utilise"] = function()
  local env, ns = T.load()
  ns.MONSTERS[2255] = { GIANT = 70, BEAST = 30 }
  env.WoW.SetPlace("Winterspring", "Everlook")
  T.eq(ns.Location().place.id, 2255)
  T.eq(Types(ns), "GIANT,BEAST")
  ns.MONSTERS[2255] = nil
  env.WoW.SetPlace("Winterspring", "Everlook")
  T.eq(ns.Location().monsterShares, ns.MONSTERS[618], "sinon ceux de sa zone")
end

tests["monstres: ni événement, ni invocation, ni type tenu par un seul rare"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Moonglade", "")
  T.eq(Types(ns), "HUMANOID,ELEMENTAL", "sans Omen de la Fête lunaire")
  env.WoW.SetPlace("Badlands", "")
  T.ok(not ns.Location().monsterSet.DEMON, "le Doomguard du rituel des joueurs ne compte pas")
  for zone, shares in pairs(ns.MONSTERS) do
    for key, share in pairs(shares) do
      T.ok(share > 0, zone .. " " .. key .. " : pas de type tenu par un seul rare")
    end
  end
end

tests["monstres: les instances du Mont Rochenoire"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Blackrock Mountain", "")
  T.eq(Types(ns), "", "le hall lui-même : pas de données")
  env.WoW.SetPlace("Blackrock Depths", nil, "Blackrock Depths", 230)
  T.eq(Types(ns), "HUMANOID,ELEMENTAL,BEAST,UNDEAD,DEMON,MECHANICAL")
  env.WoW.SetPlace("Blackrock Spire", nil, "Blackrock Spire", 229)
  T.eq(Types(ns), "HUMANOID,DRAGONKIN,BEAST,DEMON,UNDEAD")
  env.WoW.SetPlace("Molten Core", nil, "Molten Core", 409)
  T.eq(Types(ns), "ELEMENTAL,HUMANOID,BEAST,GIANT")
  env.WoW.SetPlace("Blackwing Lair", nil, "Blackwing Lair", 469)
  T.eq(Types(ns), "HUMANOID,DRAGONKIN,DEMON,UNDEAD")
end

tests["monstres: niveaux de présence"] = function()
  local _, ns = T.load()
  T.eq(ns.PresenceLevel(100), 3)
  T.eq(ns.PresenceLevel(25), 3)
  T.eq(ns.PresenceLevel(24), 2)
  T.eq(ns.PresenceLevel(10), 2)
  T.eq(ns.PresenceLevel(9), 1)
  T.eq(ns.PresenceLevel(0), 1)
end

tests["monstres: objets forts ici"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(table.concat(ns.StrongHere(MARK), ","), "DEMON,UNDEAD")
  T.eq(ns.MonsterShare(MARK), 28, "le type le plus présent compte")
  T.eq(ns.MonsterShare(MARK, nil, "DEMON"), 5)
  T.eq(ns.MonsterShare(SEAL, nil, "DEMON"), nil)
  env.WoW.SetPlace("Mulgore", "")
  T.eq(#ns.StrongHere(MARK), 0)
  T.eq(ns.MonsterShare(MARK), nil)
  T.eq(#ns.StrongHere(19120), 0, "objet hors table")
end

tests["fenêtre: rangée des types de monstres"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local h = ns.GetBanner()
  T.eq(Icons(ns), "Beast,Undead,Humanoid,Demon,Dragonkin,Elemental")
  local icons = h.monsterIcons
  local undead = icons[2]
  T.eq(undead.tex:GetTexture(), ns.CREATURES.UNDEAD.icon)
  T.ok(undead._points.TOPLEFT[3] < h.icons[1]._points.TOPLEFT[3], "sous les icônes des biomes")
  T.eq(undead._points.TOPLEFT[2], icons[1]._points.TOPLEFT[2] + ns.db.iconSize + 4, "en ligne")
  T.ok(not undead.text:IsShown())
  env.WoW.SetPlace("Ashenvale", "")
  T.eq(Icons(ns), "Beast,Humanoid,Demon,Elemental,Dragonkin,Undead,Mechanical")
  T.eq(icons[7]._points.TOPLEFT[2], icons[1]._points.TOPLEFT[2], "six par ligne, le septième passe à la ligne")
  T.eq(icons[7]._points.TOPLEFT[3], icons[1]._points.TOPLEFT[3] - (ns.db.iconSize + 4 + 5 + 2), "place pour les points")
  env.WoW.SetPlace("Duskwood", "Darkshire")

  local demon = icons[4]
  T.eq(demon.dots[1]:GetTexture(), ns.DOT_ICON)
  T.eq(demon.dots[2]._points.TOP[3], "BOTTOM", "les points sous l'icône")
  T.eq(select(1, demon.dots[1]:GetVertexColor()), 1, "peu présent : un point doré")
  T.eq(select(1, demon.dots[2]:GetVertexColor()), 0.35, "les autres éteints")
  T.eq(select(1, icons[1].dots[3]:GetVertexColor()), 1, "très présent : trois points")
  T.ok(not icons[1].tex._desaturated, "en couleur")

  undead._scripts.OnEnter(undead)
  T.eq(env.WoW.TooltipText(), "Undead\nVery common (28%)\nClick: only items against this type")
  demon._scripts.OnEnter(demon)
  T.eq(env.WoW.TooltipText(), "Demon\nUncommon (5%)\nClick: only items against this type")
  env.WoW.SetPlace("Winterspring", "")
  T.eq(select(1, icons[3].dots[2]:GetVertexColor()), 1, "présent : deux points dorés")
  T.eq(select(1, icons[3].dots[3]:GetVertexColor()), 0.35, "le troisième éteint")
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local height = h:GetHeight()
  env.WoW.SetPlace("Mulgore", "")
  T.eq(Icons(ns), "Beast,Humanoid", "pas d'élémentaire : le seul venait d'une quête")
  ns.db.showMonsterTypes = false
  ns.RefreshUI()
  T.eq(Icons(ns), "", "masqués par l'option")
  T.ok(h:GetHeight() < height, "le bandeau rétrécit")
end

tests["fenêtre: infobulle d'un type présent seulement par des rares"] = function()
  local env, ns = T.load()
  ns.MONSTERS[12].DRAGONKIN = 0
  env.WoW.SetPlace("Duskwood", "Darkshire")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  local icons = ns.GetBanner().monsterIcons
  T.eq(icons[3].label, "Dragonkin")
  icons[3]._scripts.OnEnter(icons[3])
  T.eq(env.WoW.TooltipText(), "Dragonkin\nOnly rares and bosses\nClick: only items against this type")
  local frEnv, frNs = T.load("frFR")
  frEnv.WoW.SetPlace("Duskwood", "Darkshire")
  local undead = frNs.GetBanner().monsterIcons[2]
  undead._scripts.OnEnter(undead)
  T.contains(frEnv.WoW.TooltipText(), "Très présent (28 %)")
end

tests["fenêtre: rangée des types qui passe à la ligne"] = function()
  local env, ns = T.load("enUS", { frameWidth = 120 })
  env.WoW.SetPlace("Blackfathom Deeps", nil, "Blackfathom Deeps", 48)
  local icons = ns.GetBanner().monsterIcons
  local count = 0
  for _, icon in ipairs(icons) do
    if icon:IsShown() then count = count + 1 end
  end
  T.ok(count > 3, "assez de types pour passer à la ligne")
  T.ok(icons[4]._points.TOPLEFT[3] < icons[1]._points.TOPLEFT[3], "deuxième ligne")
  T.eq(icons[4]._points.TOPLEFT[2], icons[1]._points.TOPLEFT[2])
end

tests["fenêtre: types avec leur nom, une ligne chacun"] = function()
  local env, ns = T.load("enUS", { showNames = true })
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local h = ns.GetBanner()
  local first, second = h.monsterIcons[1], h.monsterIcons[2]
  T.ok(second.text:IsShown())
  T.eq(second.text:GetText(), "Undead")
  T.eq(second.dots[1]._points.LEFT[3], "RIGHT", "les points entre l'icône et le nom")
  T.ok(second.text._points.LEFT[4] > second.dots[3]._points.LEFT[4], "le nom après les points")
  T.ok(second._points.LEFT[5] < first._points.LEFT[5], "une ligne par type")
  T.ok(first._points.LEFT[5] < h.icons[#ns.Location().list]._points.LEFT[5], "sous les biomes")
  second._scripts.OnEnter(second)
  T.contains(env.WoW.TooltipText(), "Click: only items against this type", "l'aide du clic reste")
end

tests["fenêtre: section Monstres et filtre par type, avec les noms"] = function()
  local env, ns = T.load("enUS", { showNames = true })
  env.WoW.Give(SEAL)
  env.WoW.Give(MARK)
  env.WoW.Give(TIGERBANE)
  env.WoW.Give(BLISTERPAW)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local f, h = ns.GetItemsFrame(), ns.GetBanner()
  local section = f.sections.MONSTER
  T.ok(section.label:IsShown())
  T.eq(section.label:GetText(), "Monsters")
  T.eq(Shown(section.rows), BLISTERPAW .. " " .. TIGERBANE .. " " .. MARK .. " " .. SEAL,
    "triés par présence : bêtes 39 %, morts-vivants 28 %")
  T.ok(not f.defaultLabel:IsShown(), "pas de section Par défaut pour les seuls objets de monstres")

  env.WoW.Click(h.monsterIcons[2])
  T.eq(ns.MonsterFilter(), "UNDEAD")
  T.eq(Shown(section.rows), MARK .. " " .. SEAL)
  T.eq(section.label:GetText(), "Monsters - Undead")
  T.ok(h.monsterIcons[2].ring:IsShown(), "icône choisie dorée")
  T.eq(h.monsterIcons[1]:GetAlpha(), 0.4, "les autres atténuées")
  T.eq(h.monsterIcons[2]:GetAlpha(), 1)

  env.WoW.Click(h.monsterIcons[2])
  T.eq(ns.MonsterFilter(), nil, "second clic : plus de filtre")
  T.eq(Shown(section.rows), BLISTERPAW .. " " .. TIGERBANE .. " " .. MARK .. " " .. SEAL)
  T.ok(not h.monsterIcons[2].ring:IsShown())
  T.eq(h.monsterIcons[1]:GetAlpha(), 1)

  env.WoW.Click(h.monsterIcons[4])
  T.eq(ns.MonsterFilter(), "DEMON")
  T.eq(Shown(section.rows), tostring(MARK), "un type peu présent se filtre aussi")

  env.WoW.Click(h.monsterIcons[1])
  T.eq(ns.MonsterFilter(), "BEAST")
  T.eq(Shown(section.rows), BLISTERPAW .. " " .. TIGERBANE)
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(ns.MonsterFilter(), "BEAST", "le type est encore là : le filtre reste")
  env.WoW.SetPlace("The Stockade", nil, "The Stockade", 34)
  T.eq(ns.MonsterFilter(), nil, "le type a disparu : le filtre s'efface")
  T.eq(Shown(section.rows), tostring(BLISTERPAW), "seulement des humanoïdes")

  env.WoW.SetPlace("Duskwood", "Darkshire")
  ns.ToggleOptions()
  for _, b in ipairs(ns.GetLayoutTab().extra) do
    if b.key == "showMonsterItems" then env.WoW.Click(b) end
  end
  T.eq(ns.db.showMonsterItems, false)
  T.ok(not section.label:IsShown(), "section masquée par l'option")
  T.eq(Shown(section.rows), "")
end

tests["fenêtre: un clic sur un type affiche la liste"] = function()
  local env, ns = T.load("enUS", { showItems = false })
  env.WoW.Give(SEAL)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  env.WoW.Click(ns.GetBanner().monsterIcons[2])
  T.eq(ns.db.showItems, true)
  T.ok(ns.GetItemsFrame():IsShown())
end

tests["fenêtre: un objet déjà dans un terrain n'est pas répété"] = function()
  local env, ns = T.load()
  env.WoW.Give(287043)
  env.WoW.Fire("BAG_UPDATE_DELAYED")
  T.eq(ns.Location().name, "Elwynn Forest")
  local f = ns.GetItemsFrame()
  T.eq(Shown(f.sections.TERRAIN.rows), "287043")
  T.eq(Shown(f.sections.MONSTER.rows), "")
end

tests["dérogation: tient jusqu'à la sortie, puis l'objet d'avant revient"] = function()
  local env, ns = T.load("enUS", { clickMode = "BUTTONS", mountList = { 11122 } })
  env.WoW.Give(9999, 13)
  env.WoW.Give(SEAL)
  env.WoW.Give(11122)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  env.WoW.Click(ns.GetItemsFrame().sections.MONSTER.rows[1], "LeftButton")
  T.eq(env.WoW.equipped[13], SEAL)
  local char = ns.Character()
  T.eq(char.override[13].id, SEAL)
  T.eq(char.override[13].kind, "MONSTER")
  T.eq(char.before[13], 9999)

  env.WoW.Slash("/biome equip")
  T.eq(env.WoW.equipped[13], SEAL, "l'équipement manuel la respecte")
  env.WoW.SetPlace("Duskwood", "Raven Hill")
  T.eq(env.WoW.equipped[13], SEAL)
  Mount(env, true)
  T.eq(env.WoW.equipped[13], SEAL, "la monture ne la remplace pas")
  T.eq(env.WoW.equipped[14], 11122, "la carotte prend l'autre emplacement")
  Mount(env, false)
  T.eq(env.WoW.equipped[13], SEAL)

  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.equipped[13], 9999, "plus de morts-vivants : l'objet d'avant revient")
  T.eq(char.override[13], nil)
  T.eq(char.before[13], nil)
end

tests["dérogation: passe devant une liste de terrain"] = function()
  local env, ns = T.load("enUS", { clickMode = "BUTTONS", sets = { FOREST = { 19120, 270226 } } })
  env.WoW.Give(19120)
  env.WoW.Give(270226)
  env.WoW.Give(SEAL)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local worn = { env.WoW.equipped[13], env.WoW.equipped[14] }
  table.sort(worn)
  T.eq(table.concat(worn, " "), "19120 270226")
  local other = env.WoW.equipped[13]
  env.WoW.Click(ns.GetItemsFrame().sections.MONSTER.rows[1], "RightButton")
  T.eq(env.WoW.equipped[14], SEAL)
  env.WoW.Slash("/biome equip")
  T.eq(env.WoW.equipped[14], SEAL, "la liste Forêt ne la remplace pas")
  T.eq(env.WoW.equipped[13], other)
  env.WoW.SetPlace("Teldrassil", "")
  local back = { env.WoW.equipped[13], env.WoW.equipped[14] }
  table.sort(back)
  T.eq(table.concat(back, " "), "19120 270226", "en sortant, la liste reprend l'emplacement")
end

tests["dérogation: s'efface si on retire l'objet"] = function()
  local env, ns = T.load("enUS", { clickMode = "BUTTONS" })
  env.WoW.Give(9999, 13)
  env.WoW.Give(SEAL)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  env.WoW.Click(ns.GetItemsFrame().sections.MONSTER.rows[1], "LeftButton")
  T.eq(ns.Character().override[13].id, SEAL)
  env.WoW.Equip(9999, 13)
  env.WoW.Slash("/biome equip")
  T.eq(ns.Character().override[13], nil)
  T.eq(ns.Character().before[13], nil)
  T.eq(env.WoW.equipped[13], 9999)
end

tests["dérogation: menu des emplacements"] = function()
  local env, ns = T.load("enUS", { clickMode = "MENU" })
  env.WoW.Give(9999, 13)
  env.WoW.Give(SEAL)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  env.WoW.Click(ns.GetItemsFrame().sections.MONSTER.rows[1], "LeftButton")
  env.WoW.Click(ns.GetSlotMenu().buttons[2])
  T.eq(env.WoW.equipped[14], SEAL)
  T.eq(ns.Character().override[14].id, SEAL)
  T.eq(ns.Character().before[14], nil, "emplacement vide avant")
end

tests["infobulle: fort contre, en vert ici et en gris ailleurs"] = function()
  local env = T.load()
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(env.WoW.ItemTooltip(MARK), "Strong against: Demon, Undead")
  T.contains(env.GameTooltip._lines[2], "|cff40c040")
  env.WoW.SetPlace("Mulgore", "")
  env.WoW.ItemTooltip(MARK)
  T.contains(env.GameTooltip._lines[2], "|cff808080")
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.ItemTooltip(287043), "Inactive here\nStrong against: Beast", "terrain et monstres")
  local fr = T.load("frFR")
  T.eq(fr.WoW.ItemTooltip(SEAL), "Fort contre : Mort-vivant")
end

tests["commande: /biome where donne les types de monstres"] = function()
  local env = T.load()
  env.WoW.SetPlace("Duskwood", "Darkshire")
  env.WoW.ClearChat()
  env.WoW.Slash("/biome where")
  T.contains(env.WoW.Chat(), "Monster types: Beast, Undead, Humanoid, Demon, Dragonkin, Elemental")
  T.ok(not env.WoW.Chat():find("Around you", 1, true), "sans position : pas de ligne autour de vous")
end

local function OptionCheck(ns, key)
  for _, cb in ipairs(ns.GetOptionsFrame().checks) do
    if cb.key == key then return cb end
  end
  local tab = ns.GetLayoutTab()
  for _, row in ipairs({ tab.show, tab.extra }) do
    for _, b in ipairs(row) do
      if b.key == key then return b end
    end
  end
end

tests["options: indice de présence et 3 types, à côté des types de monstres"] = function()
  local env, ns = T.load()
  T.eq(ns.db.showPresence, true)
  T.eq(ns.db.topMonsterTypes, false)
  ns.ToggleOptions()
  local types = OptionCheck(ns, "showMonsterTypes")
  local presence, top = OptionCheck(ns, "showPresence"), OptionCheck(ns, "topMonsterTypes")
  T.eq(presence.label:GetText(), "Presence")
  T.eq(top.label:GetText(), "Top 3")
  top._scripts.OnEnter(top)
  T.contains(env.WoW.TooltipText(), "Only the 3 most common types")
  T.ok(presence._point[2] > types._point[2] and top._point[2] > presence._point[2], "juste après, sur la même rangée")
  T.eq(presence._point[3], types._point[3])
  T.ok(presence.selected and not top.selected)
  env.WoW.Click(top)
  T.eq(ns.db.topMonsterTypes, true)
  T.ok(top.selected and top.check:IsShown())
  env.WoW.Click(types)
  T.eq(ns.db.showMonsterTypes, false)
  T.ok(not presence:IsEnabled() and not top:IsEnabled(), "grisées quand les types sont masqués")
  T.ok(presence:GetAlpha() < 1)
  env.WoW.Click(top)
  T.eq(ns.db.topMonsterTypes, true, "une vignette grisée ne change pas")
  env.WoW.Click(types)
  T.ok(presence:IsEnabled() and top:IsEnabled())
  T.eq(presence:GetAlpha(), 1)
end

local function Titles(env, page, titles)
  local text, last = env.WoW.Texts(page), 0
  for _, title in ipairs(titles) do
    local at = text:find("\n" .. title .. "\n", 1, true) or (text:sub(1, #title + 1) == title .. "\n" and 1)
    T.ok(at and at > last, "titre « " .. title .. " » à sa place")
    last = at or last
  end
  return text
end

tests["options: onglets Général et Affichage rangés par thème"] = function()
  local env, ns = T.load("frFR")
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  T.eq(f.tabs[1].button.text:GetText(), "Général")
  T.eq(f.tabs[2].button.text:GetText(), "Affichage")
  local general = Titles(env, f.tabs[1].page, { "Signalements", "Clics et infobulles des objets" })
  T.ok(not general:find("\nContenu\n", 1, true) and not general:find("\nApparence\n", 1, true),
    "contenu et apparence ont quitté l'onglet Général")
  ns.SelectOptionsTab(2)
  local display = Titles(env, f.tabs[2].page, { "Forme", "Grandit vers", "Sens de lecture", "Apparence",
    "Aperçu de votre écran", "Contenu", "Objets", "Montrer aussi" })
  local _, contents = display:gsub("\nContenu\n", "")
  T.eq(contents, 1, "un seul titre Contenu, sur la rangée des vignettes")
  T.eq(ns.GetLayoutTab().show.label:GetText(), "Contenu")
  local function Y(key) return OptionCheck(ns, key)._point[3] end
  local function X(key) return OptionCheck(ns, key)._point[2] end
  local function Page(key) return OptionCheck(ns, key):GetParent() end
  for _, key in ipairs({ "showBiome", "locked", "minimapButton", "chatMessages", "noticePlacing", "reportUnknown",
    "itemTooltip" }) do
    T.ok(Page(key) == f.tabs[1].page, key .. " dans l'onglet Général")
  end
  T.ok(Y("reportUnknown") < Y("noticePlacing"))
  local rows = { { "showNames", "showPlace", "showMonsterTypes", "showPresence", "topMonsterTypes" },
    { "showMonsterItems", "showFamilyItems", "showDefaultItems" } }
  for _, row in ipairs(rows) do
    for i, key in ipairs(row) do
      T.ok(Page(key) == f.tabs[2].page, key .. " dans l'onglet Affichage")
      if i > 1 then
        T.eq(Y(key), Y(row[1]), key .. " sur la rangée de " .. row[1])
        T.ok(X(key) > X(row[i - 1]), key .. " après " .. row[i - 1])
      end
    end
  end
  local tab = ns.GetLayoutTab()
  local preview = tab.preview
  T.ok(Y("showNames") < preview._point[3] - preview:GetHeight(), "le contenu sous l'aperçu")
  T.ok(X("showNames") >= preview._point[2] - 1, "dans la colonne de l'aperçu")
  T.ok(f.sliders.scale._point[3] < tab.reading[1]._point[3], "l'apparence sous les vignettes de disposition")
  T.ok(f.sliders.scale._point[2] < preview._point[2], "dans la colonne de gauche")
  T.ok(tab.items[1]._point[3] < Y("topMonsterTypes") and tab.items[1]._point[3] > Y("showMonsterItems"),
    "les objets entre l'affichage et leurs filtres")
  for _, key in ipairs({ "shape", "grow", "reading" }) do
    for _, b in ipairs(tab[key]) do
      if b:IsShown() then
        T.ok(b._point[2] + b:GetWidth() <= preview._point[2] - 18, key .. " : rien ne déborde sur la colonne de l'aperçu")
      end
    end
  end
  for _, key in ipairs({ "show", "items", "extra" }) do
    for _, b in ipairs(tab[key]) do
      if b:IsShown() then
        T.ok(b._point[2] + b:GetWidth() <= f:GetWidth() - 18, key .. " : rien ne déborde à droite")
      end
    end
  end
  T.ok(f:GetHeight() <= 600, "l'onglet tient sur un petit écran : " .. f:GetHeight())
  T.ok(X("itemTooltip") > X("showBiome"), "les clics dans la colonne de droite")
end

tests["fenêtre: sans l'indice de présence"] = function()
  local env, ns = T.load("enUS", { showPresence = false })
  env.WoW.SetPlace("Ashenvale", "")
  local icons = ns.GetBanner().monsterIcons
  T.eq(#ns.Location().monsters, 7, "tous les types restent")
  T.ok(icons[1]:IsShown() and not icons[1].dots[1]:IsShown(), "pas de points")
  T.eq(icons[7]._points.TOPLEFT[3], icons[1]._points.TOPLEFT[3] - (ns.db.iconSize + 4), "pas de place pour les points")
  icons[1]._scripts.OnEnter(icons[1])
  T.contains(env.WoW.TooltipText(), "Very common", "le niveau reste dans l'infobulle")
  ns.db.showNames = true
  ns.RefreshUI()
  T.eq(icons[1].text._points.LEFT[4], 6, "le nom juste après l'icône")
end

tests["fenêtre: seulement les 3 types les plus présents"] = function()
  local env, ns = T.load()
  env.WoW.Give(SEAL)
  env.WoW.Give(TIGERBANE)
  env.WoW.Give(DEMONSLAYER)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local section = ns.GetItemsFrame().sections.MONSTER
  T.eq(Shown(section.rows), TIGERBANE .. " " .. SEAL .. " " .. DEMONSLAYER)
  env.WoW.Click(ns.GetBanner().monsterIcons[4])
  T.eq(ns.MonsterFilter(), "DEMON")

  ns.db.topMonsterTypes = true
  ns.RefreshUI()
  T.eq(Icons(ns), "Beast,Undead,Humanoid")
  T.eq(ns.MonsterFilter(), nil, "le type filtré n'est plus affiché : plus de filtre")
  T.eq(Shown(section.rows), TIGERBANE .. " " .. SEAL, "rien contre les types cachés")
  T.eq(#ns.Location().monsters, 6, "le lieu garde tous ses types")

  env.WoW.SetPlace("The Deadmines", nil, "The Deadmines", 36)
  T.eq(Icons(ns), "Humanoid,Mechanical,Beast", "moins de 4 types : tous")
end

tests["options: types et section Monstres cochés par défaut"] = function()
  local env, ns = T.load()
  T.eq(ns.db.showMonsterTypes, true)
  T.eq(ns.db.showMonsterItems, true)
  ns.ToggleOptions()
  local types, items = OptionCheck(ns, "showMonsterTypes"), OptionCheck(ns, "showMonsterItems")
  T.ok(types.selected and items.selected)
  T.eq(types.label:GetText(), "Types")
  types._scripts.OnEnter(types)
  T.contains(env.WoW.TooltipText(), "Show monster types")
  T.eq(items.label:GetText(), "Vs types")
  items._scripts.OnEnter(items)
  T.contains(env.WoW.TooltipText(), "Against monster types")
end

return tests
