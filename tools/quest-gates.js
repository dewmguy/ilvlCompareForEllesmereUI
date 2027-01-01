'use strict';

// Build time only. Read the baked Forever metadata, never load addon Lua.
// Positions and masks follow QuestieDB's src/meta/questMeta.lua and
// src/corrections/enum/{expansions,quests}.lua (tested with 1.1.20).
const fs = require('node:fs');
const path = require('node:path');

const classBits = { WARRIOR: 1, PALADIN: 2, HUNTER: 4, ROGUE: 8, PRIEST: 16,
    SHAMAN: 64, MAGE: 128, WARLOCK: 256, DRUID: 1024 };
const raceIDs = { HUMAN: 1, ORC: 2, DWARF: 3, NIGHTELF: 4, SCOURGE: 5, UNDEAD: 5,
    TAUREN: 6, GNOME: 7, TROLL: 8, SKYBORNEALLIANCE: 95, SKYBORNEHORDE: 96 };
const alliance = new Set([1, 3, 4, 7, 95]);
const classSorts = new Map([[-81, 'WARRIOR'], [-141, 'PALADIN'], [-261, 'HUNTER'],
    [-162, 'ROGUE'], [-262, 'PRIEST'], [-82, 'SHAMAN'], [-161, 'MAGE'],
    [-61, 'WARLOCK'], [-263, 'DRUID']]);
// Positive IDs are battlegrounds and raids. Only regular class quests are
// accepted from negative sort IDs, excluding special events and professions.
const blockedZones = new Set([2597, 3277, 3358, 2717, 2159, 1977, 2677, 3428, 3429, 3456]);
// Some raid turn-ins are filed under cities, without the raid flag. These
// chains start with items from Onyxia, Majordomo, Nefarian or Hakkar.
const raidStarts = new Set([7490, 7495, 7632, 7781, 7783, 8183]);

// Definite-length CBOR subset used by the selected QuestieDB fields.
function unpack(base64) {
    const data = Buffer.from(base64, 'base64');
    let offset = 0;
    function read() {
        const head = data.readUInt8(offset++);
        const type = head >> 5, arg = head & 31;
        if (head === 246) return null;
        if (arg > 27 || type > 5) throw Error('Unexpected QuestieDB encoding');
        const bytes = arg < 24 ? 0 : 2 ** (arg - 24);
        const n = !bytes ? arg : bytes === 8 ? Number(data.readBigUInt64BE(offset))
            : data.readUIntBE(offset, bytes);
        offset += bytes;
        if (!Number.isSafeInteger(n)) throw Error('QuestieDB integer exceeds safe range');
        if (type === 0) return n;
        if (type === 1) return -1 - n;
        if (n > data.length - offset) throw Error('Truncated QuestieDB data');
        if (type < 4) {
            offset += n;
            return data.toString('utf8', offset - n, offset);
        }
        if (type === 4) return Array.from({ length: n }, read);
        const map = Object.create(null);
        for (let i = 0; i < n; i++) map[read()] = read();
        return map;
    }
    const value = read();
    if (offset !== data.length) throw Error('Trailing QuestieDB data');
    return value;
}

function readQuests(root) {
    const toc = fs.readFileSync(path.join(root, 'QuestieDB_Forever.toc'), 'utf8');
    const quests = new Map();
    for (const [, key, field, raw] of toc.matchAll(/^## X-Quest-(\d+)-(S|10|12|13|16|18|19|20|35): (\S+)/gm)) {
        const id = Number(key), q = quests.get(id) || { conflicts: new Set() };
        const value = unpack(raw);
        if (field === 'S') {
            // Dense arrays use 1-based positions in Lua.
            if (Array.isArray(value)) value.forEach((v, i) => { q[i + 1] = v; });
            else Object.assign(q, value);
        } else if (field === '10') {
            // Reputation can be a completion objective instead of a pickup
            // gate (e.g. Cenarion Circle's Veteran's Battlegear).
            q.needsReputation = Boolean(value[Array.isArray(value) ? 3 : 4]);
        } else q[field] = value;
        quests.set(id, q);
    }
    if (!quests.size) throw Error('Missing baked QuestieDB Forever quest metadata');
    // Some exclusions are only recorded on one side of the pair.
    for (const [id, q] of quests) {
        for (const other of q[16] || []) {
            const key = 'qx:' + Math.min(id, other) + ':' + Math.max(id, other);
            q.conflicts.add(key);
            quests.get(other)?.conflicts.add(key);
        }
    }
    return quests;
}

// Each result covers a single practical route through the quest chain. The
// caller also treats rewards from one quest as a single choice. Retaining
// exclusion keys from prerequisites is conservative for shared branches.
module.exports = function questGates(root, publicQuests) {
    const quests = readQuests(root);
    const source = new Map(publicQuests.map(q => [q.id, q]));
    const memo = new Map();

    function visit(id, cls, race, bit) {
        const key = cls + ':' + race + ':' + id;
        if (memo.has(key)) return memo.get(key);
        memo.set(key, null); // Fail closed on cycles and incomplete routes.
        const q = quests.get(id), publicQ = source.get(id);
        if (!q || !(q[4] > 0 && q[5] > 0)) return null;
        // Skyborne race IDs 95 and 96 occupy mask bits 32 and 33.
        if (q[6] && Math.floor(q[6] / bit) % 2 === 0) return null;
        if (q[7] && !(q[7] & classBits[cls])) return null;
        if (q[17] < 0 && classSorts.get(q[17]) !== cls) return null;
        if (raidStarts.has(id) || blockedZones.has(q[17]) || (q[23] & (64 | 4096 | 32768 | 65536))) return null;
        // Professions, reputation, learned spells, rank or time-limited access.
        if (q.needsReputation || q[18] || q[19] || q[20] || q[30] || q[31] || q[32] || q[35]) return null;
        if (publicQ) {
            const faction = alliance.has(race) ? 'Alliance' : 'Horde';
            if (publicQ.faction && publicQ.faction !== 'Both' && publicQ.faction !== faction) return null;
            if (publicQ.classes && !publicQ.classes.toUpperCase().split(/,\s*/).includes(cls)) return null;
        }
        let level = Math.max(q[4], q[5], publicQ?.required_level || 0, publicQ?.quest_level || 0);
        if (level > 60) return null;
        const groups = new Set(q.conflicts);
        function include(route) {
            level = Math.max(level, route.level);
            for (const group of route.groups) groups.add(group);
        }
        // All grouped prerequisites, active parent and starting quest.
        for (const parent of [...(q[12] || []), q[25], q[34]]) {
            if (parent == null) continue;
            const route = visit(parent, cls, race, bit);
            if (!route) return null;
            include(route);
        }
        if (q[13]?.length) {
            const choices = q[13].map(parent => visit(parent, cls, race, bit)).filter(Boolean);
            if (!choices.length) return null;
            include(choices.sort((a, b) => a.level - b.level || a.groups.length - b.groups.length)[0]);
        }
        const result = { level, groups: [...groups].sort() };
        memo.set(key, result);
        return result;
    }

    return (id, classToken, raceToken) => {
        const cls = String(classToken).toUpperCase();
        const race = Number(raceToken) || raceIDs[String(raceToken).toUpperCase().replaceAll('_', '')];
        if (!classBits[cls] || !Object.values(raceIDs).includes(race)) return null;
        if (!source.has(Number(id))) return null;
        const bit = 2 ** (race >= 95 ? race - 63 : race - 1);
        return visit(Number(id), cls, race, bit);
    };
};
