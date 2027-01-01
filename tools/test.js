'use strict';

const assert = require('node:assert/strict');
const { solve } = require('./solve');
const { catalog, candidates } = require('./gear');
const choices = () => Array.from({length:18}, () => []);
const piece = (id,ilvl,slot,groups=[],level=1) => ({id,ilvl,slot,groups,level});

const q = choices();
// Taking the highest chest would consume the only eligible necklace.
q[5] = [piece(1,57,'chest',['quest:717']),piece(2,56,'chest')];
q[2] = [piece(3,57,'neck',['quest:717'])];
assert.equal(solve(q,51).total,113);
q[11] = q[12] = [piece(4,56,'finger'),piece(5,55,'finger')];
q[13] = q[14] = [piece(6,54,'trinket')];
assert.equal(solve(q,51).total,113+111+54);
q[16] = [piece(7,57,'onehand'),piece(8,56,'twohand')];
q[17] = [piece(9,58,'shield',[],52),piece(10,51,'shield')];
assert.equal(solve(q,51).total,113+111+54+112);
assert.equal(solve(q,52).total,113+111+54+115);

// Compare the pruned search with an independent exhaustive enumeration.
// Include competing quest branches, unavailable rewards, empties and
// weapon configurations where the best choice depends on another slot.
let seed = 23;
function random(n) {
    seed = (1664525 * seed + 1013904223) >>> 0;
    return seed % n;
}
for (let trial=0; trial<120; trial++) {
    const lists = choices();
    for (const slot of [1,5,11,16,17]) {
        for (let j=0; j<3; ++j) {
            const type = slot === 16 && random(3) === 1 ? 'twohand' : 'normal';
            const groups = random(3) ? ['choice' + random(4)] : [];
            lists[slot].push(piece(slot * 10 + j, 1 + random(9), type, groups, 10 + random(4)));
        }
        lists[slot].sort((a,b) => b.ilvl - a.ilvl);
    }
    lists[12] = lists[11];
    const pool = [1,5,11,12,16,17].map(s=>[null,...lists[s].filter(i=>i.level<=12)]);
    function exhaustive(n,used) {
        if (n === pool.length) return 0;
        let total = 0;
        for (const option of pool[n]) {
            if (!option) {
                total = Math.max(total,exhaustive(n+1,used));
                continue;
            }
            const keys = [option.id,...option.groups];
            if (keys.some(k=>used.includes(k))) continue;
            const width = option.slot === 'twohand' ? 2 : 1;
            total = Math.max(total, option.ilvl * width + exhaustive(n+width,used.concat(keys)));
        }
        return total;
    }
    assert.equal(solve(lists,12).total,exhaustive(0,[]));
}

const item = {id:1,name:'Fixture',obtainable:1,category:'Armor',quality:'rare',
    ilvl:56,reqlevel:51,type:'Plate',text:'',slot:'head',binds:'equip',
    source:'crafted',profession:'Blacksmithing',source_ids:'crafted:1'};
const pick = changes => catalog([{...item,...changes}],new Map(),new Map());
assert.equal(pick({})[0].level,51);
for (const changes of [{obtainable:0},{internal:1},{text:'Requires Engineering (250)'},
    {reqlevel:1},{binds:'pickup'},{slot:'tabard'},{source:'vendor'}]) {
    assert.equal(pick(changes).length,0);
}
assert.equal(candidates(pick({}), 'MAGE', 1, {armor:{Cloth:1}})[1].length,0);
assert.equal(candidates(pick({text:'Classes: Warrior'}), 'PALADIN', 1, {armor:{Plate:40}})[1].length,0);
console.log('Source checks and 120 exhaustive set comparisons passed.');
