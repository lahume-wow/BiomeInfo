local T = ...
local tests = {}

local EYEBALL, STONESLAYER, XCALIBOAR, TIGERBANE = 280032, 9418, 10758, 1465

local function Shown(pool)
  local ids = {}
  for _, row in ipairs(pool) do
    if row:IsShown() then ids[#ids + 1] = row.item.id end
  end
  return table.concat(ids, " ")
end

tests["familles: données"] = function()
  local _, ns = T.load()
  T.eq(#ns.FAMILY_ORDER, 22)
  for _, key in ipairs(ns.FAMILY_ORDER) do
    T.ok(ns.FAMILIES[key] and type(ns.FAMILIES[key].name) == "string", key .. " : nom manquant")
    local file = io.open("Media/Family_" .. key .. ".tga", "rb")
    T.ok(file, key .. " : panneau manquant")
    if file then file:close() end
    T.eq(ns.FAMILIES[key].icon, "Interface\\AddOns\\BiomeInfo\\Media\\Family_" .. key)
    T.ok(ns.FAMILY_ZONES[key] and #ns.FAMILY_ZONES[key] > 0, key .. " : aucune zone")
    for _, zone in ipairs(ns.FAMILY_ZONES[key] or {}) do
      T.ok(ns.ZONES[zone], key .. " : zone inconnue " .. tostring(zone))
    end
  end
  for key in pairs(ns.FAMILY_ZONES) do T.ok(ns.FAMILIES[key], "zones d'une famille inconnue : " .. key) end
  local count = 0
  for id, entry in pairs(ns.FAMILY_ITEMS) do
    count = count + 1
    T.ok(type(entry[1]) == "string" and entry[1] ~= "", tostring(id) .. " : nom manquant")
    T.ok(#entry >= 2, entry[1] .. " : aucune famille")
    for i = 2, #entry do
      T.ok(ns.FAMILIES[entry[i]], entry[1] .. " : famille inconnue " .. tostring(entry[i]))
    end
    T.ok(not ns.Item(id) and not ns.WATER_ITEMS[id] and not ns.MOUNT_ITEMS[id], entry[1] .. " : objet de biome")
    T.ok(ns.IsAddonItem(id), entry[1] .. " : connu de l'addon")
  end
  T.eq(count, 43)
  for _, id in ipairs({ 6953, 8708, 9418, 18388 }) do
    T.eq(ns.MONSTER_ITEMS[id], nil, tostring(id) .. " : plus contre tous les élémentaires")
  end
  T.eq(table.concat(ns.FamiliesOf(STONESLAYER), ","), "EARTH_ELEMENTAL,GOLEM,TITANFORGED")
  T.eq(table.concat(ns.MonsterTypesOf(XCALIBOAR), ","), "UNDEAD", "un type et une famille")
  T.eq(table.concat(ns.FamiliesOf(XCALIBOAR), ","), "SWINE")
  T.eq(ns.FamiliesOf(TIGERBANE), nil)
  local _, fr = T.load("frFR")
  T.eq(fr.FAMILIES.DINOSAUR.name, "Dinosaures")
end

tests["familles: présentes selon la zone"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Un'Goro Crater", "")
  T.ok(ns.FamilyHere("DINOSAUR"))
  T.eq(table.concat(ns.FamiliesHere(EYEBALL), ","), "DINOSAUR")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.ok(not ns.FamilyHere("DINOSAUR"))
  T.eq(#ns.FamiliesHere(EYEBALL), 0)
  env.WoW.SetPlace("Stranglethorn Vale", "Booty Bay")
  T.ok(ns.FamilyHere("DINOSAUR"), "une sous-zone prend les familles de sa zone")
  env.WoW.SetPlace("Uldaman", nil, "Uldaman", 70)
  T.eq(table.concat(ns.FamiliesHere(STONESLAYER), ","), "EARTH_ELEMENTAL,GOLEM,TITANFORGED", "en donjon")
  env.WoW.SetPlace("Nowhere", "")
  T.ok(not ns.FamilyHere("DINOSAUR"), "lieu inconnu")
end

tests["familles: infobulle"] = function()
  local env = T.load()
  env.WoW.SetPlace("Un'Goro Crater", "")
  T.eq(env.WoW.ItemTooltip(EYEBALL), "Strong against: Dinosaurs")
  T.contains(env.GameTooltip._lines[2], "|cff40c040", "en vert dans une zone de dinosaures")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  env.WoW.ItemTooltip(EYEBALL)
  T.contains(env.GameTooltip._lines[2], "|cff808080", "en gris ailleurs")
  T.eq(env.WoW.ItemTooltip(STONESLAYER), "Strong against: Earth elementals, Golems, Titan-forged")
  T.eq(env.WoW.ItemTooltip(XCALIBOAR), "Strong against: Undead, Swine")
  local fr = T.load("frFR")
  T.eq(fr.WoW.ItemTooltip(EYEBALL), "Fort contre : Dinosaures")
end

tests["familles: section Familles de la fenêtre"] = function()
  local env, ns = T.load("enUS", { showNames = true })
  env.WoW.Give(EYEBALL)
  env.WoW.Give(TIGERBANE)
  env.WoW.Give(XCALIBOAR)
  env.WoW.SetPlace("Un'Goro Crater", "")
  local f, h = ns.GetItemsFrame(), ns.GetBanner()
  local monsters, families = f.sections.MONSTER, f.sections.FAMILY
  T.eq(Shown(monsters.rows), tostring(TIGERBANE))
  T.eq(Shown(families.rows), tostring(EYEBALL), "une section à part")
  T.ok(families.label:IsShown())
  T.eq(families.label:GetText(), "Families")
  local function Top(w) return w._point[5] or w._point[3] end
  T.ok(Top(families.label) < Top(monsters.label), "sous la section Monstres")

  env.WoW.Click(h.monsterIcons[1])
  T.eq(ns.MonsterFilter(), "BEAST")
  T.eq(families.label:GetText(), "Families - Beast")
  T.eq(Shown(families.rows), tostring(EYEBALL), "les dinosaures sont des bêtes")
  env.WoW.Click(h.monsterIcons[2])
  T.eq(ns.MonsterFilter(), "ELEMENTAL")
  T.eq(Shown(families.rows), "", "pas de dinosaures parmi les élémentaires")
  T.ok(not families.label:IsShown())
  env.WoW.Click(h.monsterIcons[2])

  env.WoW.SetPlace("Westfall", "")
  T.eq(Shown(families.rows), "", "pas de dinosaures ici")
  T.eq(Shown(monsters.rows), TIGERBANE .. " " .. XCALIBOAR, "X'caliboar par son type, pas en double")

  env.WoW.SetPlace("Un'Goro Crater", "")
  T.eq(ns.db.showFamilyItems, true, "affichée par défaut")
  ns.ToggleOptions()
  for _, b in ipairs(ns.GetLayoutTab().extra) do
    if b.key == "showFamilyItems" then
      T.eq(b.label:GetText(), "Vs families")
      b._scripts.OnEnter(b)
      T.contains(env.WoW.TooltipText(), "Against families")
      env.WoW.Click(b)
    end
  end
  T.eq(ns.db.showFamilyItems, false)
  T.ok(not families.label:IsShown(), "section masquée par l'option")
  T.eq(Shown(families.rows), "")
  T.eq(Shown(monsters.rows), tostring(TIGERBANE), "la section Monstres reste")
end

tests["familles: dans l'infobulle des panneaux, avec leur panneau"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Un'Goro Crater", "")
  local function Line(key) return "|T" .. ns.FAMILIES[key].icon .. ":14:14|t " .. ns.FAMILIES[key].name end
  local icons = ns.GetBanner().monsterIcons
  icons[1]._scripts.OnEnter(icons[1])
  T.eq(env.WoW.TooltipText(), "Beast\nVery common (76%)\n" .. Line("DINOSAUR") .. "\n" .. Line("SILITHID")
    .. "\nClick: only items against this type")
  icons[2]._scripts.OnEnter(icons[2])
  T.contains(env.WoW.TooltipText(), Line("PLANT") .. "\n" .. Line("EARTH_ELEMENTAL") .. "\n" .. Line("FIRE_ELEMENTAL"))
  env.WoW.SetPlace("Mulgore", "")
  icons[2]._scripts.OnEnter(icons[2])
  T.eq(env.WoW.TooltipText(), "Humanoid\nVery common (49%)\n" .. Line("SWINE") .. "\nClick: only items against this type")
  local fr, frNs = T.load("frFR")
  fr.WoW.SetPlace("Un'Goro Crater", "")
  local beast = frNs.GetBanner().monsterIcons[1]
  beast._scripts.OnEnter(beast)
  T.contains(fr.WoW.TooltipText(), "|t Dinosaures\n")
end

tests["familles: l'invasion qiraji écartée, les silithides permanents gardés"] = function()
  local env, ns = T.load()
  local function Families(zone)
    env.WoW.SetPlace(zone, "")
    return "," .. table.concat(ns.FamiliesAt(ns.Location()), ",") .. ","
  end
  local barrens = Families("The Barrens")
  T.ok(barrens:find(",SILITHID,", 1, true), "les silithides du Champ des Géants")
  T.ok(not barrens:find(",QIRAJI,", 1, true), "les Qiraji ne viennent que de l'invasion")
  local darkshore = Families("Darkshore")
  T.ok(not darkshore:find(",QIRAJI,", 1, true) and not darkshore:find(",SILITHID,", 1, true))
  local feralas = Families("Feralas")
  T.ok(feralas:find(",SILITHID,", 1, true), "la ruche Zukk'ash")
  T.ok(not feralas:find(",QIRAJI,", 1, true))
end

tests["familles: un clic sur un type montre ses familles sur la ligne du dessous"] = function()
  local env, ns = T.load()
  env.WoW.SetPlace("Un'Goro Crater", "")
  local h = ns.GetBanner()
  local function Shown()
    local keys = {}
    for _, icon in ipairs(h.familyIcons) do
      if icon:IsShown() then keys[#keys + 1] = icon.key end
    end
    return table.concat(keys, ",")
  end
  T.eq(Shown(), "", "sans filtre : pas de familles")
  local height = h:GetHeight()
  env.WoW.Click(h.monsterIcons[1])
  T.eq(ns.MonsterFilter(), "BEAST")
  T.eq(Shown(), "DINOSAUR,SILITHID", "les familles des bêtes ici")
  local first, beast = h.familyIcons[1], h.monsterIcons[1]
  T.eq(first:GetWidth(), beast:GetWidth(), "même taille que les types")
  T.eq(first.tex:GetTexture(), ns.FAMILIES.DINOSAUR.icon)
  T.ok(first._points.TOPLEFT[3] < beast._points.TOPLEFT[3], "sur la ligne du dessous")
  T.eq(first._points.TOPLEFT[2], 8)
  T.eq(h.familyIcons[2]._points.TOPLEFT[3], first._points.TOPLEFT[3], "côte à côte")
  T.ok(h:GetHeight() > height, "le bandeau grandit")
  first._scripts.OnEnter(first)
  T.eq(env.WoW.TooltipText(), "Dinosaurs")
  env.WoW.Click(h.monsterIcons[2])
  T.eq(Shown(), "PLANT,EARTH_ELEMENTAL,FIRE_ELEMENTAL", "un autre type : ses familles")
  env.WoW.Click(h.monsterIcons[2])
  T.eq(Shown(), "", "second clic : plus de filtre, plus de familles")
  T.eq(h:GetHeight(), height)
  ns.db.showNames = true
  env.WoW.Click(h.monsterIcons[1])
  T.ok(first.text:IsShown(), "avec les noms : avec leur nom")
  T.eq(first.text:GetText(), "Dinosaurs")
  T.ok(h.familyIcons[2]._points.LEFT[5] < first._points.LEFT[5], "une par ligne")
end

tests["familles: un panneau par famille sous chaque type dans Ennemis"] = function()
  local env, ns = T.load("enUS", { autoEquip = false, gridShowMissing = false })
  env.WoW.Give(EYEBALL)
  env.WoW.Give(TIGERBANE)
  env.WoW.Give(XCALIBOAR)
  ns.ToggleOptions()
  ns.SelectOptionsTab(3)
  local f = ns.GetOptionsFrame()
  T.ok(not f.familyTitle:IsShown(), "seulement dans l'onglet Ennemis")
  env.WoW.Click(f.categories[2])
  T.ok(f.familyTitle:IsShown())
  T.eq(f.familyTitle:GetText(), "Families")
  local function Tabs()
    local names = {}
    for _, b in ipairs(f.familyButtons) do
      if b:IsShown() then names[#names + 1] = ns.FAMILIES[b.key].name .. (b.border:IsShown() and "*" or "") end
    end
    return table.concat(names, ",")
  end
  local function Button(key)
    for _, b in ipairs(f.familyButtons) do
      if b.key == key then return b end
    end
  end
  local function Has(g, id)
    for _, cell in ipairs(g.cells) do
      if cell:IsShown() and cell.id == id then return cell end
    end
  end
  T.eq(Tabs(), "Dinosaurs*,Aquatic creatures,Wolves,Swine,Silithids", "les familles des bêtes")
  T.ok(Has(f.grid, TIGERBANE) and Has(f.grid, EYEBALL), "la liste du type a aussi les objets de ses familles")
  T.ok(Has(f.familyGrid, EYEBALL) and not Has(f.familyGrid, TIGERBANE), "pas les objets contre toutes les bêtes")
  T.eq(Button("DINOSAUR").icon:GetTexture(), "Interface\\AddOns\\BiomeInfo\\Media\\Family_DINOSAUR")
  T.eq(f.familyLabel:GetText(), "List: Dinosaurs")
  Button("WOLF")._scripts.OnEnter(Button("WOLF"))
  T.eq(env.GameTooltip._lines[1], "Wolves", "le nom de la famille au survol")
  for _, b in ipairs(f.familyButtons) do
    if b:IsShown() then T.eq(b._point[2], f.familyTitle, "panneaux accrochés au titre") end
  end
  T.eq(f.familyLabel._point[2], f.familyTitle)
  T.eq(f.familyGrid.box._point[2], f.familyTitle, "liste accrochée au titre")
  local giant = {}
  for _, c in ipairs(ns.SetCandidates("GIANT", true)) do giant[c.id] = true end
  T.ok(giant[8708], "Hammer of Expertise dans la liste Géant, par les géants des montagnes")
  env.WoW.Click(Has(f.familyGrid, EYEBALL))
  T.eq(ns.db.sets.DINOSAUR[1], EYEBALL)
  T.eq(Has(f.familyGrid, EYEBALL).rank:GetText(), "1")

  env.WoW.Click(Button("SWINE"))
  T.eq(Tabs(), "Dinosaurs,Aquatic creatures,Wolves,Swine*,Silithids")
  T.eq(f.familyLabel:GetText(), "List: Swine")
  T.ok(Has(f.familyGrid, XCALIBOAR), "un objet contre un type et une famille, dans les deux")
  env.WoW.Click(f.enemyButtons[6])
  T.ok(Has(f.grid, XCALIBOAR))
  T.ok(not f.familyTitle:IsShown(), "pas de famille chez les morts-vivants")
  T.ok(not f.familyGrid.box:IsShown())
  env.WoW.Click(f.enemyButtons[7])
  T.eq(Tabs(), "Aquatic creatures,Murlocs,Naga,Trolls,Orcs,Ogres,Gnomes,Dwarves,Furbolgs,Worgen,Swine*,Qiraji",
    "les sangliers sont aussi des humanoïdes : le panneau reste")
  local function Top(w) return w._point[5] or w._point[3] end
  T.ok(Top(Button("QIRAJI")) < Top(Button("AQUATIC")), "au-delà de dix, les panneaux passent à la ligne")
  T.ok(Top(f.familyLabel) < Top(Button("QIRAJI")), "le nom de la famille sous les panneaux")
  T.ok(Top(f.familyGrid.box) < Top(f.familyLabel), "la liste sous le nom")
  env.WoW.Click(f.enemyButtons[3])
  T.eq(Tabs(), "Satyrs*", "sinon la première famille du type")
  env.WoW.Click(f.enemyButtons[7])
  env.WoW.Click(Button("DWARF"))
  T.contains(f.familyGrid.counter:GetText(), "You have none of the items against this family.")
end

tests["familles: panneaux et titre de liste restent en place quand la hauteur change"] = function()
  local env, ns = T.load("enUS", { autoEquip = false })
  env.WoW.Give(EYEBALL)
  ns.ToggleOptions()
  ns.SelectOptionsTab(3)
  local f = ns.GetOptionsFrame()
  env.WoW.Click(f.categories[2])
  T.ok(f.paused:IsShown(), "ligne « en pause » : le bloc du dessus grandit")
  for _ = 1, 3 do
    ns.RefreshOptions()
    T.eq(f.setLabel._point[2], f.enemyButtons[1], "le titre de liste suit les icônes")
    for _, b in ipairs(f.familyButtons) do
      if b:IsShown() then T.eq(b._point[2], f.familyTitle, "les panneaux suivent le titre Familles") end
    end
    T.eq(f.familyGrid.box._point[2], f.familyTitle)
  end
  env.WoW.Click(f.enemyButtons[6])
  env.WoW.Click(f.categories[1])
  T.eq(f.setLabel._point[2], f.setButtons[1], "terrains : sous les icônes de biome")
end

tests["familles: listes mises automatiquement dans leurs zones"] = function()
  local env, ns = T.load("enUS", { autoEnemy = true, sets = { DINOSAUR = { EYEBALL } } })
  env.WoW.Give(EYEBALL)
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[13], nil, "pas de dinosaures ici")
  env.WoW.SetPlace("Un'Goro Crater", "")
  T.eq(env.WoW.equipped[13], EYEBALL)
  T.eq(ns.Character().override[13], nil, "pas une dérogation")
  T.eq(ns.SectionItems().FAMILY[1].auto, true, "badge auto dans la fenêtre")
  env.WoW.SetPlace("Stranglethorn Vale", "")
  T.eq(env.WoW.equipped[13], EYEBALL, "des raptors ici aussi")

  local env3, ns3 = T.load("enUS", { autoEnemy = true, sets = { BEAST = { EYEBALL } } })
  env3.WoW.Give(EYEBALL)
  env3.WoW.SetPlace("Mulgore", "")
  T.ok(not ns3.FamilyHere("DINOSAUR"))
  T.eq(env3.WoW.equipped[13], EYEBALL, "dans la liste Bête : mis là où il y a des bêtes")
  local families = ns3.GetItemsFrame().sections.FAMILY
  T.eq(Shown(families.rows), tostring(EYEBALL), "affiché dans la section Familles, pas dans Monstres")
  T.eq(Shown(ns3.GetItemsFrame().sections.MONSTER.rows), "")
  T.eq(ns3.SectionItems().FAMILY[1].auto, true)

  local env2 = T.load("enUS", { sets = { DINOSAUR = { EYEBALL } } })
  env2.WoW.Give(EYEBALL)
  env2.WoW.SetPlace("Un'Goro Crater", "")
  T.eq(env2.WoW.equipped[13], nil, "case Ennemis décochée : rien")
  env2.WoW.Slash("/biome equip")
  T.eq(env2.WoW.equipped[13], EYEBALL, "/biome equip met la liste")
end

tests["familles: mis à la main, tient tant que la famille est là"] = function()
  local env, ns = T.load("enUS", { clickMode = "BUTTONS" })
  env.WoW.Give(9999, 13)
  env.WoW.Give(EYEBALL)
  env.WoW.SetPlace("Un'Goro Crater", "")
  env.WoW.Click(ns.GetItemsFrame().sections.FAMILY.rows[1], "LeftButton")
  T.eq(env.WoW.equipped[13], EYEBALL)
  T.eq(ns.Character().override[13].kind, "MONSTER")
  env.WoW.Slash("/biome equip")
  T.eq(env.WoW.equipped[13], EYEBALL, "l'équipement manuel la respecte")
  env.WoW.SetPlace("Stranglethorn Vale", "")
  T.eq(env.WoW.equipped[13], EYEBALL, "encore des dinosaures")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[13], 9999, "plus de dinosaures : l'objet d'avant revient")
  T.eq(ns.Character().override[13], nil)
end

tests["familles: mis à la main depuis une liste de type, tient tant que le type est là"] = function()
  local env, ns = T.load("enUS", { clickMode = "BUTTONS", sets = { BEAST = { EYEBALL } } })
  env.WoW.Give(9999, 13)
  env.WoW.Give(EYEBALL)
  env.WoW.SetPlace("Mulgore", "")
  T.ok(not ns.FamilyHere("DINOSAUR"), "pas de dinosaures ici")
  local families = ns.GetItemsFrame().sections.FAMILY
  T.eq(Shown(families.rows), tostring(EYEBALL), "dans la liste Bête : proposé")
  env.WoW.Click(families.rows[1], "LeftButton")
  T.eq(env.WoW.equipped[13], EYEBALL)
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.ok(not ns.FamilyHere("DINOSAUR"))
  T.eq(env.WoW.equipped[13], EYEBALL, "encore des bêtes : il reste")
  env.WoW.SetPlace("The Stockade", nil, "The Stockade", 34)
  T.eq(env.WoW.equipped[13], 9999, "plus de bêtes : l'objet d'avant revient")
end

tests["familles: gardées dans les listes de type au rechargement"] = function()
  local _, ns = T.load("enUS", { sets = { ELEMENTAL = { STONESLAYER, 9391 }, GIANT = { 8708 } } })
  T.eq(table.concat(ns.db.sets.ELEMENTAL, ","), STONESLAYER .. ",9391", "la liste Élémentaire les propose")
  T.eq(table.concat(ns.db.sets.GIANT, ","), "8708")
end

return tests
