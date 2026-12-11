local T = ...
local tests = {}

local function Load(saved)
  return T.load("enUS", saved)
end

tests["équipement: liste du biome, sans ensemble la pièce d'avant revient en quittant le biome"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120 } } })
  env.WoW.Give(19120)
  env.WoW.Give(9999, 13)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(#env.WoW.equipCalls, 0)
  env.WoW.ClearChat()
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[13], 19120)
  T.contains(env.WoW.Chat(), "Equipped: ")
  T.contains(env.WoW.Chat(), "Rune of the Guard Captain")
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.equipped[13], 9999, "le bijou d'avant revient")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[13], 19120, "et ainsi de suite")
end

tests["équipement: sans ensemble, rien ne change si la pièce d'avant n'est plus là"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120 } } })
  env.WoW.Give(19120)
  env.WoW.Give(9999, 13)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[13], 19120)
  for bag = 0, 4 do
    for slot, id in pairs(env.WoW.bags[bag]) do
      if id == 9999 then env.WoW.bags[bag][slot] = nil end
    end
  end
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.equipped[13], 19120, "vendu ou détruit : le bijou de biome reste")
end

tests["équipement: ancienne liste par défaut retirée"] = function()
  local _, ns = Load({ sets = { DEFAULT = { 9999 }, FOREST = { 19120 } } })
  T.eq(ns.db.sets.DEFAULT, nil)
  T.eq(ns.db.sets.FOREST[1], 19120)
  T.ok(ns.db.sets.MARSH, "les listes manquantes sont créées")
end

tests["équipement: rien si le biome ne change pas"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120 } } })
  env.WoW.Give(19120)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local calls = #env.WoW.equipCalls
  env.WoW.SetPlace("Duskwood", "Raven Hill")
  T.eq(#env.WoW.equipCalls, calls)
end

tests["équipement: activé par défaut ; désactivé, commande /biome equip"] = function()
  local _, defaults = Load()
  T.eq(defaults.db.autoEquip, true)
  local env, ns = Load({ autoEquip = false, sets = { FOREST = { 19120 } } })
  env.WoW.Give(19120)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(#env.WoW.equipCalls, 0)
  T.ok(ns.db.autoEquip == false)
  env.WoW.Slash("/biome equip")
  T.eq(env.WoW.equipped[13], 19120)
end

tests["équipement: attend la fin du combat"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120 } } })
  env.WoW.Give(19120)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.inCombat = true
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(#env.WoW.equipCalls, 0)
  env.WoW.ClearChat()
  env.WoW.Slash("/biome equip")
  T.contains(env.WoW.Chat(), "Gear will be swapped after combat.")
  env.WoW.inCombat = false
  env.WoW.Fire("PLAYER_REGEN_ENABLED")
  T.eq(env.WoW.equipped[13], 19120)
end

tests["équipement: en combat, les armes attendent aussi, tout change à la fin"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120, 2042 } } })
  env.WoW.Give(19120)
  env.WoW.Give(2042)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.inCombat = true
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(#env.WoW.equipCalls, 0, "aucun appel au jeu en combat, même pour une arme")
  T.eq(env.WoW.equipped[16], nil, "l'arme attend")
  T.eq(env.WoW.equipped[13], nil, "le bijou attend")
  env.WoW.inCombat = false
  env.WoW.Fire("PLAYER_REGEN_ENABLED")
  T.eq(env.WoW.equipped[13], 19120, "le bijou à la fin du combat")
  T.eq(env.WoW.equipped[16], 2042, "l'arme aussi")
end

tests["équipement: rien en étant mort ou fantôme, tout au retour à la vie"] = function()
  local env, ns = Load({ autoEquip = true, sets = { FOREST = { 19120 } } })
  env.WoW.Give(19120)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.dead = true
  env.WoW.Fire("PLAYER_DEAD")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(#env.WoW.equipCalls, 0, "mort : pas de changement en arrivant dans un autre biome")
  env.WoW.ClearChat()
  env.WoW.Slash("/biome equip")
  T.contains(env.WoW.Chat(), "Gear will be swapped once you are alive again.")
  T.eq(#env.WoW.equipCalls, 0)
  env.WoW.ClearChat()
  T.eq(ns.EquipItem(19120, 13), false, "un clic sur un objet est refusé")
  T.contains(env.WoW.Chat(), "Not possible while dead.")
  env.WoW.Fire("PLAYER_ALIVE")
  T.eq(#env.WoW.equipCalls, 0, "esprit libéré : toujours fantôme")
  env.WoW.dead = false
  env.WoW.Fire("PLAYER_UNGHOST")
  T.eq(env.WoW.equipped[13], 19120, "de nouveau en vie : l'équipement du lieu")
end

tests["équipement: ressuscité sur place, l'équipement suit"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120 } } })
  env.WoW.Give(19120)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.dead = true
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(#env.WoW.equipCalls, 0)
  env.WoW.dead = false
  env.WoW.Fire("PLAYER_ALIVE")
  T.eq(env.WoW.equipped[13], 19120)
end

tests["équipement: par nom, arme à deux mains"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { "staff of westfall" } } })
  env.WoW.Give(2042)
  env.WoW.Give(9997, 17)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[16], 2042)
  T.eq(env.WoW.equipped[17], nil)
