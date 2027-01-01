local ADDON_NAME, ns = ...
local EUI = _G.EllesmereUI
if not EUI or not EUI.IS_FOREVER or not EUI.RegisterPlugin then return end

local preview

function ns.RefreshPreview()
    if not preview or not preview:IsVisible() then return end
    local result = ns.CurrentComparison()
    if not result or not result.reference or not result.equipped then
        preview.values:Hide()
        local level = UnitLevel("player")
        preview.message:SetText(not (issecretvalue and issecretvalue(level)) and type(level) == "number" and level < 10
            and "Class comparisons start at level 10."
            or "No comparison is available for your current gear and level.")
        preview.source:SetText("Classic Armory   •   WoW Forever")
        preview.message:Show()
        return
    end

    preview.message:Hide()
    preview.equipped:SetFormattedText("%.2f", result.equipped)
    preview.equipped:SetTextColor(result.r, result.g, result.b)
    preview.reference:SetFormattedText("%.1f", result.reference)
    preview.baseline:SetFormattedText("Level %d %s %s", result.level, result.className, result.referenceKind)
    preview.delta:SetText(string.format("%+.2f", result.delta))
    preview.delta:SetTextColor(result.r, result.g, result.b)
    preview.label:SetText(result.label)
    preview.source:SetText(result.top25 and ("Classic Armory   •   Level 60   •   " .. ns.CapDataDate)
        or ("Classic Armory   •   US and EU   •   " .. ns.DataDate))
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
    frame.equipped = Text(values, -offset, 21, 24)
    frame.reference = Text(values, 0, 21, 24)
    frame.delta = Text(values, offset, 21, 24)
    Text(values, -offset, -5, 14, "Equipped item level")
    frame.baseline = Text(values, 0, -5, 14)
    frame.label = Text(values, offset, -5, 14)
    frame.message = Text(frame, 0, 10, 15)
    frame.source = Text(frame, 0, -32, 12)
    frame.source:SetTextColor(0.7, 0.7, 0.7)
    preview = frame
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

local function BuildPage(_, parent, y)
    local W = EUI.Widgets
    local row, h = W:SectionHeader(parent, "COMPARISON PREVIEW", y,
        "The reference is the average item level for your class and level from 10 to 59. At 60 it is the median for your class.")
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
            "Enable Show Average Item Level in Blizzard Skins+ to see this on your sheet. Green is the class baseline. Higher values blend toward blue, purple and orange. Lower values blend toward white and gray."),
        Toggle("showComparisonTooltip", "Show Comparison Tooltip",
            "Hover over the item level on your character sheet to see the reference and your difference from it.",
            function() return not ns.Get("enabled") end, "Enable Color Item Level first."))
    y = y - h
    row, h = W:DualRow(parent, y,
        Toggle("showEquivalentLevel", "Show Equivalent Level",
            "At levels 10–59, show which character level has a class average closest to your equipped item level in the comparison tooltip.",
            function() return not ns.Get("enabled") or not ns.Get("showComparisonTooltip") end,
            "Enable Color Item Level and Show Comparison Tooltip first."),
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
        description = "Compare your equipped item level with other players of the same class and level.",
        pages = { "Character Sheet" },
        buildPage = BuildPage,
        onPageCacheRestore = ns.RefreshPreview,
        onReset = ns.Reset,
    }},
})
