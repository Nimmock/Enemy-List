local _, ns = ...

local GCD_SPELL = 29515 -- the spell that reports the global cooldown on Forever
local MAX_PLATES = 40

local SAMPLES = {
    { name = "Defias Pillager", level = 14, rank = "normal", health = 72, threat = 3, target = true, raid = 8, dies = true, debuffs = { 2, 3 } },
    { name = "Hostile Player", level = 16, rank = "normal", class = "MAGE", health = 90, resource = 60, debuffs = { 1 } },
    { name = "Hogger", level = -1, rank = "elite", health = 45, threat = 1, debuffs = { 4 } },
    { name = "Defias Trapper", level = 15, rank = "normal", health = 100, nearby = true, quest = true, debuffs = {} },
}

-- `list` never hides and has a plain size, so it can be dragged and used by EllesmereUI's mover.
local list = CreateFrame("Frame", "EnemyListFrame", UIParent)
list:SetMovable(true)
list:SetClampedToScreen(true)
local content = CreateFrame("Frame", nil, list)
local back = CreateFrame("Frame", nil, content, "DisableUntrustedLayoutScriptsTemplate")
back:SetFrameLevel(content:GetFrameLevel())
back.fill = back:CreateTexture(nil, "BACKGROUND")
back.fill:SetAllPoints()
back.edges = ns.CreateBorder(back, "BORDER")
-- A title above each section.
local function CreateHeading(title)
    local heading = CreateFrame("Frame", nil, content, "DisableUntrustedLayoutScriptsTemplate")
    heading.title = title
    heading.strip = heading:CreateTexture(nil, "BACKGROUND")
    heading.strip:SetAtlas("UI-QuestTracker-Secondary-Objective-Header")
    heading.text = heading:CreateFontString(nil, "OVERLAY")
    return heading
end
local fightingHeading, nearbyHeading = CreateHeading("In Combat"), CreateHeading("Nearby")
local gcd = CreateFrame("StatusBar", nil, content)
gcd.back = gcd:CreateTexture(nil, "BACKGROUND")
gcd.edge = gcd:CreateTexture(nil, "OVERLAY")

local plates, tokens = {}, {}
for i = 1, MAX_PLATES do tokens[i] = "nameplate" .. i end
local order, nearbyOrder, bound, free, preview = {}, {}, {}, {}, {}
local entries = 0
local inCombat, queued, restylePending = false, false, false

ns.list = list

-- Enemies -------------------------------------------------------------------------------------------------

local function IsFightingMe(unit, isPlayer)
    if not inCombat then return false end
    if ns.db.alwaysTarget then
        local isTarget = UnitIsUnit(unit, "target")
        if not issecretvalue(isTarget) and isTarget then return true end
    end
    if isPlayer then return UnitAffectingCombat(unit) end
    local threat = UnitThreatSituation("player", unit)
    if issecretvalue(threat) then return UnitAffectingCombat(unit) end
    return threat ~= nil
end

local function IsNearbyThreat(unit)
    local db = ns.db
    if db.nearby == "off" or db.nearby == "combat" and not inCombat then return false end
    if not UnitIsEnemy("player", unit) then return false end -- leaves out neutral creatures
    local level = UnitLevel(unit) -- -1 means far above the player
    return level == -1 or level >= UnitLevel("player") - db.nearbyLevels
end

-- Returns "npc" or "player", and whether the enemy belongs in the nearby section. Returns nil if it is not listed.
local function EnemyKind(unit)
    local db = ns.db
    if not UnitExists(unit) or UnitIsDead(unit) or not UnitCanAttack("player", unit) then return end
    local isPlayer = UnitIsPlayer(unit)
    if isPlayer and not db.showPlayers or not isPlayer and not db.showNPCs then return end
    local kind = isPlayer and "player" or "npc"
    if IsFightingMe(unit, isPlayer) then return kind, false end
    if IsNearbyThreat(unit) then return kind, true end
end