end

local function Calls(env)
  local out = {}
  for _, call in ipairs(env.WoW.equipCalls) do out[#out + 1] = call.item .. ">" .. tostring(call.slot) end
  return table.concat(out, " ")
end

tests["deux emplacements: bijoux dans les sacs, emplacements occupés"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120, 270226 } } })
  env.WoW.Give(9999, 13)
  env.WoW.Give(12930, 14)
  env.WoW.Give(19120)
  env.WoW.Give(270226)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(env.WoW.equipped[14], 19120, "remplace d'abord le bijou de biome qui ne sert plus ici")
  T.eq(env.WoW.equipped[13], 270226)
end

tests["deux emplacements: un bijou déjà porté reste à sa place"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120, 270226 } } })
  env.WoW.Give(270226, 13)
  env.WoW.Give(9999, 14)
  env.WoW.Give(19120)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(env.WoW.equipped[13], 270226, "le bijou porté ne bouge pas")
  T.eq(env.WoW.equipped[14], 19120, "l'autre prend l'emplacement restant")
  T.eq(Calls(env), "19120>14", "un seul changement")
end

tests["deux emplacements: les deux déjà portés, à l'envers de la liste"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120, 270226 } } })
  env.WoW.Give(270226, 13)
  env.WoW.Give(19120, 14)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(#env.WoW.equipCalls, 0, "rien à faire")
end

tests["deux emplacements: deux bagues"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 287043, 9998 } } })
  env.WoW.Give(9998, 11)
  env.WoW.Give(287043)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(env.WoW.equipped[11], 9998, "la bague portée reste")
  T.eq(env.WoW.equipped[12], 287043)
end

tests["deux emplacements: la priorité choisit les deux premiers"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120, 270226, 9999 } } })
  env.WoW.Give(9999, 13)
  env.WoW.Give(19120)
  env.WoW.Give(270226)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  local worn = { [env.WoW.equipped[13]] = true, [env.WoW.equipped[14]] = true }
  T.ok(worn[19120] and worn[270226], "les deux premiers de la liste")
end

tests["deux emplacements: listes de deux biomes du même lieu"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120 }, HAUNTED = { 11302 } } })
  env.WoW.Give(19120)
  env.WoW.Give(11302)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(env.WoW.equipped[13], 19120)
  T.eq(env.WoW.equipped[14], 11302)
end

tests["équipement: deux bijoux de la même liste"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120, 270226 } } })
  env.WoW.Give(19120)
  env.WoW.Give(270226)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(env.WoW.equipped[13], 19120)
  T.eq(env.WoW.equipped[14], 270226)
end

local CHAR = "Testchar-Testrealm"

local function WithSets(saved, spec1, spec2)
  saved.characters = { [CHAR] = { specs = { spec1 or {}, spec2 or {} } } }
  return saved
end

local function AddSets(env)
  env.WoW.equipmentSets = {
    { id = 4, name = "Daily", items = { [13] = 9999, [14] = 9996, [11] = 9998, [12] = 9995, [16] = 9994, [17] = 9997 } },
    { id = 7, name = "Tank", items = { [13] = 9996, [14] = 9999 } },
  }
end

