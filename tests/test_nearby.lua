local T = ...
local tests = {}

local TIGERBANE, BLISTERPAW, SEAL = 1465, 286568, 13209

local function Icons(ns)
  local labels = {}
  for _, icon in ipairs(ns.GetBanner().monsterIcons) do
    if icon:IsShown() then labels[#labels + 1] = icon.label end
  end
  return table.concat(labels, ",")
end

local function Shown(pool)
  local ids = {}
  for _, row in ipairs(pool) do
    if row:IsShown() then ids[#ids + 1] = row.item.id end
  end
  return table.concat(ids, " ")
end

local function Azshara(env, x, y)
  env.WoW.maps = {
    [1447] = { name = "Azshara", parentMapID = 1414 },
    [1414] = { name = "Kalimdor", parentMapID = 947 },
    [3002] = { name = "Some Cave", parentMapID = 1447 },
  }
  env.WoW.mapID = 1447
  env.WoW.position = { x, y }
  env.WoW.SetPlace("Azshara", "")
end

tests["autour de vous: les types près du joueur"] = function()
  local env, ns = T.load()
  Azshara(env, 0.05, 0.45)
  T.eq(table.concat(ns.Location().monsters, ","), "HUMANOID,GIANT,BEAST,DEMON,DRAGONKIN,UNDEAD",
    "le lieu garde les parts de toute la zone")
  local view = ns.MonsterView()
  T.ok(view.nearby)
  T.eq(table.concat(view.monsters, ","), "BEAST,GIANT,HUMANOID,DEMON,DRAGONKIN,UNDEAD")
  T.eq(view.monsterShares.BEAST, 92)
  T.eq(view.monsterSet.BEAST, 3)
  T.eq(view.monsterSet.GIANT, 1)
  T.eq(view.monsterSet.HUMANOID, 0)

  T.eq(Icons(ns), "Beast,Giant,Humanoid,Demon,Dragonkin,Undead")
  local icons = ns.GetBanner().monsterIcons
  icons[1]._scripts.OnEnter(icons[1])
  local function Line(key) return "|T" .. ns.FAMILIES[key].icon .. ":14:14|t " .. ns.FAMILIES[key].name end
  T.eq(env.WoW.TooltipText(), "Beast\nAround you: Very common (92%)\nWhole zone: 14%\n" .. Line("AQUATIC")
    .. "\nClick: only items against this type")
  icons[3]._scripts.OnEnter(icons[3])
  T.eq(env.WoW.TooltipText(), "Humanoid\nNone around you\nWhole zone: 52%\n" .. Line("AQUATIC") .. "\n" .. Line("NAGA")
    .. "\n" .. Line("FURBOLG") .. "\nClick: only items against this type")
  T.ok(icons[3].tex._desaturated, "absent autour : grisé")
  T.eq(icons[3]:GetAlpha(), 0.4)
  T.eq(select(1, icons[3].dots[1]:GetVertexColor()), 0.35, "aucun point")
  T.ok(not icons[1].tex._desaturated)
  T.eq(icons[1]:GetAlpha(), 1)
  env.WoW.Click(icons[3])
  T.eq(ns.MonsterFilter(), "HUMANOID")
  T.eq(icons[3]:GetAlpha(), 1, "le panneau choisi reste vif, même sans humanoïdes autour")
  T.eq(icons[1]:GetAlpha(), 0.4)
  env.WoW.Click(icons[3])

  local fr, frNs = T.load("frFR")
  Azshara(fr, 0.05, 0.45)
  local beast = frNs.GetBanner().monsterIcons[1]
  beast._scripts.OnEnter(beast)
  T.contains(fr.WoW.TooltipText(), "Autour de vous : Très présent (92 %)\nToute la zone : 14 %")
end

tests["autour de vous: suit le joueur"] = function()
  local env, ns = T.load()
  env.WoW.Give(TIGERBANE)
  env.WoW.Give(BLISTERPAW)
  env.WoW.Give(SEAL)
  Azshara(env, 0.05, 0.45)
  local section = ns.GetItemsFrame().sections.MONSTER
  T.eq(Shown(section.rows), BLISTERPAW .. " " .. TIGERBANE .. " " .. SEAL, "triés par présence autour")

  env.WoW.position = { 0.65, 0.55 }
  T.eq(Icons(ns), "Beast,Giant,Humanoid,Demon,Dragonkin,Undead", "pas encore vu")
  env.WoW.Tick(1)
  T.eq(Icons(ns), "Giant,Humanoid,Beast,Demon,Dragonkin,Undead", "la fenêtre suit le déplacement")
  T.eq(ns.MonsterView().monsterShares.GIANT, 82)
  T.eq(Shown(section.rows), BLISTERPAW .. " " .. SEAL .. " " .. TIGERBANE)

  env.WoW.mapID = 3002
  T.eq(ns.MonsterView().monsterShares.GIANT, 82, "dans une grotte : la carte de la zone au-dessus")
end

tests["autour de vous: l'équipement suit toute la zone"] = function()
  local env, ns = T.load()
  Azshara(env, 0.05, 0.45)
  T.eq(ns.Location().monsterSet.HUMANOID, 3)
  T.eq(table.concat(ns.StrongHere(BLISTERPAW), ","), "BEAST,HUMANOID")
  T.eq(ns.MonsterShare(BLISTERPAW), 52, "parts de la zone hors de la fenêtre")
end

tests["autour de vous: toute la zone sans position, hors de la carte ou sans grille"] = function()
  local env, ns = T.load()
  Azshara(env, 0.05, 0.45)
  env.WoW.position = nil
  T.eq(ns.MonsterView(), ns.Location(), "sans position")
  env.WoW.Tick(1)
  T.eq(Icons(ns), "Humanoid,Giant,Beast,Demon,Dragonkin,Undead")
  local icons = ns.GetBanner().monsterIcons
  icons[3]._scripts.OnEnter(icons[3])
  T.eq(env.WoW.TooltipText(), "Beast\nCommon (14%)\n|T" .. ns.FAMILIES.AQUATIC.icon .. ":14:14|t Aquatic creatures\n"
    .. "Click: only items against this type")

  env.WoW.position = { 1.4, 0.5 }
  T.eq(ns.MonsterView(), ns.Location(), "position hors de la carte")
  env.WoW.position = { 0.07, 0.45 }
  env.WoW.secrets[0.07] = true
  T.eq(ns.MonsterView(), ns.Location(), "position secrète écartée")
  env.WoW.secrets[0.07] = nil
  env.WoW.position = { 0.05, 0.45 }
  env.WoW.mapID = 1414
  T.eq(ns.MonsterView(), ns.Location(), "la carte n'est pas celle de la zone")
  env.WoW.mapID = 1447
  T.ok(ns.MonsterView().nearby)
  env.WoW.SetPlace("Moonglade", "")
  env.WoW.maps[1450] = { name = "Moonglade", parentMapID = 1414 }
  env.WoW.mapID = 1450
  env.WoW.position = { 0.02, 0.02 }
  T.eq(ns.MonsterView(), ns.Location(), "trop peu de monstres autour")
  env.WoW.SetPlace("Orgrimmar", "")
  T.eq(ns.MonsterView(), ns.Location(), "pas de grille")
end

tests["autour de vous: toute l'instance en donjon"] = function()
  local env, ns = T.load()
  Azshara(env, 0.05, 0.45)
  env.WoW.SetPlace("Blackmaw Hold", nil, "Blackmaw Hold", 2930)
  T.eq(ns.MonsterView(), ns.Location())
  T.eq(Icons(ns), "Demon,Humanoid,Beast,Elemental,Undead")
  local beast = ns.GetBanner().monsterIcons[3]
  beast._scripts.OnEnter(beast)
  T.eq(env.WoW.TooltipText(), "Beast\nCommon (21%)\nClick: only items against this type")
end

tests["autour de vous: seulement les 3 types, parmi ceux autour"] = function()
  local env, ns = T.load("enUS", { topMonsterTypes = true })
  Azshara(env, 0.05, 0.45)
  T.eq(Icons(ns), "Beast,Giant")
  env.WoW.position = { 0.45, 0.65 }
  env.WoW.Tick(1)
  T.eq(Icons(ns), "Humanoid,Giant,Dragonkin")
end

tests["autour de vous: en marchant, la fenêtre ne se refait que si les types ou leurs points changent"] = function()
  local env, ns = T.load()
  Azshara(env, 0.05, 0.45)
  local function Key(view)
    local parts = {}
    for _, key in ipairs(view.monsters) do parts[#parts + 1] = key .. view.monsterSet[key] end
    return table.concat(parts, ",")
  end
  local calls = 0
  local refresh = ns.RefreshUI
  ns.RefreshUI = function(...)
    calls = calls + 1
    return refresh(...)
  end
  local same, changed = 0, 0
  local before = ns.MonsterView()
  for step = 1, 18 do
    env.WoW.position = { 0.05 + step * 0.05, 0.45 }
    local view = ns.MonsterView()
    local moved = view ~= before
    local differs = moved and Key(view) ~= Key(before)
    calls = 0
    env.WoW.Tick(1)
    if moved and not differs then
      same = same + 1
      T.eq(calls, 0, "autre case, mêmes types et mêmes points : rien à redessiner")
    elseif differs then
      changed = changed + 1
      T.eq(calls, 1, "les types ou leurs points changent : un redessin")
    else
      T.eq(calls, 0, "même case : rien")
    end
    before = view
  end
  T.ok(same > 0 and changed > 0, "le trajet passe par les deux cas")
end

tests["autour de vous: /biome where"] = function()
  local env = T.load()
  Azshara(env, 0.05, 0.45)
  env.WoW.ClearChat()
  env.WoW.Slash("/biome where")
  local chat = env.WoW.Chat()
  T.contains(chat, "Monster types: Humanoid, Giant, Beast, Demon, Dragonkin, Undead")
  T.contains(chat, "Around you: Beast, Giant")
end

return tests
