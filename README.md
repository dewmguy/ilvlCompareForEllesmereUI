# Item Level Compare for Ellesmere

A WoW Forever plugin that colors the equipped item level on your EllesmereUI character sheet. Hover over the number to compare your gear with the **average for your class and level** and the **estimated equipment ceiling** for your level, class and race. The number itself comes directly from the game.

For example, a level 51 Human Paladin wearing **49.00** is **3.00 ilvl above** the class average of 46.0 and **6.75 ilvl below** the estimated ceiling of 55.75. Open **Ceiling Gear** to inspect the items behind the estimate.

## Installation

1. Install or update **EllesmereUI**. For the character sheet, enable **Blizzard Skins+** and its **Show Average Item Level** setting.
2. Download the [main branch](https://github.com/dewmguy/ilvlCompareForEllesmereUI/archive/refs/heads/main.zip). Copy only `ItemLevelCompareForEllesmere` into `World of Warcraft\_forever_\Interface\AddOns\`. The folder should contain `ItemLevelCompareForEllesmere.toc` directly.
3. Restart WoW for a new installation. Enable **Item Level Compare for Ellesmere** in the AddOns list. Use `/reload` after updating the existing addon.
4. Open **EllesmereUI → Item Level Compare → Character Sheet**. The **Character Sheet** tab shows a live preview and the **Ceiling Gear** tab lists the reference set with item levels and sources.

## Settings

| Setting | Effect |
| --- | --- |
| Color Item Level | Tint the existing number. Turning this off restores the native color and hover text. |
| Show Comparison Tooltip | Show the references and your difference from each one on hover. |
| Show Class Average | Use the same-level class average as the green reference and show it in the tooltip and preview. Enabled by default. Turn it off to restore the ceiling-only view. |
| Show Item Level | Add an item-level row to weapon and armor tooltips independently of the sheet. EllesmereUI's own item-level row takes priority. |

The item tooltip preference is imported once from [Custom Tweaks](https://github.com/dewmguy/CustomTweaksForEllesmereUI) when available. Both addons work independently. Settings are stored in `ItemLevelCompareForEllesmereDB`.

## Reading the color

Green marks the observed class average. Orange marks the estimated ceiling. The color blends smoothly through blue and purple as you close the gap. Below average it fades through white toward gray.

| Gray | White | Green | Blue | Purple | Orange |
| --- | --- | --- | --- | --- | --- |
| 60% of average or less | 80% of average | Class average | One third of the gap closed | Two thirds closed | Ceiling or higher |

With **Show Class Average** off, the six colors mark 50%, 65%, 80%, 90%, 95% and 100% of the ceiling. This scale also applies if a usable lower reference is unavailable.

The color thresholds are display choices. Players can exceed the estimate. The tooltip then shows how many item levels they are above the estimated level ceiling. Below level 10, or without a usable equipped value or supported reference set, the character sheet keeps its native appearance.

## How the ceiling works

The plugin includes one reference set for each supported class and race at levels 10–60. The build tool finds the highest combined item level in a filtered catalog. It considers tradeable crafts, common and uncommon world drops, quest rewards, dungeon loot and, at 60, boss drops from [the three currently included raids](https://worldofwarcraft.blizzard.com/en-us/news/24303009).

- Class and armor proficiencies, level requirements, quest prerequisites, faction and race restrictions limit eligibility where the sources provide them.
- Quest rewards wait until both the quest's rated level and its minimum level. The search takes one reward per quest and respects recorded exclusive branches. It can choose a lower item in one slot to unlock a better total across several slots.
- Rings, trinkets and one-handed weapons use distinct items. The calculation counts 16 slots, scores missing pieces as zero and counts a two-handed weapon twice. It excludes the shirt, tabard and ranged or relic slot. This model reproduces the two tested character-sheet examples. Other weapon configurations may differ in the client.
- The leveling rules aim to keep out exceptional twink gear. For example, a dungeon boss can be at most two levels above the player until level 60. Vendor-only gear, profession-locked crafts, ranked PvP, special events and known reputation requirements are excluded.

The result estimates item level, regardless of stats or role. The model assumes access to other crafters, groups and trading, and at level 60 to raids. It cannot see past quest choices, individual unlocks, the cost of acquiring a piece or every restriction in the game. Incomplete source data can make the estimate too high or too low.

## Data and maintenance

The [class averages](ItemLevelCompareForEllesmere/ClassAverages.lua) come from the [Classic Armory Forever census](https://classicarmory.gg/forever/census?class=paladin&day=20261231) for December 31, 2026. They are approximate chart readings rounded to tenths for levels 10–60, combining US and EU players across factions and rulesets. The average represents the characters in that census. It is a comparison point, so your gear can fall below it. The addon does not refresh these values online.

The [bundled reference](ItemLevelCompareForEllesmere/Reference.lua) is a January 1, 2027 snapshot for Forever build 1.60.1.71619. The addon runs entirely offline and does not need QuestieDB, Custom Tweaks or a player census. Item links and icons use the game client.

The [offline generator and tests](tools/README.md) document how to rebuild the tables and the precise filters. Equipment and NPC facts were selected from [EverlookDB](https://everlookdb.com/data.html) and [WoW Forever KB](https://github.com/gBlaku/wow-forever-kb). Quest restrictions use [QuestieDB](https://github.com/Questie/QuestieDB). Game content belongs to Blizzard Entertainment.

Data credits include [ForeverDB.net](https://foreverdb.net), its players, [EG Link by Efficient Games](https://efficient.games) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), and [CMaNGOS classic-db](https://github.com/cmangos/classic-db). See [EverlookDB's credits and licenses](https://everlookdb.com/credits.html) for the underlying data sources. The generator filters, combines and summarizes the inputs into equipment sets.
