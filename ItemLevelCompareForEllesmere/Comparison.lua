local _, ns = ...

-- One fixed denominator, including empty slots. Both weapon slots refer
-- to the same entry for a two-handed weapon.
local slots = {1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17}
local raceIDs = {
    Human = 1, Orc = 2, Dwarf = 3, NightElf = 4, Scourge = 5,
    Tauren = 6, Gnome = 7, Troll = 8,
}

-- The colors are visual guideposts for the fraction of the ceiling
-- reached. They do not change what the item-level number measures.
local colors = {
    { 0.50, 0.62, 0.62, 0.62 },
    { 0.65, 1.00, 1.00, 1.00 },
    { 0.80, 0.12, 1.00, 0.00 },
    { 0.90, 0.00, 0.44, 0.87 },
    { 0.95, 0.64, 0.21, 0.93 },
    { 1.00, 1.00, 0.50, 0.00 },
}

local function Tint(fraction)
    local i = 1
    while i < #colors - 1 and fraction > colors[i + 1][1] do i = i + 1 end
    local a, b = colors[i], colors[i + 1]
    local weight = math.max(0, math.min(1, (fraction - a[1]) / (b[1] - a[1])))
    return a[2] + weight * (b[2] - a[2]),
           a[3] + weight * (b[3] - a[3]),
           a[4] + weight * (b[4] - a[4])
end

local function Secret(value)
    return issecretvalue and issecretvalue(value)
end

-- Only materialize the current set. No bag scans, inspection requests,
-- inventory cache or character data are required to reproduce the ceiling.
local cached
local function Lookup(level, class, race)
    local byRace = ns.ByClass[class]
    local levels = byRace and byRace[race]
    local index = levels and levels[level - 9]
    if not index then return end
    if cached and index == cached.index then return cached end
    local set = ns.Sets[index]
    if not set or #set ~= #slots then return end
    local total, ids, details = 0, {}, {}
    for n, slot in ipairs(slots) do
        if set[n] ~= 0 then
            local item = ns.Pieces[set[n]]
            if not item then return end
            ids[slot], details[slot] = item.id, item
            total = total + item.level
        end
    end
    if total <= 0 then return end
    cached = { index = index, items = ids, details = details, reference = total / #slots }
    return cached
end

-- The native sheet formats both values to two decimals. Compare those
-- same displayed values so exact ties never produce a signed zero.
local function Hundredths(n)
    return math.floor(tonumber(string.format("%.2f", n)) * 100 + 0.5)
end

function ns.Compare(level, class, equipped, race, className)
    if Secret(level) or Secret(class) or Secret(equipped) or Secret(race) or Secret(className) then return end
    if type(level) ~= "number" or type(class) ~= "string" or type(race) ~= "number"
        or type(equipped) ~= "number" or not (equipped > 0 and equipped < math.huge) then return end
    local set = Lookup(level, class, race)
    if not set then return end

    local ceiling, shown = Hundredths(set.reference), Hundredths(equipped)
    local delta = (shown - ceiling) / 100
    local result = {
        level = level, class = class, race = race, className = className or class,
        equipped = equipped, reference = set.reference, delta = delta,
        items = set.items, details = set.details,
        label = delta > 0 and "Above estimate" or delta < 0 and "Below ceiling" or "At ceiling",
    }
    result.r, result.g, result.b = Tint(shown / ceiling)
    return result
end

function ns.CurrentComparison()
    if not (GetAverageItemLevel and UnitRace) then return end
    local _, equipped = GetAverageItemLevel()
    local name, class = UnitClass("player")
    local _, token, race = UnitRace("player")
    if Secret(token) or Secret(race) then return end
    return ns.Compare(UnitLevel("player"), class, equipped, race or raceIDs[token], name)
end

function ns.TooltipLines(result)
    local function Byte(value) return math.floor(value * 255 + 0.5) end
    local tint = string.format("|cff%02x%02x%02x", Byte(result.r), Byte(result.g), Byte(result.b))
    local gap = result.delta == 0 and "At estimated level ceiling" or
        string.format("%.2f ilvl %s estimated level ceiling", math.abs(result.delta),
            result.delta < 0 and "below" or "above")
    return table.concat({
        string.format("Equipped Item Level   %s%.2f|r", tint, result.equipped),
        string.format("Level %d %s", result.level, result.className),
        string.format("Estimated ceiling   %.2f", result.reference),
        tint .. gap .. "|r",
    }, "\n")
end
