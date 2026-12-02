local ADDON_NAME, ns = ...
local L = ns.L

local FOREST, MARSH, WASTELAND, DESERT, SNOWY = "FOREST", "MARSH", "WASTELAND", "DESERT", "SNOWY"
local MOUNTAIN, HAUNTED, UNDERGROUND, CITY, VOLCANIC = "MOUNTAIN", "HAUNTED", "UNDERGROUND", "CITY", "VOLCANIC"

local function Media(file)
  return "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\" .. file
end

local function Icon(key)
  return Media("Biome_" .. key)
end

ns.BIOME_ORDER = { FOREST, MARSH, WASTELAND, DESERT, SNOWY, MOUNTAIN, HAUNTED, UNDERGROUND, CITY, VOLCANIC }

ns.BIOMES = {
  FOREST      = { name = L.BIOME_FOREST,      icon = Icon(FOREST) },
  MARSH       = { name = L.BIOME_MARSH,       icon = Icon(MARSH) },
  WASTELAND   = { name = L.BIOME_WASTELAND,   icon = Icon(WASTELAND) },
  DESERT      = { name = L.BIOME_DESERT,      icon = Icon(DESERT) },
  SNOWY       = { name = L.BIOME_SNOWY,       icon = Icon(SNOWY) },
  MOUNTAIN    = { name = L.BIOME_MOUNTAIN,    icon = Icon(MOUNTAIN) },
  HAUNTED     = { name = L.BIOME_HAUNTED,     icon = Icon(HAUNTED) },
  UNDERGROUND = { name = L.BIOME_UNDERGROUND, icon = Icon(UNDERGROUND) },
  CITY        = { name = L.BIOME_CITY,        icon = Icon(CITY) },
  VOLCANIC    = { name = L.BIOME_VOLCANIC,    icon = Icon(VOLCANIC) },
}

ns.UNKNOWN_ICON = Icon("DEFAULT")
ns.STATES = {
  WATER = { name = L.CAT_WATER, icon = Media("Water") },
  MOUNT = { name = L.CAT_MOUNT, icon = Media("Mount") },
}
ns.AUTO_EQUIP_ICON = Media("AutoEquip")
ns.LOGO_ICON = Media("Logo")
ns.MISSING_ITEM_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

