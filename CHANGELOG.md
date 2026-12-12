# Changelog

## Unreleased

## v1.5.2 - 2026-12-12

- Update data for Hyjal Summit and Barrow Deeps

## v1.5.1 - 2026-12-11

- Monster types that aren't really there are gone: elementals in Mulgore, demons in Durotar, Westfall, the Wetlands
  and Silithus, giants in Silithus. They came from quest or event creatures and summoned warlock demons.

## v1.5.0 - 2026-12-11

- Day and night: some items now get stronger by day or at night (Dawnbloom Bracers, Moonwoven Leggings, Nightsaber
  Leggings, Moongazer's Wand, and the 3-piece bonus of the Spirit of Eskhandar). Night runs from 9 PM to 5:30 AM,
  server time. A Day or Night sign shows in the window when you carry one of these items, and a new Day and night
  category in the Equipment tab holds a list for each, equipped automatically when the time comes.
- The priority between categories can now be changed, in the new Priority order list of the Equipment tab.
- Fixed an error that blocked the addon when equipping a weapon in combat. The game lets no addon change gear in
  combat, weapons included: a weapon now waits for the end of combat like other items, with the clock on its icon.
- 3 more water items are known: Luffa, which does more in or on water, and two pairs of boots that let you walk on
  water (Surfer Shoes, Deep-Sea Waders).
- The key bindings have their own Biome Ahead section in the game's Key Bindings, instead of sitting under Add-ons.

## v1.4.2 - 2026-12-11

- The new raids The Barrow Deeps and Hyjal Summit are known: their biomes, monster types and families. Hyjal
  Summit is Forest and Grassland and Mountainous, and also Snowy on its snowy peaks. This data is provisional: it
  comes from first visits and will be confirmed or corrected in a coming update.
- A ? next to the biomes marks a place whose data is not confirmed yet (Hyjal Summit, The Barrow Deeps). Hover it
  for details; /biome where says it too.
- Inside a dungeon or raid, the addon always uses that instance, even where the game shows the name of the zone
  outside, as in parts of Hyjal Summit.
- 57 items from the new raids are known: 13 that grow stronger in a biome (5 of them Snowy), 1 in water, and 43
  against a monster type, including the first item against Giants and two against Dragonkin from Onyxia's Lair.

## v1.4.1 - 2026-12-09

- Smoother play: the window no longer redraws for gear it does not show, like swapping to another weapon, which
  caused a small hitch. A macro or an equipment set that changes several pieces now redraws it once, when the swap
  is done.
- Walking around no longer redraws the window at each square of the monster map, only when the monster types
  around you or their dots change.
- Each redraw asks the game less: item slots are remembered, fonts and the window layer are only set when they
  change, and item cooldowns are not updated while the window is hidden.
- The window buttons (items, automatic equipment, options, padlock) now show outside the window when you hover it,
  as icons on dark badges: below the window when it sits in the top half of the screen, above it otherwise, lined up
  with its fixed side. The place name gets the full width of the window, the bars no longer grow on hover, and the
  padlock no longer covers the icons. "Window buttons" in the General tab forces them above or below.
- Tooltips open beside the hovered icon, toward the middle of the screen, instead of covering it when the window
  sits near an edge. On a vertical bar and in the item list they open to the side.

## v1.4.0 - 2026-12-09

- Key bindings, in the game's Key Bindings under Biome Ahead, so you can put them on a key or a gamepad button:
  equip all the suggested items in one press (what the To change list offers, without replacing an item that works
  here, and putting back the ones to put back), equip the lists of this place, turn automatic equipment on or off,
  show or hide the window.
- New commands: `/biome swap`, `/biome auto`, `/biome lock`, `/biome show`, `/biome hide`, `/biome toggle` and
  `/biome reset` (puts the window back in its default place).
- Visibility, in the General tab: hide the window in combat, hide it in dungeons and raids, or let it fade while
  the mouse is away (opacity to choose) and come back as soon as you hover it.
- Biome Ahead in the addon menu next to the minimap, when the game has it: a click opens the options.
- The window redraws once when you change zone, even when gear is swapped at the same time (it used to redraw up to
  five times and read your bags six times).
- A What's new tab in the options shows the new features of this version as short animated slides, with a Try it
  button that opens the matching option. The tab glows until you open it, and a message on screen tells you once
  after an update.
- Fix: when an action takes you off your mount (skinning, gathering herbs, mining, opening a chest…), your usual
  items now come back. The game refuses gear swaps during a cast; the swap now waits for the cast to end.
- Gadgetzan and Everlook now keep the biomes of their zone on top of City: Desert items like The Desert Rose work
  in Gadgetzan, Snowy items in Everlook.
- When the padlock is open, the window moves from anywhere you grab it: items, arrows and buttons included, not only
  its empty parts.
- Choose the background color (black by default) and the border color of the window, in the options under
  Appearance. Right-click a color to go back to the default one.
- The options are sorted anew. General: what the addon does (window shown, lock, minimap button, messages, item
  clicks and tooltips, reports). Display: everything about how the window looks, with a preview of your screen.
- Clearer display options. What to show is the same in every shape: names next to the icons (window only), the
  place name (zone and subzone in one box), the monster types, and the items: None, To change (only the better
  items here and the ones to put back) or All (every active item, by category). The chevron of the window still
  folds and unfolds them. An option that does not apply right now is grayed out, and the item filters no longer
  talk about sections. Your display carries over: Sections becomes Window with All, Detailed adds the names,
  Compact becomes To change. The slot-by-slot Compact list is gone.
- In the Display tab, drawn tiles and a preview of your screen:
  - Shape: Window, Horizontal bar, Double bar or Vertical bar. The double bar puts the place, biome signs and monster
    types on one line and the items on a second line, on the free side: below when the top is fixed, above when the
    bottom is. With no item to show, it is a single line.
  - Grows: which way the window grows when its content changes. Automatic by default: near an edge of the screen it
    grows away from it, in the middle both ways. Or choose right, left, up, down or both ways.
  - Reading order of the bars: by default the bar starts from its fixed side, so the place and biome signs stay
    put while items come and go at the other end. Or force it.
  - The preview shows where the window is and its fixed point; drag the window in it, or click to move it there.
  - The resize grip and the padlock sit in the free corner, and the buttons of the bars at the end of reading. The
    grip is now a bracket drawn on the border of that corner, in a lighter shade of the border color, so it no longer
    hides behind the icons and always points the right way; the padlock of the window sits on a dark badge.
  - Content, under the preview: tiles too. Show names, place, monster types, their presence dots or only the top 3;
    items None, To change or All; and also the items against types, against families and the ones to put back.
  - Appearance sits under the layout tiles, so the tab fits small screens.
  - In each tile, the drawing and its name are centered together.
- A grayed-out option now tells why in its tooltip, for example "Inactive with the Window shape" or "turn on Types
  first". The tooltip also shows when you hover the name of an option, not only its box.
- Fix: a window moved to another part of the screen no longer jumps back or shifts a few pixels, and the fixed point
  shown in the preview no longer moves when you click the window there.
- Fix: the bars have the same margin on both ends as above and below the icons, and their borders the same thickness
  on every side.
- New Horizontal and Vertical bars: everything on one line, the place name (in the tooltip of the biome signs for
  the vertical bar), biome signs, monster types, then the items. Click a monster type and its families show up
  right after it. The bar grows with its content; the buttons and the padlock show at its end when the mouse is
  over it.
- An item you click in the window while in combat, dead or casting now waits instead of being refused. A small
  watch shows on its icon, and it goes on as soon as possible: at the end of the fight, once you are alive again, or
  when the cast ends. Click it again to cancel. Weapons (main hand, off hand, ranged) are swapped right away, even
  in combat; the automatic equipment does the same and keeps the rest for after the fight.
- These messages show on screen rather than in the chat. To move them, check "Move the on-screen messages" in the
  options and drag the sample; right-click it to put it back in its place.
- Lighter and faster: only English and your game language stay in memory, the monster map of a zone is dropped
  when you leave it, the window reads your bags once per update instead of seven times, and nothing is computed
  while the window is hidden. About 20% less memory after login, and memory no longer grows as you travel.

## v1.3.11 - 2026-12-04

- Monster types and families no longer show what you only meet by exception: world event monsters (the Qiraji
  invasion, Omen in Moonglade, the elemental invasion), summoned demons and quest creatures, and types that only
  come from a single rare or boss. About thirty zones lose one or two small types.
- No more gear swaps while you are dead or a ghost. The swap waits, like in combat, and happens as soon as you are
  alive again, with the items for where you stand.

## v1.3.10 - 2026-12-04

- Default mode is SECTIONS
- Patch tests

## v1.3.9 - 2026-12-04

- Three window displays, chosen in the options under Items > Display. They replace the "Show biome names" and
  "Show item names" boxes. If you had names on, you get Detailed; otherwise Compact.
  - Compact (new, the default): one line per piece. What you wear (gold frame), then an arrow and the items that
    would be better here, then a back arrow and the piece to put back. Long lines continue below, after the arrow.
    Each item shows in its corner the sign of why it works here: the biome, the monster type or family, water,
    mount, or a globe for zone items. Hover the arrows for a reminder.
  - Sections: signs and item icons under their titles (Terrain, Monsters, Default…), as before.
  - Detailed: the names of the biomes, monster types and items.
- The tooltip of a monster type lists the families around you one per line, each with its sign. Click a type and
  its families show up on the line below, as signs of the same size.
- Fix: trolls are no longer a family around you in Darkshore, where the only trolls are allies of the Horde.
- A gray padlock next to the resize grip locks or unlocks the window in one click. It only shows when the mouse is
  over the window.
- A chevron at the top of the window folds or unfolds the items. Clicking the top of the window or a biome sign no
  longer does it.
- The options button of the window is a simpler gear, with a tooltip.
- The three buttons at the top of the window share the same medium gray, a little lighter on hover. When automatic
  equipment is paused, its button is dimmed.
- In the options, "Show the Monsters section" and "Show the Families section" moved under Items.

## v1.3.8 - 2026-12-04

- Creature families get their own road signs: in Equipment > Enemies, each family of the chosen monster type is
  now a sign in a row, like the monster types, with its name under the row. Hover a sign to see the family name.
- Fix: with a default equipment set, the "Default" section of the window always offers the trinkets and rings of
  the set, instead of one you had put on by hand.

## v1.3.7 - 2026-12-04

- No equipment set? When a biome item stops being useful, the piece you wore before now comes back on its own, if
  it's still in your bags. Before, it stayed on and you had to click your old piece in the "Default" section.
- Default gear has a new look: one card per specialization, with the icon and name of its equipment set and the
  trinket and ring kept next to a biome item. The card of your active specialization has a gold frame.
- A card without a set says so. Its + box, or "New set..." in the list of sets, opens the equipment manager of your
  character sheet to save what you wear as a new set, with the name and icon of your choice, and the new set is
  then picked for the specialization.
- Fix: items like Stoneslayer or Hammer of Expertise picked in the Elemental or Giant list no longer disappear from
  it after a reload.
- Fix: an item against a family, put on from the window because it's in the list of a type around you, now stays
  on as long as that type is there, instead of coming off at the next zone change.
- Fix: in Equipment, the "List: …" title no longer overlaps the row of icons when automatic equipment is paused.
- The monster sign you clicked to filter stays bright even when that type isn't around you.
- The map position is checked more carefully, so a protected value from the game can't cause an error.

## v1.3.6 - 2026-12-03

- Creature families: some items only work against one kind of creature, like Bolt's Charged Eyeball against
  dinosaurs, Cursed Murloc Eye against murlocs, Heart of Wyrmthalak against orcs, Hedgecutter against plants or
  Tidal Charm against naga. The addon now knows 43 of them, in 22 families (plants, aquatic creatures, trolls,
  ogres, gnomes, dwarves, furbolgs, wolves and worgen, swine, silithids and Qiraji, earth and fire elementals,
  golems…).
  - The tooltip of a monster sign lists the families of that type living in the zone, for example "Here:
    Dinosaurs, Silithids" on the Beast sign in Un'Goro Crater.
  - A new Families section in the window shows the ones you have that work here. Click a monster sign to only
    see the families of that type. A new option in the Monsters group shows or hides it (shown by default).
  - Their tooltip says "Strong against: Dinosaurs", in green where they live.
  - In Equipment > Enemies, each type has tabs for its families, with the items that only work against that
    family. Pick some, and with "Equip items against enemies automatically" they go on in the zones where the
    family lives, before the lists of whole types. The list of a type also offers the items of its families, for
    example Hammer of Expertise under Giant. One you put on from the window stays on as long as you're in such a
    zone.
- Verigan's Fist, Hammer of Expertise, Stoneslayer and Stoneshatter no longer count as items against every
  elemental: they only hit earth and fire elementals, golems or titan-forged harder. They leave the Enemies lists.

## v1.3.5 - 2026-12-03

- Monster types now follow you. Outdoors, their order, their dots and the share in their tooltip are about the
  monsters around you, and they change as you move: in the west of Azshara, beasts come first, near the giants of
  the east, giants do. A type with none around you is greyed out, and its tooltip still gives its share in the
  whole zone. In dungeons and raids, it's the whole instance. Automatic swaps and the Enemies lists still look at
  the whole zone, so your gear doesn't change at every step.
- Monster data refreshed from Wowhead: outdoor shares now count the monsters you meet, not the number of different
  species, which gives a truer picture (beasts first in Duskwood, demons in Moonglade). Dungeons include their
  WoW: Forever monsters: Blackmaw Hold now has its beasts and elementals, and Alcaz Prison, City of Dalaran,
  The Drowned City, The Hall of Thanes, Krol'dok Stronghold, Ruins of Lordaeron and The Shaper's Terrace have
  their monster types.
- `/biome where` also lists the monster types around you.
- With "Only the 3 most common types", the three are picked among the monsters around you.

## v1.3.4 - 2026-12-03

- Better place detection: when the zone name isn't recognised, the addon now falls back on the map you're on (for
  example in front of The Shaper's Terrace, in Un'Goro Crater). Curly apostrophes in localized names no longer get
  in the way. `/biome where` also shows the map.
- New option in the Mount list: "Not in dungeons and raids", on by default. Mount items are no longer swapped in
  automatically there, so your trinkets stay put when a fight starts. `/biome equip` still works.
- New option in Appearance: the window layer (background, low, medium, high, on top). Medium by default, as before.
- The tooltip of a monster sign now gives its share in the zone, for example "Very common (34%)", or "Only rares
  and bosses".

## v1.3.3 - 2026-12-03

- The "Default" section now follows what the window offers: for every slot where a biome, zone, water, mount or
  monster item can go, it shows your usual piece for that slot (both trinkets, or both rings). So you see at a
  glance what you wear, and it stays there after you put it back. No necklace offered, no necklace there; no ring
  offered, no ring. The section shows up as soon as it has one item.
- Mount items are no longer put on during a flight path. If you take one while mounted, what you wore before
  comes back.

## v1.3.2 - 2026-12-03

- New option in the General group: "Show messages in the chat". Turn it off to hide the "Equipped: ..." lines and
  the other notices. Errors and the replies to commands are always shown.
- Rotmender's Raiment, the cloth set from Ruins of Lordaeron: with 4 pieces, its mana restore is doubled in Haunted
  and Wasteland areas. Its five pieces now count as biome items, and their tooltip says the effect needs 4 pieces.

## v1.3.1 - 2026-12-03

- The "Default" section of the window now works for every slot, not only trinkets and rings. Put on a necklace,
  a cloak or a weapon from the window, or let the addon do it, and the piece you wore before shows up there: one
  click puts it back in its slot. Without a known previous piece, it offers the one of your equipment set. It
  works without an equipment set too.
- A two-handed weapon put on over a weapon and a shield: going back puts both back.

## v1.3.0 - 2026-12-03

- Two options under "Show monster types": show how common each type is (the dots, on by default), and show only
  the 3 most common types (off by default). With the second one, the Monsters section only lists the items against
  those 3 types.
- The Window tab of the options is sorted into groups: General, Place, Monsters and Reports on the left, Items and
  Appearance on the right.
- The window always shows the items you have that work here, picked in a list or not. The Water and Mount sections
  showed only the items of their list. The lists in the options are the items to equip automatically, and a small
  "auto" badge marks them in the window.
- Terrains has its own auto-equip checkbox, on by default, like the other lists. The button in the window pauses or
  resumes all automatic equipment, and the options say when it is paused.
- A water or mount item put on from the window comes off when you leave the water or your mount, and what you wore
  before comes back.

## v1.2.2 - 2026-12-03

- Monster types: every type of the zone is shown now, not only the main ones, from the most to the least common.
  One to three dots under each icon tell how common it is, and its tooltip says "Very common", "Common" or
  "Uncommon".
- Monster data refreshed from Wowhead WoW: Forever. Zones now include their Forever monsters, such as the
  dragonkin and demons of Duskwood, and Moonglade has its monster types.
- The Monsters section lists first the items against the most common types.
- The Enemies lists and an item put on from the Monsters section now count every type of the zone, even an
  uncommon one.

## v1.2.1 - 2026-12-03

- BiomeInfo is now called Biome Ahead, with a new signpost logo, also shown in the addon list. Nothing else
  changes: same folder, same settings, same `/biome` command.

## v1.2.0 - 2026-12-03

- Monster types: the window shows a second row of icons with the types of monsters you meet where you are. Outdoors,
  the types that make at least 15% of the hostile monsters; in dungeons, raids and battlegrounds, every type.
- New Monsters section: the items you have that deal more damage to those types, such as Seal of the Dawn, Mark of
  the Champion or Beastslayer (145 items). Click a type icon to only show the items against it, click it again to
  show them all.
- An item put on from the Monsters section stays on, whatever the lists want, as long as its monster type is
  around. When you leave, what you wore before comes back.
- New Enemies tab in the Equipment options: one list per monster type, put on when that type is around. It has
  its own auto-equip checkbox, off by default; `/biome equip` always uses it. When two lists want the same slot:
  Mount, then Water, then Zone, then Enemies, then Terrain.
- Tooltips of these items say "Strong against: Undead", in green when that type is here.
- `/biome where` also gives the monster types.
- Two options in the Window tab: show the monster types, show the Monsters section. Both are on by default.

## v1.1.1 - 2026-12-03

- The window shows the cooldown of items with a Use effect on their icons.
- Option to note the places with no known biome (off by default). `/biome unknown` shows them in a window to copy
  and paste in a comment; `/biome unknown clear` empties the list.

## v1.1.0 - 2026-12-02

- New Zone, Water and Mount lists next to the terrain lists:
  - Zone: items that only work in some zones, such as Staff of Westfall.
  - Water: put on while you swim. Swim speed and underwater breathing items, such as Azure Silk Belt or
    Deepdive Helmet.
  - Mount: put on while you ride. Mount speed items, such as Carrot on a Stick. The Desert Rose only works in
    deserts and Wintersaber Hide Lined Gloves only in Winterspring, so they are only put on there.
  - Each list has its own auto-equip checkbox: Mount is on by default, Water and Zone are off.
  - When you leave the water or your mount, what you wore before comes back.
  - When two lists want the same slot: Mount, then Water, then Zone, then Terrain.
- Water options: ignore water completely, detection delay (0 to 5 s, 1.5 s by default), and a button to restore
  the defaults.
- The window shows a Water or Mount icon next to the biomes, and one section per list: Terrain, Zone, Water,
  Mount. When nothing works where you are, it only shows the zone and its biomes.
- Options in two tabs, Window and Equipment.
- Tooltips of water and mount items say when they work, for example "Inactive here (Mount, Desert)".
- Six more biome items: Unearthed Barrier (Marsh and Swamp), Mark of Tyranny, The Lion Horn of Stormwind,
  Darkmoon Card: Heroism, Defender's Grip Stabilizer and Toy Soldier (Stronghold or City).
- The Desert Rose moves from the Desert list to the Mount list. If it was in your Desert list, it moves on its
  own.
- Fix: dungeon, raid and battleground biomes now only apply inside them. Outdoor places with the same name, such
  as the Ruins of Lordaeron above Undercity, use the biomes of their zone.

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

