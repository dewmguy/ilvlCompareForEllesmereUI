-- The compact white label/value row formerly provided by Custom Tweaks.
local _, ns = ...
local registered = false

local function IsSecret(value)
    return _G.issecretvalue and _G.issecretvalue(value)
end

local function EquipmentLevel(data)
    if not data or IsSecret(data.id) or type(data.id) ~= "number" then return end
    local api = _G.C_Item
    local classes = _G.Enum and _G.Enum.ItemClass
    if not (api and api.GetItemInfoInstant and classes) then return end
    local classID = select(6, api.GetItemInfoInstant(data.id))
    if IsSecret(classID) or (classID ~= classes.Weapon and classID ~= classes.Armor) then return end

    local item = data.hyperlink
    if IsSecret(item) then return end
    if not item or item == "" then item = data.id end
    local detailed = api.GetDetailedItemLevelInfo or _G.GetDetailedItemLevelInfo
    local level = detailed and detailed(item)
    if IsSecret(level) then return end
    if type(level) ~= "number" or level <= 0 then
        local info = api.GetItemInfo or _G.GetItemInfo
        if info then level = select(4, info(item)) end
    end
    if IsSecret(level) or type(level) ~= "number" or level <= 0 then return end
    return math.floor(level + 0.5)
end

local function AddItemLevel(tooltip, data)
    if ns.Get("showTooltipItemLevel") ~= true then return end
    -- Respect the native row's position, modifier and comparison options.
    if _G.EllesmereUIDB and _G.EllesmereUIDB.tooltipItemLevelItems then return end
    if not (tooltip and tooltip.GetName and tooltip.NumLines and tooltip.AddDoubleLine) then return end
    if tooltip.IsForbidden and tooltip:IsForbidden() then return end
    local ok, name = pcall(tooltip.GetName, tooltip)
    if not ok or not name or name == "ItemSocketingDescription" then return end
    local level = EquipmentLevel(data)
    if not level then return end

    -- Older Custom Tweaks versions run before this callback. Check for
    -- their row and for levels elsewhere on the tooltip before appending.
    local formatted = string.format(_G.ITEM_LEVEL or "Item Level %d", level)
    for i = 1, tooltip:NumLines() do
        local left = _G[name .. "TextLeft" .. i]
        local text = left and left:GetText()
        if not IsSecret(text) and text and
            (text:find("Item Level", 1, true) or text:find(formatted, 1, true)) then
            return
        end
    end
    tooltip:AddDoubleLine("Item Level", tostring(level), 1, 1, 1, 1, 1, 1)
end

function ns.ApplyTooltipItemLevel()
    if registered or ns.Get("showTooltipItemLevel") ~= true then return end
    local processor = _G.TooltipDataProcessor
    local itemType = _G.Enum and _G.Enum.TooltipDataType and _G.Enum.TooltipDataType.Item
    if not (processor and processor.AddTooltipPostCall and itemType) then return end
    processor.AddTooltipPostCall(itemType, AddItemLevel)
    registered = true
end