local function Release(unit)
    local entry = bound[unit]
    if not entry then return end
    bound[unit] = nil
    entry:Hide()
    entry.unit = nil
    entry.hover:SetAttribute("unit", nil)
    entry.container:SetUnit("none")
    free[#free + 1] = entry
end

local function Bind(unit)
    local entry = table.remove(free)
    entry.unit = unit
    bound[unit] = entry
    entry:Show()
    entry.hover:SetAttribute("unit", unit)
    entry.container:SetUnit(unit)
    entry.container:UpdateAllAuras() -- SetUnit alone does nothing when a nameplate token is reused
end

-- Stacks frames so each starts where the one before it ends, debuffs included.
local function Stack(fighting, nearby)
    local up, gap = ns.db.growUp, ns.db.entrySpacing
    local gutter, below = ns.Gutter(), ns.db.headerSpacing
    local frames = {}
    local function AddSection(heading, entries, show)
        heading:SetShown(show)
        if show and not up then frames[#frames + 1] = heading end
        for _, entry in ipairs(entries) do frames[#frames + 1] = entry end
        if show and up then frames[#frames + 1] = heading end
    end
    -- Not only while both sections have enemies, or the list would jump as nearby ones come and go.
    AddSection(fightingHeading, fighting, #fighting > 0 and ns.db.nearby ~= "off")
    AddSection(nearbyHeading, nearby, #nearby > 0)

    for _, frame in ipairs(frames) do -- first all, or reordering could make two frames depend on each other
        frame:ClearAllPoints()
        if frame.container then frame.container:ClearAllPoints() end
    end
    local side, far, step = "TOPLEFT", "BOTTOMLEFT", -gap
    if up then side, far, step = "BOTTOMLEFT", "TOPLEFT", gap end
    local previous, indent = nil, 0 -- a container starts further right than its entry
    for _, frame in ipairs(frames) do
        local container = frame.container
        if container and up then
            container:SetPoint(side, previous or content, previous and far or side, gutter, previous and step or 0)
            frame:SetPoint(side, container, far, -gutter, below)
            previous = frame
        else
            frame:SetPoint(side, previous or content, previous and far or side, -indent, previous and step or 0)
            previous, indent = frame, 0
            if container then
                container:SetPoint(side, frame, far, gutter, -below)
                previous, indent = container, gutter
            end
        end
    end

    back:ClearAllPoints()
    if up then
        back:SetPoint("BOTTOMRIGHT", content, 4, -4)
        back:SetPoint("TOPLEFT", previous, -4, 4)
    else
        back:SetPoint("TOPRIGHT", content, 4, 4)
        back:SetPoint("BOTTOMLEFT", previous, -indent - 4, -4)
    end
end

local function WantsPreview()
    return not ns.db.locked or ns.db.showTest or ns.moverActive
end

local function ShowPreview()
    local fighting, nearby = {}, {}
    for i, sample in ipairs(SAMPLES) do
        if not preview[i] then preview[i] = ns.CreateEntry(content, sample) end
        ns.StyleEntry(preview[i])
        ns.LayoutPreviewContainer(preview[i].container)
        ns.UpdateEntry(preview[i])
        preview[i]:SetShown(not sample.nearby or ns.db.nearby ~= "off")
        local section = sample.nearby and nearby or fighting
        section[#section + 1] = preview[i]
    end
    Stack(fighting, ns.db.nearby ~= "off" and nearby or {})
    content:Show()
end

function ns.UpdateList()
    queued = false
    ns.UpdatePlates(plates)
    if WantsPreview() and not inCombat then
        for _, unit in ipairs(tokens) do Release(unit) end
        ShowPreview()
        ns.UpdateClicks(0)
        return
    end
    for _, entry in ipairs(preview) do entry:Hide() end

    local db = ns.db
    local fightingKinds, nearbyKinds = {}, {}
    for unit in pairs(plates) do
        local kind, isNearby = EnemyKind(unit)
        if isNearby then nearbyKinds[unit] = kind else fightingKinds[unit] = kind end
    end
    local fighting = ns.UpdateRoster(order, fightingKinds, tokens, math.min(db.maxEnemies, entries), db.playersFirst)
    local nearby = ns.UpdateRoster(nearbyOrder, nearbyKinds, tokens, math.min(db.maxNearby, entries - #fighting), db.playersFirst)

    local keep = {}
    for _, unit in ipairs(fighting) do keep[unit] = true end
    for _, unit in ipairs(nearby) do keep[unit] = true end
    for _, unit in ipairs(tokens) do
        if not keep[unit] then Release(unit) end
    end
    local function Entries(units, isNearby)
        local list = {}
        for i, unit in ipairs(units) do
            if not bound[unit] then Bind(unit) end
            list[i] = bound[unit]
            bound[unit].nearby = isNearby
            ns.UpdateEntry(bound[unit])
        end
        return list
    end
    local any = #fighting + #nearby > 0
    content:SetShown(any)
    if any then Stack(Entries(fighting, false), Entries(nearby, true)) end
    ns.UpdateClicks(#fighting + #nearby)
end

-- Several events arrive per frame in a big pull; one update covers them all.
local function QueueUpdate()
    if not queued then
        queued = true
        C_Timer.After(0, ns.UpdateList)
    end
end

ns.QueueUpdate = QueueUpdate

-- Look ----------------------------------------------------------------------------------------------------

function ns.AccentColor(key)
    if ns.skin and ns.db.euiAccent then return ns.skin.GetAccentColor() end
    return ns.Color(key)
end

function ns.ApplyPosition()
    local pos = ns.db.position
    list:ClearAllPoints()
    if pos then
        list:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
    else
        list:SetPoint("CENTER", UIParent, "CENTER", -350, 100)
    end
end

local function StyleList()
    local db = ns.db
    local scale = db.scale / 100
    list:SetSize(db.width * scale, ns.HeaderHeight() * scale)
    content:SetScale(scale)
    content:SetSize(db.width, ns.HeaderHeight())
    content:ClearAllPoints()
    content:SetPoint(db.growUp and "BOTTOMLEFT" or "TOPLEFT", list)

    local r, g, b = ns.Color("bgColor")
    back.fill:SetColorTexture(r, g, b, db.bgAlpha / 100)
    ns.StyleBorder(back.edges, back, db.showBorder, db.borderSize, "borderColor")

    local game = ns.GameFrames()
    r, g, b = ns.Color("nearbyColor")
    for _, heading in ipairs({ fightingHeading, nearbyHeading }) do
        heading.strip:SetShown(game)
        heading.strip:SetPoint("TOPLEFT", ns.Gutter() - 6, 0)
        heading.strip:SetPoint("BOTTOMRIGHT")
        heading.text:SetTextColor(r, g, b)
        heading.text:SetPoint("LEFT", ns.Gutter(), 0)
        heading:SetSize(db.width, db.debuffTextSize + (game and 10 or 4))
        ns.SetFont(heading.text, db.debuffTextSize + (game and 2 or 0), "title")
        heading.text:SetText(heading.title) -- here because text cannot be set before its font
    end

    gcd:SetShown(db.showGCD)
    gcd:SetHeight(db.gcdHeight)
    gcd:SetStatusBarTexture(game and ns.GAME_BAR or ns.FLAT)
    gcd:SetStatusBarColor(ns.AccentColor("gcdColor"))
    ns.StyleTimerBar(gcd.back, gcd.edge, gcd, 0, 0, 0, game and 1 or 0)
    gcd:ClearAllPoints()
    local edge, inner, y = "BOTTOM", "TOP", game and 5 or 2
    if db.growUp then edge, inner, y = "TOP", "BOTTOM", -y end
    gcd:SetPoint(edge .. "LEFT", content, inner .. "LEFT", 0, y)
    gcd:SetPoint(edge .. "RIGHT", content, inner .. "RIGHT", 0, y)

    -- On the side the list does not grow towards, clear of the global cooldown bar.
    y = (8 + db.gcdHeight * scale) * (db.growUp and -1 or 1)
    ns.handle:ClearAllPoints()
    ns.handle:SetPoint(edge .. "LEFT", list, inner .. "LEFT", 0, y)
    ns.handle:SetPoint(edge .. "RIGHT", list, inner .. "RIGHT", 0, y)
end

-- Applies every setting. Existing debuffs cannot be touched while the game hides aura data, so in combat this
-- waits. The very first call may go ahead, so a reload in the middle of a fight still shows the list.
function ns.Refresh()
    if entries > 0 and (inCombat or C_Secrets.ShouldAurasBeSecret()) then
        restylePending = true
        return
    end
    restylePending = InCombatLockdown() -- mouse settings are locked, so apply them after the fight
    ns.RestyleDebuffs()
    local needed = ns.db.maxEnemies + (ns.db.nearby ~= "off" and ns.db.maxNearby or 0)
    while entries < needed do
        entries = entries + 1
        free[#free + 1] = ns.CreateEntry(content)
    end
    StyleList()
    for _, entry in ipairs(free) do
        ns.StyleEntry(entry)
        ns.LayoutContainer(entry.container)
    end
    for _, entry in pairs(bound) do
        ns.StyleEntry(entry)
        ns.LayoutContainer(entry.container)
    end
    ns.StylePlates(tokens)
    ns.handle:SetShown(not ns.db.locked)
    ns.UpdateList()
end

-- A slider fires many times while it is dragged, and restyling every debuff is slow, so wait for it to settle.
local refreshTimer
function ns.QueueRefresh()
    if refreshTimer then refreshTimer:Cancel() end
    refreshTimer = C_Timer.NewTimer(0.2, ns.Refresh)
end

local function RetryRefresh()
    if not restylePending or inCombat then return end
    ns.Refresh()
    if restylePending then C_Timer.After(1, RetryRefresh) end
end

local function CreateHandle()
    local handle = CreateFrame("Frame", nil, list)
    handle:SetHeight(20)
    local fill = handle:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    fill:SetColorTexture(0, 0, 0, 0.7)
    local label = handle:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("CENTER")
    label:SetText("Enemy List: drag, right-click to lock")
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function() list:StartMoving() end)
    handle:SetScript("OnDragStop", function()
        list:StopMovingOrSizing()
        local point, _, relPoint, x, y = list:GetPoint()
        ns.db.position = { point = point, relPoint = relPoint, x = x, y = y }
        ns.ApplyPosition()
    end)
    handle:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then ns.SetLocked(true) end
    end)
    handle:Hide()
    ns.handle = handle
end

function ns.SetLocked(locked)
    ns.db.locked = locked
    ns.RefreshOptions()
    if inCombat and not locked then print("Enemy List: samples appear after combat.") end
    ns.Refresh()
end

-- Events --------------------------------------------------------------------------------------------------

-- A new rank, or a spell description that had not loaded yet, can move the tick marks.
local lastTickLengths
local function CheckTickLengths()
    local lengths = {}
    for i, spell in ipairs(ns.ticking) do lengths[i] = ns.SpellLasts(spell) end
    local now = table.concat(lengths, ",")
    if lastTickLengths and now ~= lastTickLengths then ns.QueueRefresh() end
    lastTickLengths = now
end

local function OnEachEntry(update)
    for _, entry in pairs(bound) do update(entry) end
end

local function OnUnit(update)
    return function(unit)
        if bound[unit] then update(bound[unit]) end
    end
end

-- Health changed, or the damage left in the player's debuffs did.
local function UpdateKill(unit)
    if bound[unit] then ns.UpdateEntryKill(bound[unit]) end
    ns.UpdatePlateKill(unit)
end
ns.DamageChanged = UpdateKill

local handlers = {
    NAME_PLATE_UNIT_ADDED = function(unit)
        plates[unit] = true
        ns.TrackEnemy(unit)
        QueueUpdate()
    end,
    NAME_PLATE_UNIT_REMOVED = function(unit)
        plates[unit] = nil
        Release(unit) -- now, because the token may be reused before the queued update
        ns.ReleasePlate(unit)
        ns.UntrackEnemy(unit)
        QueueUpdate()
    end,
    UNIT_SPELLCAST_SENT = ns.CastSent,
    UNIT_SPELLCAST_SUCCEEDED = ns.CastSucceeded,
    UNIT_COMBAT = ns.UnitCombat,
    UNIT_FLAGS = function(unit) if plates[unit] then QueueUpdate() end end,
    UNIT_THREAT_LIST_UPDATE = function(unit) if plates[unit] then QueueUpdate() end end,
    UNIT_THREAT_SITUATION_UPDATE = function() OnEachEntry(ns.UpdateThreat) end,
    UNIT_HEALTH = function(unit)
        UpdateKill(unit)
        if not bound[unit] then return end
        ns.UpdateHealth(bound[unit])
        if UnitIsDead(unit) then QueueUpdate() end
    end,
    UNIT_MAXHEALTH = OnUnit(function(entry) ns.UpdateHealth(entry) end),
    UNIT_POWER_UPDATE = OnUnit(function(entry) ns.UpdateResource(entry) end),
    UNIT_MAXPOWER = OnUnit(function(entry) ns.UpdateResource(entry) end),
    UNIT_DISPLAYPOWER = OnUnit(function(entry) ns.UpdateResource(entry) end), -- a druid changed form
    UNIT_NAME_UPDATE = OnUnit(function(entry) ns.UpdateEntry(entry) end),
    UNIT_LEVEL = function(unit) if plates[unit] then QueueUpdate() end end,
    UNIT_FACTION = function(unit) if plates[unit] or unit == "player" then QueueUpdate() end end,
    PLAYER_LEVEL_UP = QueueUpdate,
    UNIT_CLASSIFICATION_CHANGED = OnUnit(function(entry) ns.UpdateEntry(entry) end),
    RAID_TARGET_UPDATE = QueueUpdate,
    PLAYER_TARGET_CHANGED = function()
        OnEachEntry(ns.UpdateTarget)
        for unit in pairs(plates) do ns.UpdatePlateKill(unit) end
        if ns.db.alwaysTarget then QueueUpdate() end
    end,
    PLAYER_REGEN_DISABLED = function()
        inCombat = true
        ns.UpdateClicks(entries) -- the last moment before the game locks it
        QueueUpdate()
    end,
    PLAYER_REGEN_ENABLED = function()
        inCombat = false
        ns.ForgetFinished()
        QueueUpdate()
        RetryRefresh()
    end,
    SPELL_UPDATE_COOLDOWN = function()
        local duration = ns.db.showGCD and C_Spell.GetSpellCooldownDuration(GCD_SPELL)
        if duration then
            gcd:SetTimerDuration(duration, Enum.StatusBarInterpolation.Immediate, Enum.StatusBarTimerDirection.RemainingTime)
        end
    end,
    SPELLS_CHANGED = function()
        CheckTickLengths()
        ns.CheckRole()
    end,
    QUEST_LOG_UPDATE = ns.QuestsChanged,
    PLAYER_ROLES_ASSIGNED = ns.CheckRole,
    GROUP_ROSTER_UPDATE = function()
        ns.CheckRole()
        OnEachEntry(ns.UpdateThreat)
    end,
    UNIT_PET = function(unit) if unit == "player" then OnEachEntry(ns.UpdateThreat) end end,
}

local function WarnAboutNameplates()
    if not C_CVar.GetCVarBool("nameplateShowEnemies") then
        print("Enemy List: enemy nameplates are off, so the list will stay empty. Turn them on with the V key or in Options.")
    end
end

local function Login()
    if not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") then C_AddOns.LoadAddOn("Blizzard_AuraContainer") end
    ns.LoadConfig()
    inCombat = UnitAffectingCombat("player")
    CreateHandle()
    ns.ApplyPosition()
    content:Hide()
    for _, unit in ipairs(tokens) do
        if UnitExists(unit) then
            plates[unit] = true
            ns.TrackEnemy(unit)
        end
    end
    ns.CreateMinimapButton()
    ns.ConnectEllesmere()
    CheckTickLengths()
    ns.LearnSchools()
    ns.CheckRole()
    ns.Refresh()
    ns.ConnectQuestie()
    WarnAboutNameplates()
    if not ns.db.style then ns.AskStyle() end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, ...)
    if event == "PLAYER_LOGIN" then
        Login()
        for name in pairs(handlers) do self:RegisterEvent(name) end
    else
        handlers[event](...)
    end
end)
