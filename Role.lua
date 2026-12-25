local _, ns = ...

-- Decides whether the player's own debuffs are worth showing, and whether threat is.

-- Damage dealers of these classes keep damage over time effects up as a main part of what they do.
local DOT_CLASSES = { WARLOCK = true, PRIEST = true, DRUID = true, HUNTER = true, ROGUE = true }

local _, class = UnitClass("player")
local role = "NONE"
local lastUsesDots

local function KnowsAny(spell)
    for _, id in ipairs(spell) do
        if C_SpellBook.IsSpellKnown(id) then return true end
    end
    return false
end

-- Forever has no specs, so the role is the one assigned in the group.
-- shortcut: a tank or healer without an assigned role counts as a damage dealer, read talents if that matters.
function ns.UsesDots()
    local mode = ns.db.dotMode
    if mode ~= "auto" then return mode == "always" end
    if role == "TANK" or role == "HEALER" then return false end
    if class == "MAGE" then return KnowsAny(ns.ticking[1]) end -- Pyroblast, which only fire mages have
    return DOT_CLASSES[class] == true
end

-- Alone and without a pet, every enemy fighting you has only you to attack.
function ns.ThreatMatters()
    return ns.db.showThreat and (not ns.db.threatRelevant or IsInGroup() or UnitExists("pet"))
end

function ns.CheckRole()
    local assigned = UnitGroupRolesAssigned("player")
    if not issecretvalue(assigned) then role = assigned end
    local usesDots = ns.UsesDots()
    if lastUsesDots ~= nil and usesDots ~= lastUsesDots then ns.QueueRefresh() end
    lastUsesDots = usesDots
end
