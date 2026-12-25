local _, ns = ...

-- The "will die" mark (on list entries and nameplates) and the crowd control mark on nameplates.

-- Health is hidden from addons, so only a status bar can compare the two: its maximum is the enemy's health and its
-- value is the damage left. The mark sits at the end of the fill, and only the last part of a very long bar can be
-- seen, so the mark comes into view just as the damage reaches the health.
local BAR_LENGTH = 10000

local holders = {} -- nameplate unit -> frame with that nameplate's marks
local ccButtons = {} -- aura buttons of the crowd control marks, for restyling

local function SetLook(texture, icon, colorKey)
    texture:SetTexture(icon)
    if ns.CanTint(icon) then
        texture:SetVertexColor(ns.Color(colorKey))
    else
        texture:SetVertexColor(1, 1, 1)
    end
end

function ns.CreateKillMark(parent)
    local mark = CreateFrame("Frame", nil, parent)
    mark:SetClipsChildren(true)
    mark:Hide()
    mark.bar = CreateFrame("StatusBar", nil, mark)
    mark.bar:SetPoint("RIGHT")
    mark.bar:SetStatusBarTexture(ns.FLAT)
    mark.bar:SetStatusBarColor(0, 0, 0, 0)
    mark.icon = mark.bar:CreateTexture(nil, "OVERLAY")
    mark.icon:SetPoint("RIGHT", mark.bar:GetStatusBarTexture(), "RIGHT")
    return mark
end

function ns.StyleKillMark(mark, size)
    mark:SetSize(size, size)
    mark.bar:SetSize(BAR_LENGTH, size)
    mark.icon:SetSize(size, size)
    SetLook(mark.icon, ns.db.killIcon, "killColor")
end

local function UpdateKillMark(mark, unit, wanted)
    local damage = wanted and ns.DamageLeft(unit) or 0
    mark:SetShown(damage > 0)
    if damage > 0 then
        mark.bar:SetMinMaxValues(0, UnitHealth(unit))
        mark.bar:SetValue(damage)
    end
end

function ns.UpdateEntryKill(entry)
    if entry.sample then
        entry.kill:SetShown(ns.db.killList and ns.UsesDots() and entry.sample.dies == true)
        entry.kill.bar:SetMinMaxValues(0, 1)
        entry.kill.bar:SetValue(1)
    else
        UpdateKillMark(entry.kill, entry.unit, ns.db.killList and ns.UsesDots())
    end
end

-- Nameplates ----------------------------------------------------------------------------------------------

local function InitializeCCButton(button)
    button:SetMouseClickEnabled(false)
    button:SetMouseMotionEnabled(false)
    button.spellIcon = button:CreateTexture(nil, "ARTWORK")
    button.spellIcon:SetAllPoints()
    button.spellIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.ownIcon = button:CreateTexture(nil, "ARTWORK")
    button.ownIcon:SetAllPoints()
    button:SetIcon(button.spellIcon)
    ccButtons[#ccButtons + 1] = button
    ns.StyleCCButton(button)
end

function ns.StyleCCButton(button)
    local db = ns.db
    local useSpell = db.ccPlateIcon == "spell"
    button:SetSize(db.ccPlateSize, db.ccPlateSize)
    button.spellIcon:SetAlpha(useSpell and 1 or 0)
    button.ownIcon:SetAlpha(useSpell and 0 or 1)
    if not useSpell then SetLook(button.ownIcon, db.ccPlateIcon, "ccPlateColor") end
end

local function CreateHolder()
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:SetFrameStrata("LOW")
    holder:SetSize(1, 1)
    holder:Hide()
    holder.kill = ns.CreateKillMark(holder)
    return holder
end

local function CreateCCContainer(holder)
    local container = CreateFrame("AuraContainer", nil, holder, "CustomAuraContainerTemplate")
    container:SetSize(1, 1) -- the engine only lays out a container that already has a size
    container:SetUnit("none")
    container:AddAuraGroup("cc", "HARMFUL", {
        maxFrameCount = 1,
        candidateFilters = { includeSpellIDs = ns.longCrowdControl },
        initializeFrame = InitializeCCButton,
    })
    return container
end

-- EllesmereUI hides Blizzard's nameplate and draws its own.
local function HealthBar(unit)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if not plate then return end
    local skinned = EllesmereNameplates_NS and EllesmereNameplates_NS.plates and EllesmereNameplates_NS.plates[unit]
    if skinned and skinned.health then return skinned.health end
    return plate.UnitFrame and plate.UnitFrame.healthBar or plate
end

-- Offsets are from the mark's top left corner, because that is where a container starts laying out.
local function PlaceMark(mark, bar, size, prefix)
    local db = ns.db
    local side, x, y = db[prefix .. "Position"], db[prefix .. "X"], db[prefix .. "Y"]
    mark:ClearAllPoints()
    if side == "LEFT" then
        mark:SetPoint("TOPLEFT", bar, "LEFT", x - size - 4, y + size / 2)
    elseif side == "RIGHT" then
        mark:SetPoint("TOPLEFT", bar, "RIGHT", x + 4, y + size / 2)
    else
        mark:SetPoint("TOPLEFT", bar, "TOP", x - size / 2, y + size + 4)
    end
end

local function WantsKill(unit)
    if not ns.UsesDots() then return false end
    local mode = ns.db.killPlate
    if mode ~= "target" then return mode == "all" end
    local isTarget = UnitIsUnit(unit, "target")
    return not issecretvalue(isTarget) and isTarget
end

function ns.ReleasePlate(unit)
    local holder = holders[unit]
    if not holder or not holder.healthBar then return end
    holder.healthBar = nil
    holder:Hide()
    if holder.cc then holder.cc:SetUnit("none") end
end

function ns.UpdatePlates(plates)
    for unit, holder in pairs(holders) do
        local db = ns.db
        local bar = (db.killPlate ~= "off" or db.ccPlate) and plates[unit] and UnitCanAttack("player", unit) and HealthBar(unit)
        if not bar then
            ns.ReleasePlate(unit)
        else
            if holder.healthBar ~= bar then
                holder.healthBar = bar
                PlaceMark(holder.kill, bar, db.killPlateSize, "killPlate")
                if holder.cc then
                    PlaceMark(holder.cc, bar, db.ccPlateSize, "ccPlate")
                    holder.cc:SetUnit(db.ccPlate and unit or "none")
                    holder.cc:UpdateAllAuras()
                end
                holder:Show()
            end
            UpdateKillMark(holder.kill, unit, WantsKill(unit))
        end
    end
end

function ns.UpdatePlateKill(unit)
    local holder = holders[unit]
    if holder and holder.healthBar then UpdateKillMark(holder.kill, unit, WantsKill(unit)) end
end

-- Called only when debuff buttons may be restyled. Everything is made here because nameplates appear during fights.
function ns.StylePlates(tokens)
    local db = ns.db
    for _, button in ipairs(ccButtons) do ns.StyleCCButton(button) end
    if db.killPlate == "off" and not db.ccPlate and not next(holders) then return end
    for _, unit in ipairs(tokens) do
        local holder = holders[unit] or CreateHolder()
        holders[unit] = holder
        ns.ReleasePlate(unit) -- the next update places it again with the new settings
        ns.StyleKillMark(holder.kill, db.killPlateSize)
        if db.ccPlate and not holder.cc then holder.cc = CreateCCContainer(holder) end
        if holder.cc then
            holder.cc:SetAuraGroupLayout("cc", { elementWidth = db.ccPlateSize, elementHeight = db.ccPlateSize })
        end
    end
end
