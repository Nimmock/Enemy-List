local _, ns = ...

-- Every setting, in the order the settings window shows them.
-- Colours are "AARRGGBB" strings.
-- Opacities are whole percentages.
local SOURCES = { { "all", "From anyone" }, { "mine", "Only mine" }, { "off", "Hide" } }
local FLAT = "Interface\\Buttons\\WHITE8X8"
local ICONS = "Interface\\AddOns\\EnemyList\\Media\\"
local COLORS = ns.ThemeColors("dracula")
local BONE_SKULL = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01"
local MARKS = {}
local function AddMark(path, label) MARKS[#MARKS + 1] = { path, ("|T%s:16|t %s"):format(path, label) } end
for _, icon in ipairs({
    { "skull", "Skull" }, { "cross", "Cross" }, { "check", "Check" }, { "warning", "Warning" }, { "alert", "Alert" },
    { "stop", "Stop" }, { "crosshair", "Crosshair" }, { "clock", "Clock" }, { "hourglass", "Hourglass" }, { "lock", "Lock" },
    { "chain", "Chain" }, { "pause", "Pause" }, { "sleep", "Sleep" }, { "moon", "Moon" }, { "snowflake", "Snowflake" },
    { "flame", "Flame" }, { "drop", "Drop" }, { "bolt", "Bolt" }, { "heart", "Heart" }, { "shield", "Shield" },
    { "eye", "Eye" }, { "star", "Star" }, { "crown", "Crown" }, { "gem", "Gem" }, { "boss", "Horned skull" }, { "player", "Person" }, { "quest", "Exclamation mark" }, { "down", "Down arrow" },
}) do AddMark(ICONS .. icon[1] .. ".tga", icon[2]) end
AddMark(FLAT, "Plain square")
AddMark(BONE_SKULL, "WoW: bone skull")
AddMark("Interface\\TargetingFrame\\UI-RaidTargetingIcon_8", "WoW: raid skull")
AddMark("Interface\\TargetingFrame\\UI-RaidTargetingIcon_7", "WoW: raid cross")
AddMark("Interface\\TargetingFrame\\UI-RaidTargetingIcon_5", "WoW: raid moon")
AddMark("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1", "WoW: raid star")
-- Only plain white images take a colour; tinting the game's own icons would muddy them.
function ns.CanTint(path) return path == FLAT or path:sub(1, #ICONS) == ICONS end
ns.ICONS = ICONS
-- The game's own artwork, as Forever's nameplates, cast bars and quest tracker use it.
ns.GAME_BAR = "UI-HUD-CoolDownManager-Bar"
function ns.GameFrames() return ns.db.frames == "game" end
ns.RAID_SHEETS = { flat = ICONS .. "raid.tga", blizzard = "Interface\\TargetingFrame\\UI-RaidTargetingIcons" }
local CC_MARKS = { { "spell", "The spell's icon" } }
for _, mark in ipairs(MARKS) do CC_MARKS[#CC_MARKS + 1] = mark end
local SIDES = { { "LEFT", "Left of the health bar" }, { "RIGHT", "Right of the health bar" }, { "TOP", "Above the health bar" } }
local ESTIMATE = "Worked out from your casts and their descriptions, so it is an estimate. It can show late, but rarely too early."

-- Pages of groups of settings: key, label, default, then for numbers the lowest, highest and step.
-- `tip` is shown on mouseover, and on the color page under the label. `icon` and `sample` show there what a color is for.
-- Settings with `ellesmere` are shown only while EllesmereUI is active, and those with `school` only to classes that use it.
ns.sections = {
    { name = "General", about = "The list itself, its text, background and spacing.", groups = {
        { "List", {
            { "locked", "Lock position", true, tip = "Unlock to drag the list and see sample enemies." },
            { "clickable", "Click enemies to target them", true, tip = "Right-click also targets the enemy, and opens the game's unit menu, where you can mark it." },
            { "showTest", "Show test bars while locked", false, tip = "Shows the sample enemies outside combat, in place of nearby enemies, until you turn this off." },
            { "growUp", "Grow upwards", false },
            { "showMinimap", "Minimap button", true },
            { "frames", "Frame style", "flat", choices = { { "flat", "Flat" }, { "game", "World of Warcraft" } },
                tip = "World of Warcraft draws the list and this window with the game's own frames, and puts names inside the health bars." },
            { "width", "Width", 220, 120, 400, 5 },
            { "scale", "Scale %", 100, 50, 200, 5 },
        } },
        { "Text", {
            { "followEUI", "Use EllesmereUI's font", true, ellesmere = true, tip = "Replaces the font chosen here." },
            { "font", "Font", "Default", media = "font" },
            { "nameSize", "Enemy name size", 12, 7, 30, 1 },
            { "debuffTextSize", "Debuff text size", 10, 6, 30, 1 },
            { "outline", "Text outline", "",
                choices = { { "", "None, with shadow" }, { "OUTLINE", "Thin" }, { "THICKOUTLINE", "Thick" } } },
        } },
        { "Background", {
            { "bgAlpha", "Background opacity", 0, 0, 100, 5 },
            { "showBorder", "Border", false },
            { "borderSize", "Border size", 1, 1, 5, 1 },
        } },
        { "Spacing", {
            { "entrySpacing", "Between enemies", 14, 0, 30, 1 },
            { "threatSpacing", "Threat icon to name", 6, 0, 30, 1 },
            { "iconSpacing", "Between icons, name and level", 6, 0, 30, 1 },
            { "nameSpacing", "Name to health bar", 4, 0, 30, 1 },
            { "resourceSpacing", "Health to resource bar", 2, 0, 30, 1 },
            { "headerSpacing", "Health bar to debuffs", 5, 0, 30, 1 },
            { "debuffSpacing", "Between debuffs", 2, 0, 15, 1 },
            { "spellIconSpacing", "Spell icon to bar", 4, 0, 30, 1 },
        } },
    } },
    { name = "Enemies", about = "Which enemies are listed, and what each one shows.", groups = {
        { "Who is listed", {
            { "showNPCs", "NPCs", true },
            { "showPlayers", "Hostile players", true, tip = "The game has no threat for players, so any hostile player in combat near you is listed." },
            { "maxEnemies", "Maximum enemies", 8, 1, 15, 1 },
            { "playersFirst", "List players first", true },
            { "alwaysTarget", "Always include my target", false, tip = "Lists your target during combat even if it is not fighting you, such as a sapped enemy." },
        } },
        { "Nearby enemies", {
            { "nearby", "Show nearby enemies", "always",
                choices = { { "always", "Always" }, { "combat", "Only in combat" }, { "off", "Hide" } },
                tip = "Lists hostile enemies that are not fighting you in their own section. Reaches as far as enemy nameplates do." },
            { "maxNearby", "Maximum nearby", 5, 1, 15, 1 },
            { "nearbyLevels", "Levels below mine to include", 0, 0, 60, 1, tip = "At 0, only enemies of your level or higher are listed." },
            { "nearbyAlpha", "Opacity", 60, 10, 100, 5 },
            { "nearbyHealth", "Health and resource bars", false, tip = "Off shows nearby enemies as a single line with the name and level." },
        } },
        { "Health and resource bars", {
            { "showHealth", "Health bars", true },
            { "healthHeight", "Health bar height", 7, 2, 30, 1 },
            { "healthTexture", "Bar texture", "Flat", media = "statusbar" },
            { "healthAlpha", "Bar opacity", 100, 0, 100, 5 },
            { "healthBgAlpha", "Bar background opacity", 50, 0, 100, 5 },
            { "healthBorder", "Bar border", false, tip = "Also on the resource bars. Drawn inside the bar, so nothing moves." },
            { "healthBorderSize", "Bar border size", 1, 1, 5, 1 },
            { "showResource", "Resource bars for players", false,
                tip = "Mana, rage or energy of enemy players, in the game's own colors. Uses the health bar's texture, opacity and background." },
            { "resourceHeight", "Resource bar height", 4, 1, 30, 1 },
        } },
        { "Level and icons", {
            { "raidIcons", "Icon style", "flat", choices = { { "flat", "Flat" }, { "blizzard", "World of Warcraft" } } },
            { "showLevel", "Level text", true },
            { "showRaidIcon", "Raid icons", true },
            { "showClassification", "Elite, rare and boss icons", true, tip = "Flat icons: a crown is elite, a gem is rare, a horned skull is a boss. World of Warcraft icons: the same as on the game's nameplates." },
            { "showSkull", "Skull for far higher levels", true },
            { "playerMarker", "Mark hostile players", true, tip = "A person in the flat icon style, crossed swords in the World of Warcraft style." },
            { "showQuest", "Mark enemies needed for quests", true,
                tip = "An exclamation mark on enemies you still need to kill, or that drop an item you still need. Finds more of them with the Questie addon." },
        } },
        { "Threat and target", {
            { "showThreat", "Threat icons", true, tip = "Left of the name. Crosshair: attacking you. Warning sign: about to. Down arrow: low threat. The World of Warcraft icon style uses the game's ping icons for these. The game may hide threat in dungeons." },
            { "threatRelevant", "Only in a group or with a pet", true, tip = "Alone, every enemy fighting you is attacking you." },
            { "targetAlpha", "Target highlight opacity", 0, 0, 100, 1 },
        } },
    } },
    { name = "Debuffs", about = "The bars or icons under each enemy.", groups = {
        { "What to show", {
            { "dotMode", "My debuffs", "auto",
                choices = { { "auto", "Automatic" }, { "always", "Always" }, { "never", "Never" } },
                tip = "Automatic shows them for warlocks, priests, druids, hunters, rogues and mages with Pyroblast, unless your group role is tank or healer. Crowd control and taunts are always listed." },
            { "ccSource", "Crowd control", "all", choices = SOURCES },
            { "tauntSource", "Taunts", "all", choices = SOURCES },
        } },
        { "Look", {
            { "mode", "Show as", "bars", choices = { { "bars", "Duration bars" }, { "icons", "Icons" } } },
            { "barTexture", "Bar texture", "Flat", media = "statusbar" },
            { "barHeight", "Bar height", 14, 6, 40, 1 },
            { "iconSize", "Icon size", 24, 12, 60, 1, tip = "Used when debuffs are shown as icons." },
            { "barAlpha", "Bar opacity", 100, 0, 100, 5 },
            { "barBgAlpha", "Bar background opacity", 50, 0, 100, 5 },
            { "barBorder", "Border", false, tip = "On every debuff, crowd control and taunt bar, or around the icons if shown as icons. Drawn inside, so nothing moves." },
            { "barBorderSize", "Border size", 1, 1, 5, 1 },
            { "showIcons", "Spell icons", true },
            { "showSpellNames", "Spell names on bars", true },
            { "showDuration", "Time left", true },
            { "showStacks", "Stack counts", true },
        } },
        { "Expiring debuffs", {
            { "expireStyle", "Highlight", "flash",
                choices = { { "flash", "Flash" }, { "color", "Change color" }, { "none", "Off" } } },
            { "expireSeconds", "Seconds left", 4, 1, 15, 1 },
            { "expireAlpha", "Highlight opacity", 45, 5, 100, 5 },
        } },
        { "Damage ticks", {
            { "showTicks", "Tick marks on bars", true, tip = "Marks known damage over time spells. Marks are evenly spaced, not live." },
            { "tickStyle", "Style", "flat", choices = { { "flat", "Flat line" }, { "spark", "Spark" } } },
            { "tickAlpha", "Opacity", 70, 0, 100, 5 },
            { "tickWidth", "Width", 1, 1, 20, 1 },
            { "tickHeight", "Height %", 100, 10, 200, 10 },
        } },
    } },
    { name = "Indicators", about = "Icons for enemies that will die to your debuffs, or are under long crowd control.", groups = {
        { "Will die: on the list", {
            { "killList", "Show on the list", true, tip = "Shown when the damage left in your debuffs will kill the enemy. " .. ESTIMATE },
            { "killIcon", "Icon", MARKS[1][1], choices = MARKS, tip = "Also used on nameplates." },
            { "killSize", "Size", 14, 6, 40, 1 },
            { "killPosition", "Position", "inside",
                choices = { { "inside", "In the name row" }, { "left", "Left of the list" }, { "right", "Right of the list" } } },
        } },
        { "Will die: on nameplates", {
            { "killPlate", "Show on nameplates", "off",
                choices = { { "off", "Off" }, { "target", "My target only" }, { "all", "Every enemy" } }, tip = ESTIMATE },
            { "killPlatePosition", "Position", "RIGHT", choices = SIDES },
            { "killPlateSize", "Size", 22, 8, 64, 1 },
            { "killPlateX", "Move sideways", 0, -100, 100, 1 },
            { "killPlateY", "Move up or down", 0, -100, 100, 1 },
        } },
        { "Long crowd control: on nameplates", {
            { "ccPlate", "Show on nameplates", false,
                tip = "Polymorph, Sap, Fear, Banish, roots and other control that can last 10 seconds or more, from anyone." },
            { "ccPlateIcon", "Icon", "spell", choices = CC_MARKS },
            { "ccPlatePosition", "Position", "LEFT", choices = SIDES },
            { "ccPlateSize", "Size", 26, 8, 64, 1 },
            { "ccPlateX", "Move sideways", 0, -100, 100, 1 },
            { "ccPlateY", "Move up or down", 0, -100, 100, 1 },
        } },
    } },
    { name = "Colors", about = "Every color of the list. A theme sets them all, and you can then change any of them.", groups = {
        { "Theme", {
            { "theme", "Color theme", "dracula", choices = ns.themes, tip = "Sets all but the class colors" },
            { "euiAccent", "Use EllesmereUI's accent", false, ellesmere = true, tip = "For the target highlight" },
        } },
        { "Crowd control bars", {
            { "ccClass", "Use class colors", true, tip = "Colored by the class or pet that cast it" },
            { "ccNpcColor", "From NPCs", COLORS.ccNpcColor, sample = "bar", tip = "Crowd control cast by an NPC" },
            { "ccColor", "From other players", COLORS.ccColor, sample = "bar", tip = "If class colors are off or class is unknown" },
        } },
        { "Debuff bars", {
            { "dotColor", "My debuffs", COLORS.dotColor, sample = "bar", tip = "If school colors are off or school is unknown" },
            { "tauntColor", "Taunts", COLORS.tauntColor, sample = "bar", tip = "Taunts and forced attacks" },
            { "barBgColor", "Bar background", COLORS.barBgColor, sample = "bar", tip = "The empty part of a debuff bar" },
            { "barBorderColor", "Bar border", COLORS.barBorderColor, sample = "bar", tip = "Turn it on: Debuffs page" },
            { "tickColor", "Damage ticks", COLORS.tickColor, sample = "bar", tip = "The tick marks on debuff bars" },
            { "debuffTextColor", "Debuff text", COLORS.debuffTextColor, sample = "text", tip = "Spell names, time left and stacks" },
            { "expireColor", "Expiring highlight", COLORS.expireColor, sample = "text", tip = "Tint and time of debuffs about to end" },
        } },
        { "My debuffs by spell school", {
            { "schoolColors", "Use school colors", false, tip = "Only the schools of your class are shown" },
        } },
        { "Names and level", {
            { "npcNameColor", "NPC names", COLORS.npcNameColor, sample = "text" },
            { "nearbyColor", "Section titles", COLORS.nearbyColor, sample = "text", tip = "\"In Combat\" and \"Nearby\"" },
            { "playerNameClass", "Class color for player names", true },
            { "playerNameColor", "Player names", COLORS.playerNameColor, sample = "text", tip = "If class color for names is off" },
            { "levelDifficulty", "Color level by difficulty", true, tip = "The game's own colors. Off: white" },
        } },
        { "Health bars", {
            { "npcHealthColor", "NPC health", COLORS.npcHealthColor, sample = "bar" },
            { "healthBgColor", "Bar background", COLORS.healthBgColor, sample = "bar", tip = "The empty part of health and resource bars" },
            { "healthBorderColor", "Bar border", COLORS.healthBorderColor, sample = "bar", tip = "Turn it on: Enemies page" },
            { "playerHealthClass", "Class color for player health", true },
            { "playerHealthColor", "Player health", COLORS.playerHealthColor, sample = "bar", tip = "If class color for health is off" },
        } },
        { "Icons (flat style only)", {
            { "threatHighColor", "Attacking you", COLORS.threatHighColor, icon = "crosshair", tip = "Threat icon, left of the name" },
            { "threatMidColor", "Threat rising", COLORS.threatMidColor, icon = "warning", tip = "Threat icon, left of the name" },
            { "threatLowColor", "Low threat", COLORS.threatLowColor, icon = "down", tip = "Threat icon, left of the name" },
            { "questColor", "Quest enemy", COLORS.questColor, icon = "quest", tip = "Needed for one of your quests" },
            { "eliteColor", "Elite", COLORS.eliteColor, icon = "crown" },
            { "rareColor", "Rare", COLORS.rareColor, icon = "gem" },
            { "bossColor", "Boss", COLORS.bossColor, icon = "boss", tip = "Also enemies far above your level" },
            { "playerIconColor", "Hostile player", COLORS.playerIconColor, icon = "player" },
            { "killColor", "Will die", COLORS.killColor, icon = "skull", tip = "On the list and on nameplates" },
            { "ccPlateColor", "Long crowd control", COLORS.ccPlateColor, icon = "snowflake", tip = "On nameplates, if not the spell's icon" },
        } },
        { "Highlight, cooldown and background", {
            { "targetColor", "Target highlight", COLORS.targetColor, sample = "bar", tip = "Behind your target. Opacity: Enemies page" },
            { "bgColor", "List background", COLORS.bgColor, sample = "bar", tip = "Opacity: General page" },
            { "borderColor", "List border", COLORS.borderColor, sample = "bar", tip = "Turn it on: General page" },
        } },
        { "Class colors", {
            { "customClassColors", "Use my own class colors", false, tip = "For names, health and crowd control" },
        } },
    } },
}

local colorGroups = ns.sections[#ns.sections].groups
for _, group in ipairs(colorGroups) do
    if group[2][1][1] == "schoolColors" then
        for _, school in ipairs(ns.schools) do
            local key = "school" .. school .. "Color"
            group[2][#group[2] + 1] = { key, school, COLORS[key], sample = "bar", school = school }
        end
    end
end
local classGroup = colorGroups[#colorGroups][2]
for _, class in ipairs(ns.classes) do
    classGroup[#classGroup + 1] = { "classColor" .. class[1], class[2],
        C_ClassColor.GetClassColor(class[1]):GenerateHexColor(), icon = "player" }
end

ns.defaults = {}
for _, section in ipairs(ns.sections) do
    for _, group in ipairs(section.groups) do
        for _, setting in ipairs(group[2]) do ns.defaults[setting[1]] = setting[3] end
    end
end

-- A style is only its differences from the defaults; choosing one resets every other look setting.
ns.styles = {
    modern = {}, -- shown as "Minimal"; the key is in saved settings
    blizzard = {
        theme = "wow", raidIcons = "blizzard", killIcon = BONE_SKULL, frames = "game", followEUI = false, outline = "OUTLINE",
        healthTexture = "WoW Forever", barTexture = "WoW Forever", healthHeight = 18, width = 250, playerNameClass = false,
        entrySpacing = 24, iconSpacing = 5, resourceSpacing = 7, headerSpacing = 10, debuffSpacing = 8, spellIconSpacing = 6,
    },
}
-- What the Forever Default style was in 0.1.0, where it differs from the defaults.
local OLD_BLIZZARD = {
    healthTexture = "Blizzard", barTexture = "Blizzard", healthHeight = 9, bgAlpha = 70, showBorder = true, targetAlpha = 20,
    outline = "", entrySpacing = 4, theme = "wow", raidIcons = "blizzard", followEUI = false, killIcon = BONE_SKULL,
    npcNameColor = "ffffd100", playerNameColor = "ffff8080", nearbyColor = "ffbfbfbf", npcHealthColor = "ff00b300",
}
-- Moves settings the player never changed to the new look.
local function UpdateBlizzardStyle()
    local db, style, colors = ns.db, ns.styles.blizzard, ns.ThemeColors("wow")
    for key, default in pairs(ns.defaults) do
        local old = OLD_BLIZZARD[key]
        if old == nil then old = default end
        local new = style[key]
        if new == nil and OLD_BLIZZARD[key] ~= nil then new = colors[key] or default end
        if new ~= nil and (db[key] == nil or db[key] == old) then db[key] = new end
    end
end
-- Choosing a style must not move, unlock or refilter the list.
local KEEP = {
    locked = true, clickable = true, showMinimap = true, growUp = true, maxEnemies = true, showNPCs = true, showPlayers = true,
    playersFirst = true, alwaysTarget = true, nearby = true, maxNearby = true, nearbyLevels = true, ccSource = true, tauntSource = true,
    dotMode = true, threatRelevant = true, killList = true, killPlate = true, ccPlate = true,
}

function ns.ApplyStyle(name)
    for key, default in pairs(ns.defaults) do
        if not KEEP[key] then
            local value = ns.styles[name][key]
            if value == nil then value = default end
            ns.db[key] = value
        end
    end
    ns.ApplyTheme(ns.db.theme)
    ns.db.style = name
end

function ns.LoadConfig()
    EnemyListDB = EnemyListDB or {}
    ns.db = EnemyListDB
    if not ns.db.version then -- 0.1.0 saved a visible target highlight as the default
        if ns.db.targetAlpha == 12 then ns.db.targetAlpha = 0 end
        ns.db.version = 1
    end
    if ns.db.version < 2 then
        ns.MigrateColors()
        ns.db.version = 2
    end
    if ns.db.version < 3 then
        if ns.db.style == "blizzard" then UpdateBlizzardStyle() end
        ns.db.version = 3
    end
    if ns.db.version < 4 then
        -- The Forever Default style was more tightly spaced at first.
        local old = { entrySpacing = 10, iconSpacing = 3, resourceSpacing = 6, headerSpacing = 9, debuffSpacing = 5 }
        for key, value in pairs(ns.db.style == "blizzard" and old or {}) do
            if ns.db[key] == value then ns.db[key] = ns.styles.blizzard[key] end
        end
        ns.db.version = 4
    end
    if ns.db.version < 5 then
        if ns.db.style ~= "blizzard" and ns.db.entrySpacing == 6 then ns.db.entrySpacing = 14 end -- the first default
        ns.db.version = 5
    end
    if ns.db.version < 6 then
        if ns.db.style ~= "blizzard" and ns.db.outline == "OUTLINE" then ns.db.outline = "" end -- the first default
        ns.db.version = 6
    end
    if ns.db.version < 7 then
        -- Debuffs were almost as far from their own enemy as from the next one.
        if ns.db.style == "blizzard" then
            if ns.db.entrySpacing == 15 then ns.db.entrySpacing = 24 end
            if ns.db.headerSpacing == 12 then ns.db.headerSpacing = 10 end
        end
        ns.db.version = 7
    end
    if ns.db.version < 8 then
        ns.db.showGCD, ns.db.gcdHeight, ns.db.gcdColor = nil, nil, nil -- the global cooldown bar was removed
        ns.db.version = 8
    end
    local themed = ns.ThemeColors(ns.db.theme) -- so colours added by an update match the chosen theme
    for key, default in pairs(ns.defaults) do
        if type(ns.db[key]) ~= type(default) then ns.db[key] = themed[key] or default end
    end
end

function ns.Color(key) return ns.ParseColor(ns.db[key]) end

function ns.ParseColor(hex)
    return tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, tonumber(hex:sub(7, 8), 16) / 255
end

ns.FLAT = FLAT
local BUILT_IN = {
    statusbar = { Flat = ns.FLAT, Blizzard = "Interface\\TargetingFrame\\UI-StatusBar", ["WoW Forever"] = ns.GAME_BAR },
    font = { Default = STANDARD_TEXT_FONT },
}

-- LibSharedMedia comes from any other installed addon that carries it.
local function SharedMedia()
    return LibStub and LibStub("LibSharedMedia-3.0", true)
end

function ns.MediaPath(kind, name)
    local media = SharedMedia()
    return BUILT_IN[kind][name] or (media and media:Fetch(kind, name, true))
        or BUILT_IN[kind].Flat or BUILT_IN[kind].Default
end

function ns.MediaNames(kind)
    local names = {}
    for name in pairs(BUILT_IN[kind]) do names[#names + 1] = name end
    local media = SharedMedia()
    if media then
        for _, name in ipairs(media:List(kind)) do
            if not BUILT_IN[kind][name] then names[#names + 1] = name end
        end
    end
    table.sort(names)
    return names
end

-- A border is four lines along the inside edges of a frame.
function ns.CreateBorder(parent, layer)
    local edges = {}
    for i = 1, 4 do edges[i] = parent:CreateTexture(nil, layer) end
    return edges
end

function ns.StyleBorder(edges, frame, shown, size, colorKey)
    local r, g, b = ns.Color(colorKey)
    for i, edge in ipairs(edges) do
        local side = ({ "TOP", "BOTTOM", "LEFT", "RIGHT" })[i]
        edge:SetShown(shown)
        edge:SetColorTexture(r, g, b)
        edge:ClearAllPoints()
        if i <= 2 then
            edge:SetPoint(side .. "LEFT", frame)
            edge:SetPoint(side .. "RIGHT", frame)
            edge:SetHeight(size)
        else
            edge:SetPoint("TOP" .. side, frame)
            edge:SetPoint("BOTTOM" .. side, frame)
            edge:SetWidth(size)
        end
    end
end

-- Anchors artwork around a frame, sticking out by the given distances.
function ns.Surround(texture, frame, left, top, right, bottom)
    texture:ClearAllPoints()
    texture:SetPoint("TOPLEFT", frame, -left, top)
    texture:SetPoint("BOTTOMRIGHT", frame, right, -bottom)
end

-- The background of a bar and, in the game's frames, the cast bar's metal edge.
function ns.StyleTimerBar(back, edge, bar, r, g, b, a)
    local game = ns.GameFrames()
    edge:SetShown(game)
    if game then
        back:SetAtlas("ui-castingbar-background")
        back:SetVertexColor(1, 1, 1, a)
        ns.Surround(back, bar, 1, 1, 1, 1)
        edge:SetAtlas("ui-castingbar-frame")
        ns.Surround(edge, bar, 2, 2, 2, 2)
    else
        back:SetColorTexture(r, g, b, a)
        back:SetVertexColor(1, 1, 1, 1)
        back:SetTexCoord(0, 1, 0, 1)
        ns.Surround(back, bar, 0, 0, 0, 0)
    end
end

-- The fonts the game itself uses for the same kinds of text.
local GAME_FONTS = {
    name = "SystemFont_NamePlate_Outlined", level = "SystemFont_NamePlateLevel", debuff = "SystemFont_NamePlateCastBar",
    number = "NumberFontNormal", title = "ObjectiveTrackerHeaderFont",
}

function ns.SetFont(fontString, size, kind)
    local game, outline, path = ns.GameFrames(), ns.db.outline, nil
    if ns.skin and ns.db.followEUI then path = ns.skin.GetFont() end
    if not path and game and ns.db.font == "Default" then path = (_G[GAME_FONTS[kind]] or GameFontNormal):GetFont() end
    path = path or ns.MediaPath("font", ns.db.font)
    -- The quest tracker's titles have a shadow instead of an outline.
    if game and kind == "title" then outline = "" end
    local offset = outline == "" and 1 or 0
    fontString:SetShadowColor(0, 0, 0, 1)
    fontString:SetShadowOffset(offset, -offset)
    if not fontString:SetFont(path, size, outline) then
        fontString:SetFont(STANDARD_TEXT_FONT, size, outline)
    end
end
