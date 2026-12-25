local _, ns = ...

-- Debuff widgets. In combat the game hides every debuff value from addons, so the widgets are handed to
-- Blizzard's aura buttons, which fill them in. The same widgets on plain frames make the unlocked preview.

local MAX_TICKS = 15
local buttons = {} -- every live aura button's widgets, for restyling
local shared = {} -- formatters and colours that are the same for every button, rebuilt on restyle

local function Report(ok, err)
    if not ok and not ns.reported then
        ns.reported = true
        geterrorhandler()(err)
    end
    return ok
end

local function CreateWidgets(frame, kind, spell, class, school)
    local w = { frame = frame, kind = kind, spell = spell, class = class, school = school }
    w.back = frame:CreateTexture(nil, "BACKGROUND")
    w.bar = CreateFrame("StatusBar", nil, frame)
    w.icon = frame:CreateTexture(nil, "ARTWORK")
    w.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    -- Cuts the expiring highlight off at the edges of the button.
    local clip = CreateFrame("Frame", nil, frame)
    clip:SetAllPoints(frame)
    clip:SetClipsChildren(true)
    w.clip = clip
    w.cooldown = CreateFrame("Cooldown", nil, clip, "CooldownFrameTemplate")
    w.cooldown:SetAllPoints(frame)
    w.cooldown:SetFrameLevel(w.bar:GetFrameLevel() + 1)
    w.cooldown:SetReverse(true)
    w.cooldown:SetDrawEdge(false)
    w.cooldown:SetDrawBling(false)
    w.cooldown:SetMinimumCountdownDuration(0)

    local top = CreateFrame("Frame", nil, frame)
    top:SetAllPoints(frame)
    top:SetFrameLevel(w.bar:GetFrameLevel() + 2)
    w.edge = top:CreateTexture(nil, "BORDER")
    w.iconEdge = top:CreateTexture(nil, "BORDER")
    w.iconEdge:SetAtlas("UI-HUD-CoolDownManager-IconOverlay")
    w.mask = frame:CreateMaskTexture()
    w.mask:SetAtlas("UI-HUD-CoolDownManager-Mask")
    w.mask:SetAllPoints(w.icon)
    w.edges = ns.CreateBorder(top, "ARTWORK") -- over the expiring highlight, under the text
    w.name = top:CreateFontString(nil, "OVERLAY")
    w.name:SetWordWrap(false)
    w.name:SetJustifyH("LEFT")
    w.duration = top:CreateFontString(nil, "OVERLAY")
    w.stacks = top:CreateFontString(nil, "OVERLAY")

    w.ticks = {}
    if spell then
        for i = 1, MAX_TICKS do w.ticks[i] = w.bar:CreateTexture(nil, "OVERLAY") end
    end
    return w
end

local function StyleTicks(w, barWidth, height)
    local db = ns.db
    local lasts = w.spell and ns.SpellLasts(w.spell)
    for i, tick in ipairs(w.ticks) do
        local at = i * w.spell.every / lasts
        local show = db.showTicks and db.mode == "bars" and at < 1 and not w.spell.varies
        tick:SetShown(show)
        if show then
            local r, g, b = ns.Color("tickColor")
            if db.tickStyle == "spark" then
                tick:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
                tick:SetBlendMode("ADD")
            else
                tick:SetTexture(ns.FLAT)
                tick:SetBlendMode("BLEND")
            end
            tick:SetVertexColor(r, g, b, db.tickAlpha / 100)
            tick:SetSize(db.tickWidth, height * db.tickHeight / 100)
            tick:ClearAllPoints()
            tick:SetPoint("CENTER", w.bar, "LEFT", barWidth * at, 0)
        end
    end
end

-- Crowd control from a class takes the colour of that class, and the player's own debuffs that of their school.
local function BarColor(w)
    if w.class and ns.db.ccClass then return ns.ClassColor(w.class) end
    if w.school and ns.db.schoolColors then return ns.Color("school" .. w.school .. "Color") end
    return ns.Color(w.kind .. "Color")
