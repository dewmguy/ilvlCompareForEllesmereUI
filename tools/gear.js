'use strict';

// IDs are the third return from UnitRace. The two Skyborne allegiances
// have separate quest masks even though the race has a shared name.
const races = {
    WARRIOR: [1,2,3,4,5,6,7,8,95,96], PALADIN: [1,3,5],
    HUNTER: [1,2,3,4,6,8,95,96], ROGUE: [1,2,3,4,5,7,8,95,96],
    PRIEST: [1,3,4,5,7,8], SHAMAN: [2,3,6,8,96], MAGE: [1,2,5,7,8,95],
    WARLOCK: [1,2,5,7,8], DRUID: [4,6,95,96],
};
const classBits = { WARRIOR: 1, PALADIN: 2, HUNTER: 4, ROGUE: 8, PRIEST: 16,
    SHAMAN: 64, MAGE: 128, WARLOCK: 256, DRUID: 1024 };
const slots = {
    head:[1], neck:[2], shoulder:[3], chest:[5], robe:[5], waist:[6],
    legs:[7], feet:[8], wrist:[9], hands:[10], finger:[11,12],
    trinket:[13,14], back:[15], mainhand:[16], onehand:[16], twohand:[16],
    shield:[17], holdable:[17], offhand:[17],
};
const raids = new Set(["Onyxia's Lair", "Barrow Deeps", "Hyjal Summit"]);
const crafts = new Set(['Blacksmithing', 'Tailoring', 'Leatherworking']);
const dualWield = { WARRIOR:20, ROGUE:10, HUNTER:20 };
const armorRank = {Cloth:1, Leather:2, Mail:3, Plate:4};
const quality = {common:1, uncommon:2, rare:3, epic:4};

function canWear(item, cls, skills) {
    if (item.mask && !(item.mask & classBits[cls])) return;
    if (item.classes && !item.classes.includes(cls)) return;
    const type = item.type;
    if (item.category === 'Weapon') {
        const weapon = type === 'Staves' ? 'Staff' : type.replace(/s$/, '');
        if (!skills.weapons.includes(weapon)) return;
        if (weapon === 'Polearm' || (cls === 'SHAMAN' && item.slot === 'twohand' && weapon !== 'Staff')) return 20;
        return 1;
    }
    if (type === 'Miscellaneous' && !['finger','neck','trinket','holdable'].includes(item.slot)) return;
    return skills.armor[type === 'Shields' ? 'Shield' : type];
}

// Build-time policy for obtainable PvE equipment. Use an explicit set of
// sources, never an unqualified required_level=0 or an uncapped quest item.
function catalog(data, npcs, restrictions) {
    const rows = [];
    for (const i of data) {
        if (!slots[i.slot] || !['Weapon','Armor'].includes(i.category) || !quality[i.quality]) continue;
        if (!i.obtainable || i.internal || i.unverified || i.type === 'Cosmetic' ||
            !(i.ilvl > 0 && i.ilvl <= 100) || i.reqlevel > 60 || i.binds === 'quest') continue;
        const extra = restrictions.get(i.id);
        if (extra?.required_reputation || /(?:Requires (?!Level\b)|Races: |Honor Rank|Reputation: )/i.test(i.text)) continue;
        const item = {
            id:i.id, name:i.name, ilvl:i.ilvl, type:i.type, category:i.category, slot:i.slot,
            mask: extra?.class_mask, classes:i.text.match(/Classes:\s*([^/]+)/)?.[1].trim().toUpperCase().split(/,\s*/),
            // Prefer the heavier armor and better quality only to break an item-level tie.
            tie:(armorRank[i.type] || 0) * 10 + quality[i.quality],
        };
        function add(source, level, quest) {
            if (level > 0 && level <= 60) rows.push({...item, source, level, quest});
        }
        const ids = kind => [...i.source_ids.matchAll(new RegExp(kind + ':(\\d+)', 'g'))].map(m => +m[1]);
        if (i.source.includes('quest') && i.ilvl <= 65) {
            for (const qid of ids('quest')) add('Quest #' + qid, Math.max(1, i.reqlevel), qid);
        }
        if (!i.reqlevel) continue;
        // Max-level raid drops only. Don't infer availability from an old
        // raid's item records, or use these to fill holes in leveling sets.
        if (raids.has(i.instance)) {
            if (i.boss && i.source.includes('drop') && i.reqlevel === 60) add(i.boss, 60);
            continue;
        }
        if (i.ilvl > i.reqlevel + 7 || i.ilvl > 65) continue;
        if (i.source.includes('crafted') && crafts.has(i.profession) && i.binds === 'equip' &&
            !/^(?:Flarecore|Fiery Chain|Onyxia Scale|Dark Iron|Sandstalker|Spitfire|Runed Stygian|Darkrune)/.test(i.name)) {
            add(i.profession, i.reqlevel);
        }
        if (!i.source.includes('drop')) continue;
        if (i.instance && i.boss) {
            const boss = ids('drop').map(id=>npcs.get(id)).find(n=>n?.name === i.boss && n.level > 0);
            // Keep normal-group encounters within two levels. Level 60
            // characters can tackle the full endgame dungeon roster.
            if (boss) add(i.boss, Math.max(i.reqlevel, Math.min(60, boss.level - 2)));
        } else if (!i.instance && i.binds === 'equip' && quality[i.quality] <= 2) {
            // Widely traded greens, avoiding ultra-rare twink and event drops.
            const mobs = ids('drop').map(id=>npcs.get(id)).filter(n=>n && !n.internal &&
                n.level > 0 && n.level <= i.reqlevel + 2 && n.zone && !raids.has(n.zone));
            if (mobs.length >= 3) add('World drop', i.reqlevel);
        }
    }
    return rows;
}

function candidates(rows, cls, race, skills, questGate) {
    const choices = Array.from({length:18}, () => []);
    for (const row of rows) {
        const wear = canWear(row, cls, skills);
        if (!wear) continue;
        let level = Math.max(wear, row.level);
        let groups = [];
        if (row.quest) {
            const gate = questGate(row.quest, cls, race);
            if (!gate || row.ilvl > gate.level + 7) continue;
            level = Math.max(level, gate.level);
            groups = ['quest:' + row.quest, ...gate.groups];
        }
        const option = {...row, level, groups};
        for (const slot of slots[row.slot]) {
            if (row.slot === 'offhand' && !dualWield[cls]) continue;
            choices[slot].push(row.slot === 'offhand' ?
                {...option, level:Math.max(level,dualWield[cls])} : option);
        }
        if (row.slot === 'onehand' && dualWield[cls]) {
            choices[17].push({...option, level:Math.max(level,dualWield[cls])});
        }
    }
    for (const list of choices) list.sort((a,b)=> b.ilvl-a.ilvl || b.tie-a.tie ||
        a.groups.length-b.groups.length || a.id-b.id || (a.quest||0)-(b.quest||0));
    return choices;
}

module.exports = { races, catalog, candidates };