ns.ZONES = {
  [36]    = { "Alterac Mountains", SNOWY, MOUNTAIN },
  [45]    = { "Arathi Highlands", FOREST, MOUNTAIN },
  [3]     = { "Badlands", WASTELAND, DESERT, MOUNTAIN },
  [25]    = { "Blackrock Mountain", MOUNTAIN, CITY },
  [4]     = { "Blasted Lands", WASTELAND, DESERT },
  [46]    = { "Burning Steppes", WASTELAND, MOUNTAIN },
  [41]    = { "Deadwind Pass", WASTELAND, MOUNTAIN, HAUNTED },
  [1]     = { "Dun Morogh", FOREST, SNOWY, MOUNTAIN },
  [10]    = { "Duskwood", FOREST, HAUNTED },
  [139]   = { "Eastern Plaguelands", FOREST, WASTELAND, HAUNTED },
  [12]    = { "Elwynn Forest", FOREST },
  [267]   = { "Hillsbrad Foothills", FOREST, MOUNTAIN },
  [47]    = { "The Hinterlands", FOREST, MOUNTAIN },
  [1537]  = { "Ironforge", UNDERGROUND, CITY },
  [38]    = { "Loch Modan", FOREST, MOUNTAIN },
  [44]    = { "Redridge Mountains", FOREST, MOUNTAIN },
  [16591] = { "Riverglades", FOREST, MARSH },
  [51]    = { "Searing Gorge", WASTELAND, MOUNTAIN },
  [130]   = { "Silverpine Forest", FOREST, WASTELAND, HAUNTED },
  [1519]  = { "Stormwind City", FOREST, CITY },
  [33]    = { "Stranglethorn Vale", FOREST, MOUNTAIN },
  [8]     = { "Swamp of Sorrows", FOREST, MARSH, HAUNTED },
  [85]    = { "Tirisfal Glades", FOREST, WASTELAND, HAUNTED },
  [1497]  = { "Undercity", WASTELAND, HAUNTED, UNDERGROUND, CITY },
  [28]    = { "Western Plaguelands", FOREST, WASTELAND, HAUNTED },
  [40]    = { "Westfall", FOREST, WASTELAND },
  [11]    = { "Wetlands", FOREST, MARSH },

  [331]   = { "Ashenvale", FOREST },
  [16]    = { "Azshara", FOREST, MOUNTAIN },
  [17]    = { "The Barrens", WASTELAND, DESERT, MOUNTAIN },
  [148]   = { "Darkshore", FOREST, MARSH },
  [1657]  = { "Darnassus", FOREST, CITY },
  [405]   = { "Desolace", WASTELAND, DESERT },
  [14]    = { "Durotar", WASTELAND, DESERT },
  [15]    = { "Dustwallow Marsh", FOREST, MARSH },
  [361]   = { "Felwood", FOREST, WASTELAND, HAUNTED },
  [357]   = { "Feralas", FOREST, MARSH },
  [493]   = { "Moonglade", FOREST },
  [616]   = { "Mount Hyjal", FOREST, MOUNTAIN },
  [215]   = { "Mulgore", FOREST, MOUNTAIN },
  [1637]  = { "Orgrimmar", WASTELAND, DESERT, CITY },
  [16651] = { "Shen'dralas", FOREST, WASTELAND, HAUNTED },
  [1377]  = { "Silithus", WASTELAND, DESERT },
  [406]   = { "Stonetalon Mountains", FOREST, MOUNTAIN },
  [440]   = { "Tanaris", WASTELAND, DESERT },
  [141]   = { "Teldrassil", FOREST },
  [400]   = { "Thousand Needles", DESERT, MOUNTAIN },
  [1638]  = { "Thunder Bluff", MOUNTAIN, CITY },
  [490]   = { "Un'Goro Crater", FOREST, MARSH },
  [618]   = { "Winterspring", FOREST, SNOWY, MOUNTAIN },

  [3428]  = { "Ahn'Qiraj", DESERT, CITY },
  [16620] = { "Alcaz Prison", UNDERGROUND, CITY },
  [719]   = { "Blackfathom Deeps", CITY },
  [16554] = { "Blackmaw Hold", FOREST, MOUNTAIN, UNDERGROUND, CITY },
  [1584]  = { "Blackrock Depths", UNDERGROUND, CITY },
  [1583]  = { "Blackrock Spire", UNDERGROUND, CITY },
  [2677]  = { "Blackwing Lair", UNDERGROUND, CITY },
  [16544] = { "City of Dalaran", CITY },
  [1581]  = { "The Deadmines", UNDERGROUND, CITY },
  [2557]  = { "Dire Maul", FOREST, HAUNTED, CITY },
  [16550] = { "The Drowned City", MARSH, HAUNTED, CITY },
  [16732] = { "Excavation Site: Wetlands", FOREST, MARSH },
  [721]   = { "Gnomeregan", UNDERGROUND, CITY },
  [16919] = { "The Hall of Thanes", HAUNTED, UNDERGROUND, CITY },
  [16842] = { "Krol'dok Stronghold", FOREST, MOUNTAIN, CITY },
  [2100]  = { "Maraudon", MARSH, HAUNTED, UNDERGROUND },
  [2717]  = { "Molten Core", UNDERGROUND },
  [3456]  = { "Naxxramas", HAUNTED, CITY },
  [2159]  = { "Onyxia's Lair", UNDERGROUND },
  [2437]  = { "Ragefire Chasm", UNDERGROUND },
  [722]   = { "Razorfen Downs", WASTELAND, HAUNTED, CITY },
  [491]   = { "Razorfen Kraul", WASTELAND, CITY },
  [3429]  = { "Ruins of Ahn'Qiraj", DESERT, CITY },
  [16611] = { "Ruins of Lordaeron", WASTELAND, HAUNTED, CITY },
  [796]   = { "Scarlet Monastery", HAUNTED, CITY },
  [2057]  = { "Scholomance", HAUNTED, CITY },
  [209]   = { "Shadowfang Keep", FOREST, HAUNTED, CITY },
  [16667] = { "The Shaper's Terrace", FOREST, MARSH },
  [717]   = { "The Stockade", UNDERGROUND, CITY },
  [2017]  = { "Stratholme", WASTELAND, HAUNTED, CITY },
  [16076] = { "Temple of Ahn'Qiraj", DESERT, CITY },
  [1477]  = { "The Temple of Atal'Hakkar", MARSH, HAUNTED, CITY },
  [1337]  = { "Uldaman", DESERT, UNDERGROUND, CITY },
  [718]   = { "Wailing Caverns", MARSH, UNDERGROUND },
  [16593] = { "Zephras Isle", FOREST, MOUNTAIN },
  [1176]  = { "Zul'Farrak", WASTELAND, DESERT, HAUNTED, CITY },
  [1977]  = { "Zul'Gurub", FOREST, HAUNTED, CITY },

  [2597]  = { "Alterac Valley", FOREST, SNOWY, MOUNTAIN },
  [3358]  = { "Arathi Basin", FOREST, MOUNTAIN },
  [16606] = { "Darkspear Islands", FOREST },
  [3277]  = { "Warsong Gulch", FOREST, CITY },
}

ns.SUBZONES = {
  [35]         = { "Booty Bay", FOREST, CITY, zone = 33 },
  [489]        = { "Thalanaar", FOREST, zone = 357 },
  [2255]       = { "Everlook", CITY, zone = 618 },
  [976]        = { "Gadgetzan", CITY, zone = 440 },
  [3478]       = { "Gates of Ahn'Qiraj", DESERT, CITY, zone = 1377 },
  ["Dalaran"]  = { "Dalaran", CITY, zone = 16544 },
  ["Valanaar"] = { "Valanaar", FOREST, CITY, zone = 16593 },
}

