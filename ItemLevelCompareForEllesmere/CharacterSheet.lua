local _, ns = ...
local EUI = _G.EllesmereUI
if not EUI or not EUI.IS_FOREVER then return end

local host, label, originalColor
local watchedFrame, watchedPane, watchedScroll, pending

-- Let Ellesmere finish building the sidebar or updating its average first.
local function QueueRefresh()
    if pending then return end
    pending = true
    C_Timer.After(0, function()
        pending = false
        ns.RefreshSheet()
        if ns.RefreshPreview then ns.RefreshPreview() end
    end)
end

-- The Forever skin keeps its average row private. Match its direct parent,
-- anchors and exact equipped value, never a color or an arbitrary number.
local function FindAverage(pane, equipped)
    local expected = string.format("%.2f", equipped)
    for _, row in ipairs({ pane:GetChildren() }) do
        if row ~= pane.ScrollBox and not row:GetName() and row:GetScript("OnEnter")
           and row:GetScript("OnLeave") and row:GetNumPoints() == 2
           and row:GetPoint(1) == "TOPLEFT" and row:GetPoint(2) == "TOPRIGHT" then
            for _, region in ipairs({ row:GetRegions() }) do
                if region:IsObjectType("FontString") and region:GetPoint(1) == "CENTER" then
                    local text = region:GetText()
                    if not (issecretvalue and issecretvalue(text)) and text == expected then
                        return row, region
                    end
                end
            end
        end
    end
end

local function OnEnter(row)
    -- Only update the tooltip on this row's own mouse event. Its normal
    -- OnLeave and Ellesmere's combat suppression continue to apply.
    if not ns.Get("enabled") or not ns.Get("showComparisonTooltip") then return end
    local result = ns.CurrentComparison()
    if result then EUI.ShowWidgetTooltip(row, ns.TooltipLines(result), { width = 320 }) end
end

local function WatchSheet(frame, pane)
    if frame and frame ~= watchedFrame then
        watchedFrame = frame
        frame:HookScript("OnShow", QueueRefresh)
    end
    if pane and pane ~= watchedPane then
        watchedPane = pane
        pane:HookScript("OnShow", QueueRefresh)
    end
    -- Enabling the average while the sheet is open makes room for its
    -- header by resizing the stats list.
    if pane and pane.ScrollBox and pane.ScrollBox ~= watchedScroll then
        watchedScroll = pane.ScrollBox
        watchedScroll:HookScript("OnSizeChanged", QueueRefresh)
    end
end

function ns.RefreshSheet()
    local frame, pane = _G.CharacterFrame, _G.CharacterStatsPaneScrollBox
    if not InCombatLockdown() then WatchSheet(frame, pane) end
    local result = ns.Get("enabled") and pane and pane:IsVisible() and ns.CurrentComparison()
    if not label then
        if not result or InCombatLockdown() then return end
        host, label = FindAverage(pane, result.equipped)
        if not label then return end
        host:HookScript("OnShow", QueueRefresh)
        host:HookScript("OnEnter", OnEnter)
    end

    -- Only tint the native text. The skin owns its value, layout, visibility
    -- and mouse handlers in both the styled and Blizzard Default layouts.
    if result and host:IsVisible() then
        originalColor = originalColor or { label:GetTextColor() }
        label:SetTextColor(result.r, result.g, result.b, originalColor[4])
    elseif originalColor then
        label:SetTextColor(unpack(originalColor))
        originalColor = nil
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("PLAYER_AVG_ITEM_LEVEL_UPDATE")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event)
    if event == "ADDON_LOADED" then
        if not (_G.CharacterFrame and _G.CharacterStatsPaneScrollBox) then return end
        self:UnregisterEvent(event)
    end
    QueueRefresh()
end)
