local _, ns = ...

local ICON = ns.ICONS .. "logo.tga"
local button -- only used when no installed addon provides LibDBIcon

local function OnClick(_, mouseButton)
    if mouseButton == "RightButton" then ns.SetLocked(not ns.db.locked) else ns.ToggleOptions() end
end

local function AddTooltip(tooltip)
    tooltip:AddLine("Enemy List")
    tooltip:AddLine("Click: settings", 1, 1, 1)
    tooltip:AddLine("Right-click: unlock or lock the list", 1, 1, 1)
end

-- LibDBIcon is the library minimap button collectors look for. Many addons carry it, so it is used when present.
local function DBIcon()
    return LibStub and LibStub("LibDBIcon-1.0", true), LibStub and LibStub("LibDataBroker-1.1", true)
end

-- shortcut: a plain button that cannot be dragged, embed LibDBIcon if the addon is published on its own.
local function CreatePlainButton()
    button = CreateFrame("Button", "EnemyListMinimapButton", Minimap)
    button:SetSize(26, 26)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:SetPoint("CENTER", Minimap, "BOTTOMLEFT", 20, 20)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexture(ICON)
    button:RegisterForClicks("AnyUp")
    button:SetScript("OnClick", OnClick)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        AddTooltip(GameTooltip)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
end

function ns.CreateMinimapButton()
    local icons, broker = DBIcon()
    if icons and broker then
        ns.db.minimap = ns.db.minimap or {} -- the library keeps the button's position here
        ns.db.minimap.hide = not ns.db.showMinimap
        local launcher = broker:NewDataObject("EnemyList",
            { type = "launcher", label = "Enemy List", icon = ICON, OnClick = OnClick, OnTooltipShow = AddTooltip })
        icons:Register("EnemyList", launcher, ns.db.minimap)
    else
        CreatePlainButton()
        button:SetShown(ns.db.showMinimap)
    end
end

function ns.UpdateMinimapButton()
    local show = ns.db.showMinimap
    if button then
        button:SetShown(show)
    elseif ns.db.minimap.hide == show then -- `hide` still says the opposite of the setting
        ns.db.minimap.hide = not show
        local icons = DBIcon()
        if show then icons:Show("EnemyList") else icons:Hide("EnemyList") end
    end
end