end

local function StyleWidgets(w)
    local db = ns.db
    local bars = db.mode == "bars"
    local width, height = ns.DebuffSize()
    w.frame:SetSize(width, height)

    local iconWidth = db.showIcons and height or 0
    w.icon:ClearAllPoints()
    w.icon:SetPoint("LEFT")
    w.icon:SetSize(height, height)
    w.icon:SetAlpha(db.showIcons and 1 or 0)

    local left = bars and iconWidth + (iconWidth > 0 and db.spellIconSpacing or 0) or 0
    -- The game's icons have rounded corners under their frame, which is drawn larger than the icon.
    local framed = ns.GameFrames() and db.showIcons
    w.iconEdge:SetShown(framed)
    ns.Surround(w.iconEdge, w.icon, height * 0.2, height * 0.17, height * 0.2, height * 0.17)
    if framed ~= (w.masked or false) then
        w.masked = framed
        if framed then w.icon:AddMaskTexture(w.mask) else w.icon:RemoveMaskTexture(w.mask) end
    end

    local r, g, b = ns.Color("barBgColor")
    ns.StyleTimerBar(w.back, w.edge, w.bar, r, g, b, db.barBgAlpha / 100)
    w.back:SetShown(bars)
    if not bars then w.edge:SetShown(false) end
    -- The expiring highlight fills the clip frame. Between the game's frames, only the bar is tinted.
    ns.Surround(w.clip, ns.GameFrames() and bars and w.bar or w.frame, 0, 0, 0, 0)

    w.bar:SetShown(bars)
    w.bar:ClearAllPoints()
    w.bar:SetPoint("TOPLEFT", left, 0)
    w.bar:SetPoint("BOTTOMRIGHT")
    w.bar:SetStatusBarTexture(ns.MediaPath("statusbar", db.barTexture))
    r, g, b = BarColor(w)
    w.bar:SetStatusBarColor(r, g, b, db.barAlpha / 100)
    StyleTicks(w, width - left, height)
    ns.StyleBorder(w.edges, bars and w.bar or w.frame, db.barBorder, db.barBorderSize, "barBorderColor")

    w.cooldown:SetDrawSwipe(not bars and db.showIcons)

    for _, text in ipairs({ w.name, w.duration, w.stacks }) do
        ns.SetFont(text, db.debuffTextSize, text == w.name and "debuff" or "number")
        text:SetTextColor(ns.Color("debuffTextColor"))
        text:ClearAllPoints()
    end
    w.name:SetPoint("LEFT", left + 4, 0)
    w.name:SetWidth(math.max(1, width - left - 4 - db.debuffTextSize * 4))
    if bars then
        w.duration:SetPoint("RIGHT", -3, 0)
        w.stacks:SetPoint("RIGHT", -3 - db.debuffTextSize * 2.4, 0)
    else
        w.duration:SetPoint("CENTER")
        w.stacks:SetPoint("BOTTOMRIGHT", 2, -2)
    end
end

-- "8", "2m", "1h". A plain seconds formatter would keep the unit on seconds.
local function DurationFormatter()
    local up = Enum.NumericRuleFormatRounding.Up
    local formatter = C_StringUtil.CreateNumericRuleFormatter()
    formatter:SetBreakpoints({
        { threshold = 0, format = "%d", step = 1, rounding = up },
        { threshold = 90, format = "%dm", step = 60, rounding = up, components = { { div = 60 } } },
        { threshold = 5401, format = "%dh", step = 3600, rounding = up, components = { { div = 3600 } } },
    })
    return formatter
end

