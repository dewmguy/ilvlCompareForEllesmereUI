# Rebuilding the equipment sets

These scripts run offline with Node.js 20 or newer. They have no third-party package dependencies and never run in WoW. The inputs are read as data. The only generated file is `ItemLevelCompareForEllesmere/Reference.lua`.

1. Create a temporary input directory outside the repository.
2. Save the following downloads there with the indicated names. Download both catalogs for the same game build.
3. Provide the path to the unpacked [QuestieDB](https://github.com/Questie/QuestieDB) addon containing `QuestieDB_Forever.toc`. The loader was tested with 1.1.20 and expects the baked Forever quest fields. Recheck the schema after upstream changes.
4. From the repository root run the commands below. Inspect the resulting diff, including the cap sets, before publishing.

| Filename | Input |
| --- | --- |
| everlook.json | [EverlookDB items](https://everlookdb.com/downloads/items.json) |
| npcs.json | [EverlookDB NPCs](https://everlookdb.com/downloads/npcs.json) |
| meta.json | [Forever KB metadata](https://gblaku.github.io/wow-forever-kb/api/meta.json) |
| items.json | [Supplementary item restrictions](https://gblaku.github.io/wow-forever-kb/api/items.json) |
| quests.json | [Quest eligibility](https://gblaku.github.io/wow-forever-kb/api/quests.json) |
| proficiency.json | [Class proficiencies](https://gblaku.github.io/wow-forever-kb/api/proficiency.json) |

```sh
node tools/test.js
node tools/build.js /path/to/inputs /path/to/QuestieDB
```

An optional third argument to the build command writes to a different file. These feeds change over time. The date in the UI comes from the metadata file. The 1.1.0 data build used 56 class and race combinations, each at 51 character levels. The selected pieces and sets are deduplicated before writing the Lua tables.

## Selection rules

- [gear.js](gear.js) filters the catalog. Ordinary sources use an item-level limit of 65. Tradeable Blacksmithing, Tailoring and Leatherworking items, common or uncommon world drops and dungeon drops are capped at seven item levels above their equip requirement. World drops need at least three qualifying NPC records. Dungeon drops need a named boss with a known level. At 60 the allowlist also accepts current raid boss drops with a level-60 equip requirement.
- [quest-gates.js](quest-gates.js) reads only the required quest fields. The build requires a known quest route. It uses the maximum rated and required level of the selected chain, handles grouped and alternate prerequisites and carries recorded exclusion keys forward. A conservative choice of one prerequisite route can lower the estimate. A reward can be at most seven item levels above that route's level.
- [solve.js](solve.js) maximizes the sum of item levels across the counted slots. It prunes alternatives that cannot beat the current set. When several sets tie, it prefers heavier armor and then quality for individual pieces, followed by deterministic ordering. No score weights are applied to the sum.
- [test.js](test.js) checks the solver against an exhaustive search on generated examples and checks representative filters. The builder also checks every generated set for slot eligibility, level requirements, repeated items, quest conflicts, arithmetic and decreasing totals. A level 51 Human Paladin must reach the independently assembled 849-point example across 16 slots.

For class and race coverage see Blizzard's [Forever overview](https://worldofwarcraft.blizzard.com/en-us/news/24315643) and [Skyborne introduction](https://worldofwarcraft.blizzard.com/en-us/news/24302071). Data credits are in the [project README](../README.md#data-and-maintenance).
