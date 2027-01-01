'use strict';

const layout = [1,2,3,5,6,7,8,9,10,11,12,13,14,15,16,17];

// Maximize a complete set. A slot's most valuable item may consume a quest
// choice that's worth more in another slot. Search in descending item level
// and prune branches that cannot improve on a complete set already found.
function options(list, slot, level) {
    // Rings, trinkets and weapons can compete for two slots. After
    // two distinct unrestricted options, none lower can improve the set.
    const limit = [11,12,13,14,16,17].includes(slot) ? 2 : 1;
    const free = new Set(), result = [];
    let freeTwo = false;
    for (const item of list) {
        if (item.level > level) continue;
        if (item.slot === 'twohand') {
            if (freeTwo) continue;
            if (!item.groups.length) freeTwo = true;
        } else {
            if (free.size >= limit) continue;
            if (!item.groups.length) free.add(item.id);
        }
        result.push(item);
    }
    return result;
}

function solve(choices, level) {
    const lists = layout.map(id => options(choices[id], id, level));
    const last = lists.length - 1;
    const remaining = Array(lists.length + 1).fill(0);
    for (let j = last; j >= 0; --j) {
        remaining[j] = (lists[j][0]?.ilvl || 0) + remaining[j + 1];
        if (j === last - 1) {
            const two = lists[j].find(i => i.slot === 'twohand');
            remaining[j] = Math.max(remaining[j], (two?.ilvl || 0) * 2);
        }
    }
    const used = new Set(), current = [];
    let best = -1, result;
    function search(pos, score) {
        if (score + remaining[pos] <= best) return;
        if (pos > last) {
            result = current.slice();
            best = score;
            return;
        }
        for (const piece of lists[pos]) {
            const two = piece.slot === 'twohand';
            const next = pos + (two ? 2 : 1);
            const value = score + piece.ilvl * (two ? 2 : 1);
            if (value + remaining[next] <= best) {
                // At main hand the next option may cover BOTH hands.
                if (pos !== last - 1) break;
                continue;
            }
            if (used.has(piece.id) || piece.groups.some(g => used.has(g))) continue;
            used.add(piece.id);
            for (const group of piece.groups) used.add(group);
            current[pos] = piece;
            if (two) current[pos + 1] = piece;
            search(next, value);
            used.delete(piece.id);
            for (const group of piece.groups) used.delete(group);
            if (score + remaining[pos] <= best) return;
        }
        current[pos] = null;
        search(pos + 1, score);
    }
    search(0, 0);
    return {set:result, total:best};
}

module.exports = {layout,solve};