tests["par défaut: l'ancien équipement mémorisé est oublié, les ensembles restent"] = function()
  local env, ns = Load(WithSets({}, { set = ":saved:", saved = { [13] = 9999 } }, { set = "Tank" }))
  local specs = ns.db.characters[CHAR].specs
  T.eq(specs[1].set, nil)
  T.eq(specs[1].saved, nil)
  T.eq(specs[2].set, "Tank")
end

tests["par défaut: on sort d'un des deux biomes, l'autre bijou devient celui de l'ensemble"] = function()
  local env = Load(WithSets({ autoEquip = true, sets = { FOREST = { 19120 }, HAUNTED = { 11302 } } }, { set = "Daily" }))
  AddSets(env)
  env.WoW.Give(9999, 13)
  env.WoW.Give(9996, 14)
  env.WoW.Give(19120)
  env.WoW.Give(11302)
  env.WoW.SetPlace("Duskwood", "Darkshire")
  T.eq(env.WoW.equipped[14], 19120, "le bijou forêt ne prend pas la place du bijou à garder")
  T.eq(env.WoW.equipped[13], 11302)
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[14], 19120, "le bijou du biome encore actif reste")
  T.eq(env.WoW.equipped[13], 9999, "l'autre devient le bijou de l'ensemble à garder")
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.equipped[13], 9999, "le bijou de l'ensemble déjà porté ne bouge pas")
  T.eq(env.WoW.equipped[14], 9996, "hors biome : l'ensemble complet")
end

tests["par défaut: le bijou à garder décide de l'emplacement du bijou de biome"] = function()
  local env = Load(WithSets({ autoEquip = true, sets = { FOREST = { 19120 } } }, { set = "Daily", keep = { TRINKET = 9996 } }))
  AddSets(env)
  env.WoW.Give(9999, 13)
  env.WoW.Give(9996, 14)
  env.WoW.Give(19120)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[13], 19120)
  T.eq(env.WoW.equipped[14], 9996, "le bijou choisi reste")
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.equipped[13], 9999)
  T.eq(env.WoW.equipped[14], 9996)
end

tests["par défaut: un objet mis à la main hors biome n'est pas touché"] = function()
  local env = Load(WithSets({ autoEquip = true, sets = { FOREST = { 19120 } } }, { set = "Daily" }))
  AddSets(env)
  env.WoW.Give(9996, 13)
  env.WoW.Give(19120)
  env.WoW.Give(9999)
  env.WoW.Give(9998)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(#env.WoW.equipCalls, 0)
  T.eq(env.WoW.equipped[13], 9996)
  T.eq(env.WoW.equipped[14], nil, "un emplacement vide sans objet de biome reste vide")
  T.eq(env.WoW.equipped[11], nil)
end

tests["par défaut: arme à deux mains, l'arme et la main gauche de l'ensemble reviennent"] = function()
  local env = Load(WithSets({ autoEquip = true, sets = { FOREST = { 2042 } } }, { set = "Daily" }))
  AddSets(env)
  env.WoW.Give(9994, 16)
  env.WoW.Give(9997, 17)
  env.WoW.Give(2042)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  T.eq(env.WoW.equipped[16], 2042)
  T.eq(env.WoW.equipped[17], nil)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.equipped[16], 9994)
  T.eq(env.WoW.equipped[17], 9997)
end

tests["par défaut: sans ensemble choisi, la pièce d'avant revient"] = function()
  local env = Load({ autoEquip = true, sets = { FOREST = { 19120 } } })
  AddSets(env)
  env.WoW.Give(9999, 13)
  env.WoW.Give(19120)
  env.WoW.SetPlace("Durotar", "Razor Hill")
  env.WoW.SetPlace("Elwynn Forest", "Goldshire")
  env.WoW.SetPlace("Durotar", "Razor Hill")
  T.eq(env.WoW.equipped[13], 9999)
end

tests["par défaut: ensemble de la spécialisation active, changement de spécialisation"] = function()
  local env, ns = Load(WithSets({ autoEquip = true }, { set = "Daily" }, { set = "Tank" }))
  AddSets(env)
  T.eq(ns.DefaultGear()[14], 9996)
  env.WoW.spec = 2
  T.eq(ns.ActiveSpec(), 2)
  T.eq(ns.DefaultGear()[14], 9999)
  env.WoW.Give(9996, 13)
  env.WoW.Give(11302, 14)
  env.WoW.Give(9999)
  env.WoW.Fire("ACTIVE_TALENT_GROUP_CHANGED")
  T.eq(env.WoW.equipped[14], 11302, "après un court délai")
  env.WoW.RunTimers()
  T.eq(env.WoW.equipped[14], 9999, "le bijou hanté inactif laisse la place à l'ensemble Tank")
