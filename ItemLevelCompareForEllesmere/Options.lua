local ADDON_NAME, ns = ...
local EUI = _G.EllesmereUI
if not EUI or not EUI.IS_FOREVER or not EUI.RegisterPlugin then return end

local GEAR_PAGE = "Ceiling Gear"
local preview, gear

-- Use the same slot IDs as the benchmark. Shirt, tabard and ranged gear
-- do not contribute to the displayed Forever average.
local slots = {
    { 1, "Head" }, { 2, "Neck" }, { 3, "Shoulders" }, { 15, "Back" },
    { 5, "Chest" }, { 9, "Wrists" }, { 10, "Hands" }, { 6, "Waist" },
    { 7, "Legs" }, { 8, "Feet" }, { 11, "Ring 1" }, { 12, "Ring 2" },
    { 13, "Trinket 1" }, { 14, "Trinket 2" }, { 16, "Main hand" }, { 17, "Off hand" },
}

local function NoComparison()
    local level = UnitLevel("player")
    if not (issecretvalue and issecretvalue(level)) and type(level) == "number" and level < 10 then
        return "Equipment comparisons start at level 10."
    end
    return "No equipment comparison is available for your current gear and level."
end

local function HideItem(row)
    if GameTooltip and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
end

local function ShowItem(row)
    if not row.itemID or not GameTooltip or not GameTooltip.SetItemByID then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetItemByID(row.itemID)
    GameTooltip:Show()
end

local function RefreshGear(result)
    if not result or not result.items then
        gear.summary:SetText(NoComparison())
        gear.list:Hide()
        return
    end
    gear.summary:SetFormattedText("Level %d %s    •    Estimated ceiling %.2f    •    Gear data %s",
        result.level, result.className, result.reference, ns.DataDate)
    for index, slot in ipairs(slots) do
        local row = gear.rows[index]
        local id = result.items[slot[1]]
        if id ~= row.itemID then HideItem(row) end
        row.itemID = id
        local item = result.details[slot[1]]
        local twoHand = id and slot[1] == 17 and id == result.items[16]
        local texture = id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
        row.icon:SetTexture(texture or (id and 134400 or nil))
        row.name:SetText(item and item.name or (id and ("Item #" .. id) or "No eligible item listed"))
        row.level:SetText(item and tostring(item.level) or (id and "—" or "0"))
        row.source:SetText(twoHand and "Two-handed weapon counts twice" or (item and item.source or "—"))
    end
    gear.list:Show()
end

function ns.RefreshPreview()
    local showGear = gear and gear:IsVisible()
    local showPreview = preview and preview:IsVisible()
    if not showGear and not showPreview then return end
    local result = ns.CurrentComparison()
    if showGear then RefreshGear(result) end
    if not showPreview then return end
    if not result or not result.reference or not result.equipped then
        preview.values:Hide()
        preview.message:SetText(NoComparison())
        preview.message:Show()
        return
    end

    preview.message:Hide()
    local function Column(index, text, label, r, g, b)
        local value = preview.numbers[index]
        value:SetText(text)
        value:SetTextColor(r, g, b)
        preview.labels[index]:SetText(label)
    end
    local equipped = string.format("%.2f", result.equipped)
    local ceiling = string.format("%.2f", result.reference)
    if result.average then
        Column(1, string.format("%.1f", result.average), "Class average", 0.12, 1, 0)
        Column(2, equipped, "Equipped item level", result.r, result.g, result.b)
        Column(3, ceiling, "Estimated ceiling", 1, 0.5, 0)
        preview.source:SetFormattedText("Level %d %s    •    Class average from Classic Armory, US and EU    •    %s",
            result.level, result.className, ns.CensusDate)
    else
        Column(1, equipped, "Equipped item level", result.r, result.g, result.b)
        Column(2, ceiling, "Estimated ceiling", 1, 1, 1)
        Column(3, string.format("%+.2f", result.delta), result.label, result.r, result.g, result.b)
        preview.source:SetFormattedText("Level %d %s    •    See Ceiling Gear for the items used in this estimate.",
            result.level, result.className)
    end
    preview.values:Show()
end

local function BuildPreview(row)
    local frame = CreateFrame("Frame", nil, row)
    frame:SetAllPoints()
    local function Text(parent, x, y, size, text)
        local line = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        EUI.ApplyModuleFont(line, nil, size)
        line:SetPoint("CENTER", frame, "CENTER", x, y)
        if text then line:SetText(text) end
        return line
    end

    local offset = row:GetWidth() / 3
    local values = CreateFrame("Frame", nil, frame)
    values:SetAllPoints()
    frame.values = values
    frame.numbers, frame.labels = {}, {}
    for i = 1, 3 do frame.numbers[i] = Text(values, (i - 2) * offset, 21, 24) end
    for i = 1, 3 do frame.labels[i] = Text(values, (i - 2) * offset, -5, 14) end
    frame.message = Text(frame, 0, 10, 15)
    frame.source = Text(values, 0, -32, 12)
    frame.source:SetTextColor(0.7, 0.7, 0.7)
    preview = frame
    frame:SetScript("OnShow", ns.RefreshPreview)
    ns.RefreshPreview()
end

