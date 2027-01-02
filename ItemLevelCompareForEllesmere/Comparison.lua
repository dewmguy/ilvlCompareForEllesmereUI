local _, ns = ...

-- One fixed denominator, including empty slots. Both weapon slots refer
-- to the same entry for a two-handed weapon.
local slots = {1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17}
local raceIDs = {
    Human = 1, Orc = 2, Dwarf = 3, NightElf = 4, Scourge = 5,
    Tauren = 6, Gnome = 7, Troll = 8,
}

-- The original ceiling-only color stops remain available when the class
-- average is turned off, missing or unsuitable as a lower reference.
local colors = {
    { 0.62, 0.62, 0.62 },
    { 1.00, 1.00, 1.00 },
    { 0.12, 1.00, 0.00 },
    { 0.00, 0.44, 0.87 },
    { 0.64, 0.21, 0.93 },
    { 1.00, 0.50, 0.00 },
}
local ceilingStops = { 0.50, 0.65, 0.80, 0.90, 0.95, 1.00 }
local averageStops = { 0.60, 0.80, 1.00 }
local upperStops = { 0, 1/3, 2/3, 1 }

local function Blend(fraction, stops, offset)
    local i = 1
    while i < #stops - 1 and fraction > stops[i + 1] do i = i + 1 end
    local a, b = colors[i + offset], colors[i + offset + 1]
    local weight = math.max(0, math.min(1, (fraction - stops[i]) / (stops[i + 1] - stops[i])))
    return a[1] + weight * (b[1] - a[1]),
           a[2] + weight * (b[2] - a[2]),
           a[3] + weight * (b[3] - a[3])
end

local function Tint(shown, ceiling, baseline)
    if not baseline or baseline >= ceiling then
        return Blend(shown / ceiling, ceilingStops, 0)
    elseif shown < baseline then
        return Blend(shown / baseline, averageStops, 0)
    end
    -- Progress from green at the observed average to orange at the
    -- estimated ceiling. Preserve the actual signed gaps outside this range.
    return Blend((shown - baseline) / (ceiling - baseline), upperStops, 2)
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
    local curve = ns.ClassAverages and ns.ClassAverages[class]
    local average = curve and curve[level - 9]
    local baseline
    if type(average) == "number" and average > 0 and ns.Get("showClassAverage") then
        baseline = Hundredths(average)
        result.average = average
        result.averageDelta = (shown - baseline) / 100
    end
    result.r, result.g, result.b = Tint(shown, ceiling, baseline)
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
    local lines = {
        string.format("Equipped Item Level   %s%.2f|r", tint, result.equipped),
        string.format("Level %d %s", result.level, result.className),
    }
    if result.average then
        local difference = result.averageDelta
        local comparison = difference == 0 and "At class average" or
            string.format("%.2f ilvl %s class average", math.abs(difference),
                difference < 0 and "below" or "above")
        lines[#lines + 1] = string.format("Class average   %.1f", result.average)
        lines[#lines + 1] = tint .. comparison .. "|r"
    end
    lines[#lines + 1] = string.format("Estimated ceiling   %.2f", result.reference)
    lines[#lines + 1] = tint .. gap .. "|r"
    return table.concat(lines, "\n")
end