ns.ITEMS = {
  [287043] = { "Predaceous Band", FOREST },
  [279891] = { "Guidance of Ursoc", FOREST },
  [279892] = { "Wisdom of Ursol", FOREST },
  [18470]  = { "Royal Seal of Eldre'Thalas", FOREST },
  [19120]  = { "Rune of the Guard Captain", FOREST },
  [270275] = { "Cleansed Vilebranch Medallion", FOREST },
  [270225] = { "Jewel of the Guard Captain", FOREST },
  [270276] = { "Cleansed Vilebranch Icon", FOREST },
  [270226] = { "Golden Banana", FOREST },
  [277910] = { "Mysticbloom Seed", FOREST },
  [21566]  = { "Rune of Perfection", FOREST },
  [21565]  = { "Rune of Perfection", FOREST },
  [21568]  = { "Rune of Duty", FOREST },
  [21567]  = { "Rune of Duty", FOREST },
  [271905] = { "Enriched Seal", FOREST },
  [271903] = { "Enriched Seal", FOREST },
  [272059] = { "Darkspear Voodoo Seal", FOREST },
  [272061] = { "Darkspear Voodoo Seal", FOREST },
  [271904] = { "Volunteer's Lucky Seal", FOREST },
  [271906] = { "Volunteer's Lucky Seal", FOREST },
  [272062] = { "Relentless Raider's Seal", FOREST },
  [272060] = { "Relentless Raider's Seal", FOREST },

  [12930]  = { "Briarwood Reed", MARSH },
  [286982] = { "Unearthed Barrier", MARSH },

  [277950] = { "Wastewanderer Rations", WASTELAND },
  [11302]  = { "Uther's Strength", WASTELAND, HAUNTED },
  [20512]  = { "Sanctified Orb", WASTELAND, HAUNTED },

  [277844] = { "Mirage Mirror", DESERT },
  [286556] = { "Winds of Tanaris", DESERT },

  [249469] = { "Frozen Heart of the Mountain", SNOWY },
  [274760] = { "Everlook Delivery Bot", SNOWY },

  [11819]  = { "Second Wind", MOUNTAIN },

  [18472]  = { "Royal Seal of Eldre'Thalas", HAUNTED },

  [18469]  = { "Royal Seal of Eldre'Thalas", UNDERGROUND },

  [279863] = { "Black Horn Necklace", CITY },
  [13966]  = { "Mark of Tyranny", CITY },
  [14557]  = { "The Lion Horn of Stormwind", CITY },
  [19287]  = { "Darkmoon Card: Heroism", CITY },
  [272440] = { "Defender's Grip Stabilizer", CITY },
  [274386] = { "Toy Soldier", CITY },

  [249470] = { "Molten Heart of the Mountain", VOLCANIC },

  [2042]   = { "Staff of Westfall", zones = { 12, 40, 44, 1581 } },
  [251533] = { "Forsaken Greataxe", zones = { 130, 267 } },
  [251534] = { "Gnarled Necromancer's Staff", zones = { 130, 267 } },
  [6321]   = { "Silverlaine's Family Seal", zones = { 85, 130, 209 } },
  [6693]   = { "Agamaggan's Clutch", zones = { 17, 400, 491, 722 } },
  [285089] = { "Swamp Roamer's Band", zones = { 15, 8 } },
  [281598] = { "Rusthowl's Worn Collar", zones = { 616 } },
  [18706]  = { "Arena Master", zones = { "Battle Ring", "The Maul" } },
  [19024]  = { "Arena Grand Master", zones = { "Battle Ring", "The Maul" } },
}

ns.WATER_ITEMS = {
  [273084] = { "Cloak of Hermitic Bliss" },
  [7052]   = { "Azure Silk Belt" },
  [260308] = { "Hyjal Postal Clasp" },
  [18411]  = { "Spry Boots" },
  [220835] = { "First Sergeant's Mail Sabatons" },
  [223077] = { "Sergeant Major's Mail Sabatons" },
  [19979]  = { "Hook of the Master Angler" },

  [10506]  = { "Deepdive Helmet" },
  [9452]   = { "Hydrocane" },
  [21526]  = { "Band of Icy Depths" },
  [284699] = { "Still Water Band" },
  [286646] = { "Gill's Gills" },
  [286998] = { "Deep Flora Bindings" },
}

ns.MOUNT_ITEMS = {
  [11122]  = { "Carrot on a Stick" },
  [282631] = { "Xorothian Footwraps" },
  [287010] = { "Outrider's Gloves" },
  [274648] = { "The Desert Rose", DESERT },
  [284266] = { "Wintersaber Hide Lined Gloves", zones = { 618 } },
}
