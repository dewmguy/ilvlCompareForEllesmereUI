local ADDON_NAME, ns = ...
local EUI = _G.EllesmereUI
if not EUI or not EUI.IS_FOREVER then return end

local defaults = {
    enabled = true,
    showComparisonTooltip = true,
    showClassAverage = true,
    showTooltipItemLevel = true,
}

local function Settings()
    local db = _G.ItemLevelCompareForEllesmereDB
    if type(db) ~= "table" then
        db = {}
        _G.ItemLevelCompareForEllesmereDB = db
    end
    return db
end

function ns.Get(key)
    local value = Settings()[key]
    if type(value) == "boolean" then return value end
    return defaults[key]
end

local function Apply()
    ns.ApplyTooltipItemLevel()
    ns.RefreshSheet()
    if ns.RefreshPreview then ns.RefreshPreview() end
end

function ns.Set(key, value)
    if defaults[key] == nil or type(value) ~= "boolean" then return end
    Settings()[key] = value
    Apply()
end

function ns.Reset()
    local db = Settings()
    for key, value in pairs(defaults) do db[key] = value end
    Apply()
end

-- Saved variables are available at ADDON_LOADED. Only seed the preference
-- once. A later reset or a change in Custom Tweaks must not overwrite it.
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self, event, name)
    if event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        -- Register after EllesmereUI has installed its item and icon ID rows.
        ns.ApplyTooltipItemLevel()
        return
    end
    if name ~= ADDON_NAME then return end
    self:UnregisterEvent("ADDON_LOADED")
    local db = Settings()
    -- The original player-average comparison offered a level estimate.
    -- No equivalent level exists for an equipment ceiling.
    db.showEquivalentLevel = nil
    if db.showTooltipItemLevel == nil then
        local old = _G.EllesmereUICustomTweaksDB
        if type(old) == "table" and type(old.showTooltipItemLevel) == "boolean" then
            db.showTooltipItemLevel = old.showTooltipItemLevel
        else
            db.showTooltipItemLevel = defaults.showTooltipItemLevel
        end
    end
end)
