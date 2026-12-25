local _, ns = ...

-- One enemy: name row, health bar, and the debuff container that hangs below it.

local THREAT_SIZE = 12

-- Space on the left for the threat icon, so names always start at the same place.
function ns.Gutter()
    return THREAT_SIZE + ns.db.threatSpacing
end

local DIFFICULTY_SKULL = -1 -- UnitLevel's value for enemies far above the player
-- The game's icon, then the flat icon and its colour.
local RANKS = {
    elite = { "nameplates-icon-elite-gold", "crown", "eliteColor" },
    rare = { "nameplates-icon-elite-silver", "gem", "rareColor" },
    rareelite = { "nameplates-icon-elite-silver", "gem", "rareColor" },
}
local ATTACKING = { "crosshair", "threatHighColor" }
local THREAT = { [0] = { "down", "threatLowColor" }, { "warning", "threatMidColor" }, ATTACKING, ATTACKING }

-- The resource bar and the gap above it.
local function ResourceSpace(isPlayer)
    local db = ns.db
    if not (isPlayer and db.showResource) then return 0 end
    return db.resourceHeight + (db.showHealth and db.resourceSpacing or db.nameSpacing)
end

function ns.HeaderHeight(isPlayer, nameOnly)
    local db = ns.db
    local nameRow = db.nameSize + 3
    if nameOnly then return nameRow end
    return nameRow + (db.showHealth and db.nameSpacing + db.healthHeight or 0) + ResourceSpace(isPlayer)
end

function ns.CreateEntry(parent, sample)
    -- The debuff container resizes in secret, and the game only lets frames made from this template attach to it.
    local entry = CreateFrame("Frame", nil, parent, "DisableUntrustedLayoutScriptsTemplate")
    entry.sample = sample
    entry.highlight = entry:CreateTexture(nil, "BACKGROUND")
    entry.threat = entry:CreateTexture(nil, "ARTWORK")
    entry.raid = entry:CreateTexture(nil, "ARTWORK")
    entry.pvp = entry:CreateTexture(nil, "ARTWORK")
    entry.star = entry:CreateTexture(nil, "ARTWORK")
    entry.quest = entry:CreateTexture(nil, "ARTWORK")
    entry.skull = entry:CreateTexture(nil, "ARTWORK")
    entry.name = entry:CreateFontString(nil, "OVERLAY")
    entry.name:SetJustifyH("LEFT")
    entry.name:SetWordWrap(false)
    entry.level = entry:CreateFontString(nil, "OVERLAY")
    entry.health = CreateFrame("StatusBar", nil, entry)
    entry.healthBack = entry.health:CreateTexture(nil, "BACKGROUND")
    entry.healthBack:SetAllPoints()
    entry.healthEdges = ns.CreateBorder(entry.health, "OVERLAY")
    entry.resource = CreateFrame("StatusBar", nil, entry)
    entry.resourceBack = entry.resource:CreateTexture(nil, "BACKGROUND")
    entry.resourceBack:SetAllPoints()
    entry.resourceEdges = ns.CreateBorder(entry.resource, "OVERLAY")
    if sample then
        entry.container = ns.CreatePreviewContainer(entry, sample.debuffs)
    else
        entry.container = ns.CreateContainer(entry)
    end
    entry.kill = ns.CreateKillMark(entry)
    if not sample then ns.CreateHover(entry) end
    entry:Hide()
    return entry
end

local function SetFlat(texture, icon, colorKey)
    texture:SetTexture(ns.ICONS .. icon .. ".tga")
    texture:SetTexCoord(0, 1, 0, 1)
    texture:SetVertexColor(ns.Color(colorKey))
end

