# Changelog

## Unreleased

- Six more biome items: Unearthed Barrier (Marsh and Swamp), Mark of Tyranny, The Lion Horn of Stormwind,
  Darkmoon Card: Heroism, Defender's Grip Stabilizer and Toy Soldier (Stronghold or City).
- New item lists next to the terrains: Zone (items that work in one zone, such as Staff of Westfall), Water
  (put on while swimming) and Mount (put on while mounted). Each has its own auto-equip checkbox; Water and Zone
  are off by default. When you leave the water or your mount, what you wore before comes back.
- The Water and Mount lists only offer the items that matter: swim speed and underwater breathing items, and
  mount speed items such as Carrot on a Stick. The Desert Rose (desert only) and Wintersaber Hide Lined Gloves
  (Winterspring only) are put on only there. Their tooltips say whether they are active.
- The Desert Rose moves from the Desert list to the Mount list, since it only works when mounted in deserts. If
  you had put it in your Desert list, it moves to your Mount list on its own.
- Tooltips of water and mount items say when they work, for example "Inactive here (Mount, Desert)".
- Water options: ignore water completely, set the detection delay (0 to 5 s, 1.5 s by default), and a button
  to restore the defaults.
- The window shows a Water or Mount icon next to the biomes, and one section per list: Terrain, Zone, Water,
  Mount.
- Options in two tabs, Window and Equipment. A line above the lists shows their priority: Mount > Water > Zone >
  Terrains.
- When no biome item works where you are, the window only shows the zone and its biomes.
- The biomes of a dungeon, raid or battleground now only apply inside it. Outdoor places with the same name,
  such as the Ruins of Lordaeron above Undercity, take the biomes of their zone.

## v1.0.0 - 2026-12-02

First release.

- Biome window: the zone, subzone and biomes you are in, and the biome items in your bags and on you that work
  there. Biomes as a row of icons or one per line with their names, items as names or a row of icons.
- Automatic equipment: one list per biome, put on when the biome changes, after combat if needed. A button in
  the corner of the window turns it on or off.
- Default gear: an equipment set per specialization takes back the slots of biome items that no longer work
  here. Choose which trinket and ring of the set stay next to a biome item.
- Trinkets and rings: a slot menu on click, or left click for slot 1 and right click for slot 2.
- Item tooltips: "Active here" or "Inactive here" on biome items.
- Minimap button that opens the options.
- Icon size, font, font size, scale and background transparency settings.
- `/biome where` to check a place and its biomes, `/biome equip` to equip the lists by hand.
- English, French, German, Spanish, Italian, Brazilian Portuguese, Russian, Korean, Simplified and Traditional
  Chinese.

