# Item Level Compare for Ellesmere

A WoW Forever plugin that colors the equipped item level on your EllesmereUI character sheet. Hover over the number to compare your gear with other players of your class and level.

For example, a level 51 Paladin with **49.00** equipped sees a blue number. The class average in the included snapshot is **46.0**, so the difference is **+3.00**. The same 49.00 falls between the Paladin averages at levels 54 and 55. The character sheet always shows the original equipped value.

## Installation

1. Install or update **EllesmereUI**. For the character sheet, enable **Blizzard Skins+** and its **Show Average Item Level** setting.
2. Download the [main branch](https://github.com/dewmguy/ilvlCompareForEllesmereUI/archive/refs/heads/main.zip). Copy only `ItemLevelCompareForEllesmere` into `World of Warcraft\_forever_\Interface\AddOns\`. The folder should contain `ItemLevelCompareForEllesmere.toc` directly.
3. Restart WoW after installing the new folder. Enable **Item Level Compare for Ellesmere** in the AddOns list.
4. Open **EllesmereUI → Item Level Compare → Character Sheet**. The preview shows your equipped value, reference and difference even when sheet coloring is off.

## Settings

| Setting | Effect |
| --- | --- |
| Color Item Level | Tint the existing character-sheet number. Turning this off restores the original color and hover text. |
| Show Comparison Tooltip | Show the class reference, signed difference and data date on hover. |
| Show Equivalent Level | Include the nearby character level or range with a similar class average, where the data supports one. |
| Show Item Level | Append an item-level row to weapon and armor tooltips, independently of character-sheet coloring. EllesmereUI's own item-level tooltip setting takes priority. |

The last setting moved from [Custom Tweaks](https://github.com/dewmguy/CustomTweaksForEllesmereUI) in Custom Tweaks 1.37.3. If Custom Tweaks is enabled on first load, the plugin copies the previous preference. The addons work independently after migration. Settings are saved in `ItemLevelCompareForEllesmereDB`.

## Reading the colors

For **levels 10–59**, the comparison uses the same class at the same character level. Colors blend between the following points and stop at gray and orange.

| Difference in item levels | −6 | −3 | 0 | +3 | +6 | +9 |
| --- | --- | --- | --- | --- | --- | --- |
| Color | Gray | White | Green | Blue | Purple | Orange |

These color intervals are a visual convention. The difference measures item level only. Stats, talents, enchants and the usefulness of a piece for your role can all affect which gear you should wear.

At **level 60**, green marks the class median. Purple and orange mark the published thresholds for the top 25% and 10% respectively. Blue is halfway from the median to the top 25% threshold. White and gray remain three and six points below the reference. The tooltip shows both upper thresholds.

Below level 10, or when the client cannot supply a usable equipped value, the sheet keeps its original appearance. The equivalent-level estimate never extrapolates outside the leveling data or into level 60.

## Reference data

- **Leveling** uses the [Classic Armory Forever census](https://classicarmory.gg/forever/census?class=paladin&day=20261231) for December 31, 2026, across US and EU rulesets. The nine class curves are approximate readings of the chart rounded to tenths.
- **Level 60** uses [Classic Armory's item-level distribution](https://classicarmory.gg/forever/item-level), consulted January 1, 2027.

The plugin reads the equipped average from the game and compares it with the bundled [reference table](ItemLevelCompareForEllesmere/Reference.lua). The sample reflects characters observed by Classic Armory. Its treatment of equipment slots may differ from the client's. Benchmarks stay fixed until the table is updated. The plugin makes no network requests and collects no player records.