-- Everything that depends on settings but not on the enemy.
function ns.StyleEntry(entry)
    local db = ns.db

    entry.highlight:ClearAllPoints()
    entry.highlight:SetPoint("TOPRIGHT", entry)
    entry.highlight:SetPoint("BOTTOMLEFT", entry.container, -ns.Gutter(), 0)
    local r, g, b = ns.AccentColor("targetColor")
    entry.highlight:SetColorTexture(r, g, b, db.targetAlpha / 100)

    if entry.hover then ns.StyleHover(entry) end

    ns.SetFont(entry.name, db.nameSize)
    ns.SetFont(entry.level, db.nameSize)
    entry.level:ClearAllPoints()
    entry.level:SetPoint("TOPRIGHT", -4, -2)

    entry.raid:SetTexture(ns.RAID_SHEETS[db.raidIcons])
    if db.raidIcons == "flat" then
        SetFlat(entry.pvp, "player", "playerIconColor")
        SetFlat(entry.skull, "boss", "bossColor")
        SetFlat(entry.quest, "quest", "questColor")
    else
        entry.pvp:SetTexture("Interface\\Icons\\Ability_DualWield")
        entry.pvp:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        entry.pvp:SetVertexColor(1, 1, 1)
        entry.skull:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
        entry.skull:SetVertexColor(1, 1, 1)
        entry.quest:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
        entry.quest:SetVertexColor(1, 1, 1)
    end
    ns.StyleKillMark(entry.kill, db.killSize)
    entry.kill:ClearAllPoints()
    if db.killPosition == "left" then
        entry.kill:SetPoint("TOPRIGHT", entry, "TOPLEFT", -db.iconSpacing, 0)
    elseif db.killPosition == "right" then
        entry.kill:SetPoint("TOPLEFT", entry, "TOPRIGHT", db.iconSpacing, 0)
    end

    entry.health:SetHeight(db.healthHeight)
    entry.health:SetStatusBarTexture(ns.MediaPath("statusbar", db.healthTexture))
    r, g, b = ns.Color("healthBgColor")
    entry.healthBack:SetColorTexture(r, g, b, db.healthBgAlpha / 100)

    entry.resource:ClearAllPoints()
    entry.resource:SetPoint("BOTTOMLEFT", ns.Gutter(), 0)
    entry.resource:SetPoint("BOTTOMRIGHT", -4, 0)
    entry.resource:SetHeight(db.resourceHeight)
    entry.resource:SetStatusBarTexture(ns.MediaPath("statusbar", db.healthTexture))
    entry.resourceBack:SetColorTexture(r, g, b, db.healthBgAlpha / 100)
    ns.StyleBorder(entry.healthEdges, entry.health, db.healthBorder, db.healthBorderSize, "healthBorderColor")
    ns.StyleBorder(entry.resourceEdges, entry.resource, db.healthBorder, db.healthBorderSize, "healthBorderColor")
end

local function EnemyColor(entry, isPlayer, useClass, playerKey, npcKey)
    if not isPlayer then return ns.Color(npcKey) end
    if useClass then
        local class = entry.sample and entry.sample.class
        if not entry.sample then class = select(2, UnitClass(entry.unit)) end
        local r, g, b = ns.ClassColor(class)
        if type(r) ~= "nil" then return r, g, b end
    end
    return ns.Color(playerKey)
end

function ns.UpdateHealth(entry)
    if not ns.db.showHealth then return end
    if entry.sample then
        entry.health:SetMinMaxValues(0, 100)
        entry.health:SetValue(entry.sample.health)
    else
        entry.health:SetMinMaxValues(0, UnitHealthMax(entry.unit))
        entry.health:SetValue(UnitHealth(entry.unit))
    end
end

function ns.UpdateResource(entry)
    if not entry.resource:IsShown() then return end
    local token = "MANA"
    if entry.sample then
        entry.resource:SetMinMaxValues(0, 100)
        entry.resource:SetValue(entry.sample.resource)
    else
        token = select(2, UnitPowerType(entry.unit))
        entry.resource:SetMinMaxValues(0, UnitPowerMax(entry.unit))
        entry.resource:SetValue(UnitPower(entry.unit))
    end
    local color = PowerBarColor[token] or PowerBarColor.MANA
    entry.resource:SetStatusBarColor(color.r, color.g, color.b, ns.db.healthAlpha / 100)
end

function ns.UpdateThreat(entry)
    local status
    if entry.sample then
        status = entry.sample.threat
    elseif ns.ThreatMatters() then
        status = UnitThreatSituation("player", entry.unit)
        if issecretvalue(status) then status = nil end
    end
    local look = ns.db.showThreat and THREAT[status or "none"]
    entry.threat:SetShown(look and true or false)
    if look then
        SetFlat(entry.threat, look[1], look[2])
        entry.threat:SetSize(THREAT_SIZE, THREAT_SIZE)
        entry.threat:ClearAllPoints()
        entry.threat:SetPoint("CENTER", entry, "TOPLEFT", THREAT_SIZE / 2, -(ns.db.nameSize + 4) / 2)
    end
end

function ns.UpdateTarget(entry)
    local isTarget
    if entry.sample then
        isTarget = entry.sample.target
    else
        isTarget = UnitIsUnit(entry.unit, "target")
        if issecretvalue(isTarget) then isTarget = false end
    end
    entry.highlight:SetShown(isTarget and true or false)