-- Create the full reference set only when the player opens this tab.
-- Names, levels and sources are bundled. Item tooltips are requested only
-- on hover, so a cold client item cache cannot change the comparison.
local ROW_HEIGHT = 30
local function BuildGear(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints()
    local width = parent:GetWidth() - 90
    local function Line(owner, x, w, size, dim, text)
        local line = owner:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        EUI.ApplyModuleFont(line, nil, size)
        line:SetPoint("LEFT", owner, "LEFT", x, 0)
        line:SetWidth(w)
        line:SetJustifyH("LEFT")
        line:SetWordWrap(false)
        if dim then line:SetTextColor(0.7, 0.7, 0.7) end
        if text then line:SetText(text) end
        return line
    end
    local function Row(owner, y)
        local row = CreateFrame("Frame", nil, owner)
        row:SetPoint("TOPLEFT", owner, "TOPLEFT", 45, -y)
        row:SetSize(width, ROW_HEIGHT)
        return row
    end
    frame.summary = Line(Row(frame, 0), 0, width, 14)
    local list = CreateFrame("Frame", nil, frame)
    list:SetAllPoints()
    frame.list, frame.rows = list, {}
    local header = Row(list, ROW_HEIGHT)
    local itemX, levelX, sourceX = width * 0.14, width * 0.56, width * 0.66
    Line(header, 8, itemX - 8, 12, true, "SLOT")
    Line(header, itemX, levelX - itemX, 12, true, "ITEM")
    Line(header, levelX, sourceX - levelX, 12, true, "ITEM LVL")
    Line(header, sourceX, width - sourceX, 12, true, "SOURCE")
    for index, slot in ipairs(slots) do
        local row = Row(list, (index + 1) * ROW_HEIGHT)
        frame.rows[index] = row
        if index % 2 == 1 then
            local bg = row:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints()
            bg:SetColorTexture(1, 1, 1, 0.035)
        end
        Line(row, 8, itemX - 10, 13, true, slot[2])
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetPoint("LEFT", row, "LEFT", itemX, 0)
        row.icon:SetSize(22, 22)
        row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        row.name = Line(row, itemX + 30, levelX - itemX - 38, 14)
        row.level = Line(row, levelX, sourceX - levelX, 14)
        row.source = Line(row, sourceX, width - sourceX - 8, 13, true)
        row:SetScript("OnEnter", ShowItem)
        row:SetScript("OnLeave", HideItem)
        row:SetScript("OnHide", HideItem)
        row:SetMouseClickEnabled(false)
    end
    Line(Row(list, (#slots + 2) * ROW_HEIGHT), 0, width, 12, true,
        "Hover over a piece for details. The set maximizes item level and may omit some available gear.")
    gear = frame
    frame:SetScript("OnShow", ns.RefreshPreview)
    ns.RefreshPreview()
end

local function Toggle(key, text, tooltip, disabled, disabledTooltip)
    return {
        type = "toggle",
        text = text,
        tooltip = tooltip,
        disabled = disabled,
        disabledTooltip = disabledTooltip,
        getValue = function() return ns.Get(key) == true end,
        setValue = function(value)
            ns.Set(key, value)
            EUI:RefreshPage()
        end,
    }
end

local function BuildPage(page, parent, y)
    local W = EUI.Widgets
    if page == GEAR_PAGE then
        local _, h = W:SectionHeader(parent, "EQUIPMENT CEILING", y,
            "Known quest rewards, tradeable gear and dungeon drops for your class and race. Current raid drops enter at level 60. The set maximizes item level regardless of stats.")
        y = y - h
        if not EUI.IsSearchPrebuild() then
            local body, height = W:Spacer(parent, y, (#slots + 3) * ROW_HEIGHT)
            BuildGear(body)
            y = y - height
        end
        return math.abs(y)
    end
    local row, h = W:SectionHeader(parent, "COMPARISON PREVIEW", y,
        "The estimated ceiling is the highest average item level found among eligible sets for your character. Better items may exist outside the available data.")
    y = y - h
    if not EUI.IsSearchPrebuild() then
        row, h = W:Spacer(parent, y, 102)
        BuildPreview(row)
        y = y - h
    end

    row, h = W:SectionHeader(parent, "CHARACTER SHEET", y)
    y = y - h
    row, h = W:DualRow(parent, y,
        Toggle("enabled", "Color Item Level",
            "Enable Show Average Item Level in Blizzard Skins+ to see this on your sheet. Green marks your class average when enabled, otherwise 80% of the ceiling. Orange marks the estimated ceiling."),
        Toggle("showComparisonTooltip", "Show Comparison Tooltip",
            "Hover over your equipped item level to see how far above or below each reference you are.",
            function() return not ns.Get("enabled") end, "Enable Color Item Level first."))
    y = y - h
    row, h = W:DualRow(parent, y,
        Toggle("showClassAverage", "Show Class Average",
            "Compare against players of the same class and level. Green marks the average. Higher values blend through blue and purple toward orange. Lower values blend toward white and gray. Turn off for the ceiling-only view."),
        EUI.BlankRowCfg())
    y = y - h

    row, h = W:SectionHeader(parent, "ITEM TOOLTIPS", y)
    y = y - h
    row, h = W:DualRow(parent, y,
        Toggle("showTooltipItemLevel", "Show Item Level",
            "Add an Item Level row below the item and icon IDs on weapon and armor tooltips. EllesmereUI's own Item Level setting takes priority when enabled."),
        EUI.BlankRowCfg())
    return math.abs(y - h)
end

-- Register before the load-on-demand options addon creates its widgets.
EUI.RegisterPlugin(ADDON_NAME, {
    label = "Item Level Compare",
    position = "bottom",
    modules = {{
        key = "CharacterSheet",
        title = "Character Sheet",
        description = "Compare your equipped item level with your class average and estimated equipment ceiling.",
        pages = { "Character Sheet", GEAR_PAGE },
        buildPage = BuildPage,
        onPageCacheRestore = ns.RefreshPreview,
        onReset = ns.Reset,
    }},
})
