local _, ns = ...

-- Click to target, right-click for the unit menu.
-- The game locks click targets during combat, so entries cannot be secure buttons themselves. Instead each entry
-- has a hover frame carrying its unit, which makes that enemy the game's "mouseover". The hover frame passes the
-- click down to one fixed secure button under the list, which acts on whatever "mouseover" is at that moment.

local catcher

local function CreateCatcher()
    catcher = CreateFrame("Button", "EnemyListClickCatcher", UIParent, "SecureActionButtonTemplate")
    catcher:SetFrameStrata("LOW") -- below the list
    catcher:SetMouseMotionEnabled(false) -- hovering it must not replace the mouseover enemy
    catcher:RegisterForClicks("AnyUp")
    catcher:SetAttribute("useOnKeyDown", false)
    catcher:SetAttribute("unit", "mouseover")
    catcher:SetAttribute("type1", "target")

    -- Raid marks are protected, so only Blizzard's own menu can set them. It needs a unit that stays put after the
    -- mouse moves on to the menu, so the enemy is targeted first.
    local menu = CreateFrame("Button", "EnemyListUnitMenu", catcher, "SecureActionButtonTemplate")
    menu:SetAllPoints()
    menu:EnableMouse(false)
    menu:RegisterForClicks("AnyUp")
    menu:SetAttribute("useOnKeyDown", false)
    menu:SetAttribute("unit", "target")
    menu:SetAttribute("type", "togglemenu")
    menu:SetAttribute("type1", "togglemenu") -- /click arrives as the left button
    catcher:SetAttribute("type2", "macro")
    catcher:SetAttribute("macrotext2", (SLASH_TARGET1 or "/target") .. " [@mouseover]\n" .. (SLASH_CLICK1 or "/click") .. " EnemyListUnitMenu")
end

-- Puts the secure button behind `count` entries. Only possible out of combat, so when a fight starts it is sized for
-- a full list. It is there only while the mouse is over an enemy, so it does not block the rest of the screen.
-- shortcut: allows room for one debuff bar per entry on average, raise if low entries stop reacting to clicks.
function ns.UpdateClicks(count)
    if InCombatLockdown() then return end
    if not catcher then CreateCatcher() end
    local db, list = ns.db, ns.list
    local left, bottom, top = list:GetLeft(), list:GetBottom(), list:GetTop()
    if count == 0 or not db.clickable or not left then
        UnregisterStateDriver(catcher, "visibility")
        catcher:Hide()
        return
    end
    local _, debuffHeight = ns.DebuffSize()
    local height = count * (ns.HeaderHeight(true) + db.headerSpacing + debuffHeight + db.debuffSpacing + db.entrySpacing) + 80
    catcher:SetSize(list:GetWidth(), height * db.scale / 100)
    catcher:ClearAllPoints()
    if db.growUp then
        catcher:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, bottom)
    else
        catcher:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end
    RegisterStateDriver(catcher, "visibility", "[@mouseover,harm,nodead] show; hide")
end

function ns.CreateHover(entry)
    local hover = CreateFrame("Frame", nil, entry)
    hover:SetFrameLevel(entry:GetFrameLevel() + 20)
    entry.hover = hover
end

function ns.StyleHover(entry)
    entry.hover:ClearAllPoints()
    entry.hover:SetPoint("TOPRIGHT", entry)
    entry.hover:SetPoint("BOTTOMLEFT", entry.container, -ns.Gutter(), 0)
    if InCombatLockdown() then return end
    entry.hover:EnableMouse(ns.db.clickable)
    entry.hover:SetPropagateMouseClicks(true)
end