end

tests["par défaut: emplacements ignorés et réglages propres au personnage"] = function()
  local env, ns = Load({ characters = { ["Other-Testrealm"] = { specs = { { set = "Daily" } } } } })
  AddSets(env)
  T.eq(ns.DefaultGear(), nil, "l'ensemble d'un autre personnage")
  ns.Character().specs[1].set = "Odd"
  env.WoW.equipmentSets[3] = { id = 9, name = "Odd", items = { [13] = 9999, [14] = 1, [11] = 0, [12] = 9995 },
                               ignored = { [12] = true } }
  local gear = ns.DefaultGear()
  T.eq(gear[13], 9999)
  T.eq(gear[14], nil)
  T.eq(gear[11], nil)
  T.eq(gear[12], nil, "emplacement ignoré")
  T.ok(ns.db.characters[CHAR], "réglages rangés sous le personnage")
end

local function Cell(grid, id)
  for _, cell in ipairs(grid.cells) do
    if cell:IsShown() and cell.id == id then return cell end
  end
end

tests["options: grille, objets non possédés affichés par défaut"] = function()
  local env, ns = Load({ sets = { FOREST = { 270226 } } })
  env.WoW.Give(19120)
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  local grid = f.grid
  T.eq(ns.db.gridShowMissing, true)
  T.ok(Cell(grid, 19120), "objet possédé affiché")
  T.ok(Cell(grid, 287043), "objet non possédé affiché")
  local check
  for _, cb in ipairs(f.checks) do
    if cb.key == "gridShowMissing" then check = cb end
  end
  env.WoW.Click(check)
  T.eq(ns.db.gridShowMissing, false)
  T.ok(not Cell(grid, 287043), "case décochée : objets non possédés masqués")
  T.ok(Cell(grid, 270226), "objet de la liste gardé même sans l'avoir")
  env.WoW.Click(f.setButtons[2])
  T.contains(grid.counter:GetText(), "You have none of this biome's items.")
  env.WoW.Click(check)
  T.ok(Cell(grid, 12930))
end