end

function ns.UpdateEntry(entry)
    local db, unit, sample = ns.db, entry.unit, entry.sample
    local isPlayer, level, rank, raid, quest
    if sample then
        isPlayer, level, rank, raid = sample.class ~= nil, sample.level, sample.rank, sample.raid
        quest = sample.quest == true
    else
        isPlayer, level, rank = UnitIsPlayer(unit), UnitLevel(unit), UnitClassification(unit)
        raid = GetRaidTargetIndex(unit)
        quest = db.showQuest and ns.IsQuestEnemy(unit)
    end

    -- Only players have the extra bar, so entries differ in height.
    local nearby = entry.nearby or sample and sample.nearby
    local nameOnly = nearby and not db.nearbyHealth
    local space = nameOnly and 0 or ResourceSpace(isPlayer)
    entry:SetAlpha(nearby and db.nearbyAlpha / 100 or 1)
    entry:SetSize(db.width, ns.HeaderHeight(isPlayer, nameOnly))
    entry.health:SetShown(db.showHealth and not nameOnly)
    entry.health:ClearAllPoints()
    entry.health:SetPoint("BOTTOMLEFT", ns.Gutter(), space)
    entry.health:SetPoint("BOTTOMRIGHT", -4, space)
    entry.resource:SetShown(space > 0)

    local size = db.nameSize + 1
    local right = 4 + (db.showLevel and db.nameSize * 1.4 + db.iconSpacing or 0) -- icons fill up leftwards from the level
    local function Place(icon, show)
        icon:SetShown(show)
        if show then
            icon:SetSize(size, size)
            icon:ClearAllPoints()
            icon:SetPoint("TOPRIGHT", -right, -2)
            right = right + size + db.iconSpacing
        end
    end

    -- The raid icon number is always secret; only its absence can be tested.
    local hasRaid = db.showRaidIcon and type(raid) ~= "nil"
    if hasRaid then entry.raid:SetSpriteSheetCell(raid, 4, 4, 64, 64) end
    Place(entry.quest, db.showQuest and quest)
    Place(entry.skull, (db.showClassification and rank == "worldboss") or (db.showSkull and level == DIFFICULTY_SKULL))
    local star = db.showClassification and RANKS[rank]
    if star and db.raidIcons == "flat" then
        SetFlat(entry.star, star[2], star[3])
    elseif star then
        entry.star:SetAtlas(star[1])
        entry.star:SetVertexColor(1, 1, 1)
    end
    Place(entry.star, star and true or false)
    Place(entry.pvp, isPlayer and db.playerMarker)
    Place(entry.raid, hasRaid)
    -- Last, because the addon cannot know whether this one is visible and must keep its place free.
    if db.killList and db.killPosition == "inside" and ns.UsesDots() then
        entry.kill:ClearAllPoints()
        entry.kill:SetPoint("RIGHT", entry, "TOPRIGHT", -right, -(db.nameSize + 4) / 2)
        right = right + db.killSize + db.iconSpacing
    end

    entry.level:SetShown(db.showLevel)
    entry.level:SetText(level == DIFFICULTY_SKULL and "??" or level)
    if not db.levelDifficulty then
        entry.level:SetTextColor(1, 1, 1)
    elseif level == DIFFICULTY_SKULL then
        entry.level:SetTextColor(1, 0.1, 0.1)
    else
        local color = GetQuestDifficultyColor(level)
        entry.level:SetTextColor(color.r, color.g, color.b)
    end

    entry.name:ClearAllPoints()
    entry.name:SetPoint("TOPLEFT", ns.Gutter(), -2)
    entry.name:SetWidth(math.max(1, db.width - ns.Gutter() - right))
    entry.name:SetText(sample and sample.name or (UnitName(unit)))
    entry.name:SetTextColor(EnemyColor(entry, isPlayer, db.playerNameClass, "playerNameColor", "npcNameColor"))

    local r, g, b = EnemyColor(entry, isPlayer, db.playerHealthClass, "playerHealthColor", "npcHealthColor")
    entry.health:SetStatusBarColor(r, g, b, db.healthAlpha / 100)
    ns.UpdateHealth(entry)
    ns.UpdateResource(entry)
    ns.UpdateEntryKill(entry)
    ns.UpdateThreat(entry)
    ns.UpdateTarget(entry)
end