-- Text colour by seconds left. Flashing is drawn into the curve because no addon code runs per debuff.
local function DurationColor()
    local db = ns.db
    local curve = C_CurveUtil.CreateColorCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    local r, g, b = ns.Color("debuffTextColor")
    if db.expireStyle == "none" then
        curve:AddPoint(0, CreateColor(r, g, b, 1))
    else
        local er, eg, eb = ns.Color("expireColor")
        local half = 0
        while half < db.expireSeconds * 2 do
            local dim = db.expireStyle == "flash" and half % 2 == 1
            curve:AddPoint(half / 2, CreateColor(er, eg, eb, dim and 0.35 or 1))
            half = half + 1
        end
        curve:AddPoint(db.expireSeconds, CreateColor(r, g, b, 1))
    end
    return { curve = curve, property = Enum.DurationTextBindingProperty.RemainingDuration }
end

-- Twice the button's size, because the game does not draw textures inside text at exactly the size asked for.
local function HighlightFormatter()
    local width, height = ns.DebuffSize()
    local r, g, b = ns.Color("expireColor")
    local block = ("|T%s:%d:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t"):format(ns.FLAT, height * 2, width * 2, r * 255, g * 255, b * 255)
    local formatter = C_StringUtil.CreateNumericRuleFormatter()
    formatter:SetBreakpoints({ { threshold = 0, format = block }, { threshold = ns.db.expireSeconds, format = "" } })
    return formatter
end

-- The highlight over the whole icon or bar. The cooldown's countdown text is the only other thing the game
-- updates by time left, so below the threshold that text becomes a tinted rectangle covering the button.
local function StyleHighlight(w)
    local db = ns.db
    local text = w.cooldown:GetCountdownFontString()
    if db.expireStyle == "none" then
        w.cooldown:SetHideCountdownNumbers(true)
        return
    end
    shared.highlight = shared.highlight or HighlightFormatter()
    w.cooldown:SetCountdownFormatter(shared.highlight)
    w.cooldown:SetHideCountdownNumbers(false)

    if not w.flash then
        w.flash = text:CreateAnimationGroup()
        w.flash:SetLooping("BOUNCE")
        w.flash.fade = w.flash:CreateAnimation("Alpha")
        w.flash.fade:SetDuration(0.4)
    end
    w.flash:Stop()
    text:SetAlpha(db.expireAlpha / 100)
    if db.expireStyle == "flash" then
        w.flash.fade:SetFromAlpha(db.expireAlpha / 100)
        w.flash.fade:SetToAlpha(0.05)
        w.flash:Play()
    end
end

-- Hands the widgets to the aura button, or takes back the ones that are switched off.
local function Connect(w)
    local db, button = ns.db, w.frame
    button:SetIcon(w.icon)
    button:SetDurationCooldown(w.cooldown)
    button:SetDurationBar(w.bar, { direction = Enum.StatusBarTimerDirection.RemainingTime })

    if db.showDuration then
        if not shared.duration then
            local binding = C_DurationUtil.CreateDurationTextBinding()
            binding:SetFormatter(DurationFormatter())
            binding:SetUpdateInterval(0.1)
            shared.duration = { binding = binding, textColor = DurationColor() }
        end
        button:SetDurationText(w.duration, shared.duration)
    else
        button:ClearDurationText()
    end
    w.duration:SetShown(db.showDuration)

    if db.showStacks then button:SetApplicationCount(w.stacks, {}) else button:ClearApplicationCount() end
    w.stacks:SetAlpha(db.showStacks and 1 or 0)

    local names = db.showSpellNames and db.mode == "bars"
    if names then button:SetSpellName(w.name) else button:ClearSpellName() end
    w.name:SetAlpha(names and 1 or 0)
end

function ns.DebuffSize()
    local db = ns.db
    if db.mode == "bars" then return db.width - ns.Gutter() - 4, db.barHeight end
    return db.iconSize, db.iconSize
end

function ns.RestyleDebuffs()
    shared = {}
    for _, w in ipairs(buttons) do
        Report(pcall(StyleWidgets, w))
        Report(pcall(Connect, w))
        Report(pcall(StyleHighlight, w))
    end
end

