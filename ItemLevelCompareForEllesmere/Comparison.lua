local _, ns = ...

-- The cutoffs below are a display convention. Only the level-60 upper
-- cutoffs come from an observed distribution.
local levelingStops = { -6, -3, 0, 3, 6, 9 }
local colors = {
    { 0.62, 0.62, 0.62 }, -- gray
    { 1.00, 1.00, 1.00 }, -- white
    { 0.12, 1.00, 0.00 }, -- green
    { 0.00, 0.44, 0.87 }, -- blue
    { 0.64, 0.21, 0.93 }, -- purple
    { 1.00, 0.50, 0.00 }, -- orange
}

local function Tint(delta, cap)
    local stops = levelingStops
    if cap then
        local upper = cap[2] - cap[1]
        stops = { -6, -3, 0, upper / 2, upper, cap[3] - cap[1] }
    end
    local i = 1
    while i < #stops - 1 and delta > stops[i + 1] do i = i + 1 end
    local weight = math.max(0, math.min(1, (delta - stops[i]) / (stops[i + 1] - stops[i])))
    local a, b = colors[i], colors[i + 1]
    return a[1] + weight * (b[1] - a[1]),
           a[2] + weight * (b[2] - a[2]),
           a[3] + weight * (b[3] - a[3])
end

-- Adjacent levels occasionally tie or reverse. Use a real pair of
-- neighboring averages, preferring the one nearest the player's level.
-- Never bridge the gap between leveling and endgame gear.
local function EquivalentLevel(curve, equipped, level)
    local best, text, distance
    for i, low in ipairs(curve) do
        local high = curve[i + 1]
        local candidate, description
        if equipped == low then
            candidate = i + 9
            description = tostring(candidate)
        elseif high and low < equipped and equipped < high then
            candidate = i + 9 + (equipped - low) / (high - low)
            description = string.format("%d–%d", i + 9, i + 10)
        end
        if candidate then
            local gap = math.abs(level - candidate)
            if not distance or gap < distance then
                best, text, distance = candidate, description, gap
            end
        end
    end
    return best, text
end

local function Label(delta, cap)
    if cap then
        if delta >= cap[3] - cap[1] then return "At or above top 10% cutoff" end
        if delta >= cap[2] - cap[1] then return "At or above top 25% cutoff" end
        if delta > 0 then return "Above median" end
        if delta < 0 then return "Below median" end
        return "At median"
    end
    if delta > 0 then return "Above average" end
    if delta < 0 then return "Below average" end
    return "At average"
end

local function Secret(v)
    return issecretvalue and issecretvalue(v)
end

function ns.Compare(level, class, equipped, className)
    if Secret(level) or Secret(class) or Secret(equipped) or Secret(className) then return end
    if type(level) ~= "number" or type(class) ~= "string" or type(equipped) ~= "number"
        or not (equipped > 0 and equipped < math.huge) then return end

    local curve = ns.ClassAverages[class]
    if not curve then return end
    local cap = level == 60 and ns.LevelCap[class]
    local reference = cap and cap[1] or curve[level - 9]
    if not reference then return end

    -- Match the two decimals the native sheet shows, including the sign
    -- of tiny differences that would otherwise render as -0.00.
    local shown = math.floor(equipped * 100 + 0.5)
    local delta = (shown - math.floor(reference * 100 + 0.5)) / 100
    local result = {
        level = level, class = class, className = className or class,
        equipped = equipped, reference = reference, delta = delta,
        referenceKind = cap and "median" or "average",
        label = Label(delta, cap),
    }
    result.r, result.g, result.b = Tint(delta, cap)
    if cap then
        result.top25, result.top10 = cap[2], cap[3]
    else
        result.equivalent, result.equivalentText = EquivalentLevel(curve, shown / 100, level)
    end
    return result
end

function ns.CurrentComparison()
    if not GetAverageItemLevel then return end
    local _, equipped = GetAverageItemLevel()
    local name, class = UnitClass("player")
    return ns.Compare(UnitLevel("player"), class, equipped, name)
end

function ns.TooltipLines(result)
    local function Byte(value) return math.floor(value * 255 + 0.5) end
    local tint = string.format("|cff%02x%02x%02x", Byte(result.r), Byte(result.g), Byte(result.b))
    local lines = {
        string.format("Equipped Item Level   %s%.2f|r", tint, result.equipped),
        string.format("Level %d %s %s   %.1f", result.level, result.className, result.referenceKind, result.reference),
        string.format("%s%+.2f   %s|r", tint, result.delta, result.label),
    }
    if result.top25 then
        lines[#lines + 1] = string.format("Top 25%%   %d     Top 10%%   %d", result.top25, result.top10)
    elseif ns.Get("showEquivalentLevel") and result.equivalentText and result.delta ~= 0 then
        lines[#lines + 1] = "Typical for a level " .. result.equivalentText .. " " .. result.className
    end
    local date = result.top25 and ns.CapDataDate or ns.DataDate
    lines[#lines + 1] = "|cffaaaaaaClassic Armory   •   " .. date .. "|r"
    return table.concat(lines, "\n")
end