tests["options: la grille et les ensembles prennent la hauteur de leur contenu"] = function()
  local env, ns = Load({ gridShowMissing = false })
  env.WoW.Give(19120)
  ns.ToggleOptions()
  ns.SelectOptionsTab(3)
  local f = ns.GetOptionsFrame()
  local grid, spec2 = f.grid, f.cards[2].card
  local function Y(w) return select(5, w:GetPoint(1)) end
  T.eq(grid.box:GetHeight(), 32 + 3 + 5, "une seule ligne d'objets")
  local height = f:GetHeight()
  local missing
  for _, cb in ipairs(f.checks) do
    if cb.key == "gridShowMissing" then missing = cb end
  end
  env.WoW.Click(missing)
  local lines = math.min(4, math.ceil(#ns.SetCandidates("FOREST", true) / 10))
  T.ok(lines > 1)
  T.eq(grid.box:GetHeight(), lines * 35 + 5)
  T.eq(f:GetHeight(), height + (lines - 1) * 35, "la fenêtre grandit avec la grille")
  env.WoW.Click(missing)
  T.eq(f:GetHeight(), height)
  env.WoW.Click(f.setButtons[10])
  T.ok(f:GetHeight() < height, "aucun objet : la grille disparaît")
  T.ok(not grid.box:IsShown())
  T.contains(grid.counter:GetText(), "You have none of this biome's items.")
  env.WoW.Click(f.setButtons[1])
  T.eq(f:GetHeight(), height)

  AddSets(env)
  ns.RefreshOptions()
  local before = Y(spec2)
  local spec1 = f.cards[1]
  env.WoW.Click(spec1.pick)
  env.WoW.Click(spec1.rows[2])
  T.ok(spec1.squares[1]:IsShown())
  T.eq(Y(spec2), before, "les cartes gardent leur hauteur")
  env.WoW.Click(spec1.pick)
  env.WoW.Click(spec1.rows[1])
  T.eq(Y(spec2), before)
end

tests["options: onglets Général, Affichage, Équipement et Nouveautés, deux colonnes chacun"] = function()
  local env, ns = T.load("enUS", nil, { Version = "1.4.1" })
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  T.eq(f:GetWidth(), 760)
  T.eq(#f.tabs, 4)
  T.eq(f.tabs[1].button.text:GetText(), "General")
  T.eq(f.tabs[2].button.text:GetText(), "Display")
  T.eq(f.tabs[3].button.text:GetText(), "Equipment")
  T.eq(f.tabs[4].button.text:GetText(), "What's new")
  local equipment = f.tabs[3].page
  T.eq(f.setButtons[1]:GetParent(), equipment)
  local point = f.setButtons[1]._point
  T.eq(type(point[2]) == "table" and point[4] or point[2], 18, "listes à gauche")
  T.ok(select(4, f.cards[1].card:GetPoint(1)) > 380, "équipement par défaut à droite")
  T.ok(not f.setButtons[1]:IsVisible(), "onglet Général affiché d'abord")
  env.WoW.Click(f.tabs[3].button)
  T.ok(f.setButtons[1]:IsVisible())
  for key, slider in pairs(f.sliders) do
    local general = key == "fadeAlpha"
    local tab = general and 1 or 2
    T.ok(slider:GetParent() == f.tabs[tab].page, key .. " : dans l'onglet " .. f.tabs[tab].button.text:GetText())
    if general then
      T.ok(slider._point[2] > 380, key .. " : visibilité dans la colonne de droite")
    else
      T.ok(slider._point[2] < 380, key .. " : apparence dans la colonne de gauche, sous la disposition")
    end
  end
end

tests["options: catégories Terrains, Ennemis, Zone, Eau, Monture, Jour et nuit"] = function()
  local env, ns = Load({ autoEquip = false })
  env.WoW.Give(19120)
  env.WoW.Give(9999)
  env.WoW.Give(2042)
  ns.ToggleOptions()
  ns.SelectOptionsTab(3)
  local f = ns.GetOptionsFrame()
  local keys = {}
  for i, b in ipairs(f.categories) do
    keys[i] = b.key
    T.eq(b.icon:GetTexture(), ns.CATEGORY_ICONS[b.key], b.key .. " : son panneau")
  end
  T.eq(table.concat(keys, " "), "TERRAIN ENEMY ZONE WATER MOUNT TIME")
  local function X(b) return b._point[2] end
  local byPlace = {}
  for _, b in ipairs(f.categories) do byPlace[#byPlace + 1] = b end
  table.sort(byPlace, function(a, b) return X(a) < X(b) end)
  local placed = {}
  for i, b in ipairs(byPlace) do placed[i] = b.key end
  T.eq(table.concat(placed, " "), "MOUNT WATER ZONE ENEMY TIME TERRAIN", "panneaux dans l'ordre de priorité")
  T.ok(X(byPlace[6]) + byPlace[6]:GetWidth() <= X(byPlace[1]) + 300, "une seule ligne, dans la colonne")
  T.eq(#f.categorySeparators, 5)
  T.eq(f.categoryName:GetText(), "Terrains")
  T.eq(f.categoryRank:GetText(), "· Priority 6 of 6")
  T.ok(f.categories[1].border:IsShown(), "Terrains d'abord")
  T.ok(not f.categories[2].border:IsShown())
  f.categories[4]._scripts.OnEnter(f.categories[4])
  T.eq(env.WoW.TooltipText(), "Water\nPriority 2 of 6")
  T.ok(f.setButtons[1]:IsShown())
  T.ok(f.categoryAuto:IsShown(), "Terrains a sa propre case")
  T.eq(f.categoryAuto.label:GetText(), "Equip terrain items automatically")
  T.eq(f.categoryAuto:GetChecked(), true, "terrains : cochée par défaut")
  local function Top(w) return w._point[5] or w._point[3] end
  T.ok(Top(f.setButtons[1]) < Top(f.categoryAuto), "les biomes sous la case")
  T.ok(f.paused:IsShown(), "interrupteur général en pause : c'est signalé")
  T.eq(f.paused:GetText(), "Automatic equipment is paused (window button)")
  T.ok(Top(f.paused) < Top(f.categoryName), "l'avertissement sous le nom de la rubrique")
  for _, cb in ipairs(f.checks) do T.ok(cb.key ~= "autoEquip", "plus de case générale dans les options") end
  T.contains(env.WoW.Texts(f.tabs[3].page), "Click the items to equip automatically.")

  env.WoW.Click(f.categories[3])
  T.ok(not f.setButtons[1]:IsShown(), "pas d'icônes de terrain pour la zone")
  T.ok(not f.enemyButtons[1]:IsShown())
  T.ok(f.categoryAuto:IsShown())
  T.eq(f.categoryAuto.label:GetText(), "Equip zone items automatically")
  T.eq(f.categoryAuto:GetChecked(), false, "zone : décochée par défaut")
  T.ok(Cell(f.grid, 2042), "objets de zone de la table")
  T.ok(not Cell(f.grid, 19120))
  env.WoW.Click(Cell(f.grid, 2042))
  T.eq(ns.db.zoneList[1], 2042)

  env.WoW.Click(f.categories[4])
  T.eq(f.categoryAuto.label:GetText(), "Equip automatically in water")
  T.eq(f.categoryAuto:GetChecked(), false, "eau : décochée par défaut")
  T.ok(not Cell(f.grid, 9999) and not Cell(f.grid, 19120), "pas les autres objets des sacs")
  env.WoW.Click(Cell(f.grid, 7052))
  T.eq(ns.db.waterList[1], 7052)
  env.WoW.Click(f.categoryAuto)
  T.eq(ns.db.autoWater, true)

  env.WoW.Click(f.categories[5])
  T.eq(f.categoryAuto.label:GetText(), "Equip automatically when mounted")
  T.eq(f.categoryAuto:GetChecked(), true, "monture : cochée par défaut")
  T.eq(#ns.db.mountList, 0)
end

tests["options: grille des objets d'un biome"] = function()
  local env, ns = Load({ gridShowMissing = true })
  env.WoW.Give(19120)
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  T.eq(#f.setButtons, 10, "les dix biomes, pas de liste par défaut")
  T.contains(f.setLabel:GetText(), "Forest and Grassland")
  T.ok(f.setButtons[1].border:IsShown())
  T.ok(not f.setButtons[2].border:IsShown())
  local grid = f.grid
  local owned, missing = Cell(grid, 19120), Cell(grid, 287043)
  T.ok(owned and missing, "les objets de la forêt sont dans la grille")
  T.eq(grid.cells[1].id, 19120, "les objets possédés d'abord")
  T.eq(owned.icon:IsDesaturated(), false)
  T.eq(missing.icon:IsDesaturated(), true, "absent des sacs : grisé")
  T.ok(not Cell(grid, 12930), "un objet du marais n'y est pas")
  T.ok(not owned.border:IsShown())
  env.WoW.Click(owned)
  T.eq(ns.db.sets.FOREST[1], 19120)
  T.ok(Cell(grid, 19120).border:IsShown(), "surbrillance une fois choisi")
  T.eq(Cell(grid, 19120).rank:GetText(), "1")
  env.WoW.Click(Cell(grid, 287043))
  T.eq(Cell(grid, 287043).rank:GetText(), "2")
  T.eq(grid.counter:GetText(), "", "pas de compteur sous la grille")
  env.WoW.Click(Cell(grid, 19120))
  T.eq(#ns.db.sets.FOREST, 1)
  T.eq(ns.db.sets.FOREST[1], 287043)
end

tests["options: autre biome, ancienne entrée par nom gardée"] = function()
  local env, ns = Load({ sets = { MARSH = { "Old Ring" } } })
  env.WoW.Give(12930)
  env.WoW.Give(19120)
  ns.ToggleOptions()
  local f = ns.GetOptionsFrame()
  env.WoW.Click(f.setButtons[2])
  T.contains(f.setLabel:GetText(), "Marsh and Swamp")
  local grid = f.grid
  T.ok(Cell(grid, 12930), "objet du marais")
  T.ok(not Cell(grid, 19120), "objet de la forêt absent")
  local old = Cell(grid, "Old Ring")
  T.ok(old and old.border:IsShown(), "ancienne entrée par nom gardée")
  env.WoW.Click(old)
  T.eq(#ns.db.sets.MARSH, 0)
end

return tests