local function Initializer(kind, spell, class, school)
    return function(button)
        button:SetMouseClickEnabled(false)
        button:SetMouseMotionEnabled(false)
        local w = CreateWidgets(button, kind, spell, class, school)
        buttons[#buttons + 1] = w
        -- Separate calls: an unsupported highlight must not cost the player the debuff itself.
        Report(pcall(StyleWidgets, w))
        Report(pcall(Connect, w))
        Report(pcall(StyleHighlight, w))
    end
end

local function Merge(...)
    local all = {}
    for i = 1, select("#", ...) do
        for id in pairs((select(i, ...))) do all[id] = true end
    end
    return all
end

-- Groups must not overlap, or a debuff would be listed twice.
local function Groups()
    local groups = {}
    for _, class in ipairs(ns.classes) do
        local spells = ns.crowdControlByClass[class[1]]
        if spells then
            groups[#groups + 1] = { key = "cc" .. class[1], kind = "cc", filter = "HARMFUL", source = "ccSource",
                class = class[1], candidates = { includeSpellIDs = spells, isFromPlayerOrPlayerPet = true } }
        end
    end
    -- Crowd control the list does not have: the player's own, that of other players, and that of NPCs.
    for _, group in ipairs({
        { key = "ccMine", kind = "cc", filter = "HARMFUL|CROWD_CONTROL|PLAYER", class = select(2, UnitClass("player")),
            candidates = { excludeSpellIDs = ns.crowdControl } },
        { key = "ccOther", kind = "cc", filter = "HARMFUL|CROWD_CONTROL|!PLAYER", notMine = true,
            candidates = { excludeSpellIDs = ns.crowdControl, isFromPlayerOrPlayerPet = true } },
        { key = "ccNpc", kind = "ccNpc", filter = "HARMFUL|CROWD_CONTROL|!PLAYER", notMine = true,
            candidates = { isFromPlayerOrPlayerPet = false } },
        { key = "taunt", kind = "taunt", filter = "HARMFUL|!CROWD_CONTROL", source = "tauntSource",
            candidates = { includeSpellIDs = ns.taunts } },
    }) do groups[#groups + 1] = group end
    local claimed = Merge(ns.crowdControl, ns.taunts)
    for i, spell in ipairs(ns.ticking) do
        groups[#groups + 1] = { key = "dot" .. i, kind = "dot", filter = "HARMFUL|PLAYER|!CROWD_CONTROL",
            spell = spell, school = spell.school, candidates = { includeSpellIDs = spell.ids } }
        claimed = Merge(claimed, spell.ids)
    end
    for _, school in ipairs(ns.schools) do
        local spells = ns.debuffsBySchool[school]
        if spells then
            groups[#groups + 1] = { key = "other" .. school, kind = "dot", filter = "HARMFUL|PLAYER|!CROWD_CONTROL",
                school = school, candidates = { includeSpellIDs = spells } }
            claimed = Merge(claimed, spells)
        end
    end
    groups[#groups + 1] = { key = "other", kind = "dot", filter = "HARMFUL|PLAYER|!CROWD_CONTROL",
        candidates = { excludeSpellIDs = claimed } }
    return groups
end

function ns.LayoutContainer(container)
    local db = ns.db
    local bars = db.mode == "bars"
    local width, height = ns.DebuffSize()
    local axis = AnchorUtil.FlowLayoutAxis
    container:SetFlowLayoutAxis(bars and axis.Vertical or axis.Horizontal)
    container:SetFlowLayoutMaximumLineSize(bars and math.huge or db.width - ns.Gutter())
    for _, group in ipairs(container.enemyListGroups) do
        container:SetAuraGroupLayout(group.key, {
            elementWidth = width, elementHeight = height,
            elementSpacing = db.debuffSpacing, lineSpacing = db.debuffSpacing, groupSpacing = db.debuffSpacing,
        })
        if group.key == "ccMine" then
            container:SetAuraGroupEnabled(group.key, db.ccSource ~= "off")
        elseif group.notMine then
            container:SetAuraGroupEnabled(group.key, db.ccSource == "all")
        elseif group.source then
            local source = db[group.source]
            container:SetAuraGroupEnabled(group.key, source ~= "off")
            container:SetAuraGroupFilterString(group.key, group.filter .. (source == "mine" and "|PLAYER" or ""))
        else
            container:SetAuraGroupEnabled(group.key, ns.UsesDots())
        end
    end
end

function ns.CreateContainer(entry)
    local container = CreateFrame("AuraContainer", nil, entry, "CustomAuraContainerTemplate")
    container:SetPoint("TOPLEFT")
    container:SetSize(1, 1) -- the engine only lays out a container that already has a size
    container:SetUnit("none")
    container.enemyListGroups = Groups()
    for _, group in ipairs(container.enemyListGroups) do
        container:AddAuraGroup(group.key, group.filter, {
            maxFrameCount = 10,
            candidateFilters = group.candidates,
            initializeFrame = Initializer(group.kind, group.spell, group.class, group.school),
        })
    end
    return container
end

-- Preview -------------------------------------------------------------------------------------------------

local SAMPLES = {
    { kind = "cc", class = "WARLOCK", name = "Fear", icon = 136183, left = 11, lasts = 15 },
    { kind = "dot", name = "Corruption", icon = 136118, left = 12, lasts = 18, school = "Shadow", spell = { every = 3, lasts = 18 } },
    { kind = "dot", name = "Immolate", icon = 135817, left = 3, lasts = 15, school = "Fire", spell = { every = 3, lasts = 15 }, expiring = true },
    { kind = "taunt", name = "Taunt", icon = 136080, left = 2, lasts = 3 },
}

-- The player's own spells where the class has them, so the samples show colours that can be picked.
for i, spell in ipairs(ns.ticking) do
    local sample = SAMPLES[i + 1]
    if sample.kind ~= "dot" then break end
    sample.name = C_Spell.GetSpellName(spell[1]) or sample.name
    sample.icon = C_Spell.GetSpellTexture(spell[1]) or sample.icon
    sample.lasts, sample.school, sample.spell = spell.lasts, spell.school, spell
end

function ns.CreatePreviewContainer(entry, sampleIndexes)
    local container = CreateFrame("Frame", nil, entry)
    container.widgets = {}
    for i, index in ipairs(sampleIndexes) do
        local sample = SAMPLES[index]
        local w = CreateWidgets(CreateFrame("Frame", nil, container), sample.kind, sample.spell, sample.class, sample.school)
        w.sample = sample
        w.icon:SetTexture(sample.icon)
        w.bar:SetMinMaxValues(0, sample.lasts)
        w.bar:SetValue(sample.left)
        w.glow = w.name:GetParent():CreateTexture(nil, "BORDER") -- a cooldown frame hides itself when not running
        w.glow:SetAllPoints(w.clip)
        container.widgets[i] = w
    end
    return container
end

function ns.LayoutPreviewContainer(container)
    local db = ns.db
    local bars = db.mode == "bars"
    local width, height = ns.DebuffSize()
    local count = 0
    for _, w in ipairs(container.widgets) do
        StyleWidgets(w)
        local show = w.kind ~= "dot" or ns.UsesDots()
        w.frame:SetShown(show)
        local offset = count * ((bars and height or width) + db.debuffSpacing)
        w.frame:ClearAllPoints()
        w.frame:SetPoint("TOPLEFT", bars and 0 or offset, bars and -offset or 0)
        w.name:SetText(w.sample.name)
        w.name:SetShown(bars and db.showSpellNames)
        w.duration:SetText(w.sample.left)
        w.duration:SetShown(db.showDuration)
        local highlight = w.sample.expiring == true and db.expireStyle ~= "none"
        local r, g, b = ns.Color("expireColor")
        w.glow:SetShown(highlight)
        w.glow:SetColorTexture(r, g, b, db.expireAlpha / 100)
        if highlight then w.duration:SetTextColor(r, g, b) end
        if show then count = count + 1 end
    end
    local rows = bars and count or math.min(count, 1)
    container:SetSize(width, math.max(1, rows * height + math.max(0, rows - 1) * db.debuffSpacing))
end
