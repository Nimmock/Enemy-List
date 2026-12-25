local _, ns = ...

-- Colour themes. Choosing one writes every colour setting; each can still be changed afterwards.
-- Class colours and the game's level difficulty colours are never touched.

local PALETTES = {
    --                  background  text      muted     red       orange    yellow    green     cyan      purple    pink
    dracula =         { "282a36", "f8f8f2", "6272a4", "ff5555", "ffb86c", "f1fa8c", "50fa7b", "8be9fd", "bd93f9", "ff79c6" },
    catppuccin =      { "1e1e2e", "cdd6f4", "6c7086", "f38ba8", "fab387", "f9e2af", "a6e3a1", "89dceb", "cba6f7", "f5c2e7" },
    everforest =      { "2d353b", "d3c6aa", "859289", "e67e80", "e69875", "dbbc7f", "a7c080", "83c092", "d699b6", "7fbbb3" },
    github =          { "0d1117", "e6edf3", "8b949e", "f85149", "db6d28", "d29922", "3fb950", "39c5cf", "a371f7", "f778ba" },
    gruvbox =         { "282828", "ebdbb2", "928374", "fb4934", "fe8019", "fabd2f", "b8bb26", "8ec07c", "b16286", "d3869b" },
    darcula =         { "2b2b2b", "a9b7c6", "808080", "ff6b68", "cc7832", "ffc66d", "6a8759", "299999", "9876aa", "6897bb" },
    monokai =         { "272822", "f8f8f2", "75715e", "f92672", "fd971f", "e6db74", "a6e22e", "66d9ef", "ae81ff", "f92672" },
    nightowl =        { "011627", "d6deeb", "637777", "ef5350", "f78c6c", "ffcb8b", "addb67", "7fdbca", "c792ea", "ff5874" },
    nord =            { "2e3440", "d8dee9", "4c566a", "bf616a", "d08770", "ebcb8b", "a3be8c", "88c0d0", "b48ead", "81a1c1" },
    onedark =         { "282c34", "abb2bf", "5c6370", "e06c75", "d19a66", "e5c07b", "98c379", "56b6c2", "c678dd", "61afef" },
    rosepine =        { "191724", "e0def4", "6e6a86", "eb6f92", "ebbcba", "f6c177", "31748f", "9ccfd8", "c4a7e7", "ebbcba" },
    solarized =       { "002b36", "93a1a1", "586e75", "dc322f", "cb4b16", "b58900", "859900", "2aa198", "6c71c4", "d33682" },
    tokyonight =      { "1a1b26", "c0caf5", "565f89", "f7768e", "ff9e64", "e0af68", "9ece6a", "7dcfff", "bb9af7", "ff007c" },
    vscode =          { "1e1e1e", "d4d4d4", "808080", "f44747", "ce9178", "dcdcaa", "6a9955", "4ec9b0", "c586c0", "569cd6" },
}
local BACKGROUND, TEXT, MUTED, RED, ORANGE, YELLOW, GREEN, CYAN, PURPLE, PINK = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10

-- Which palette colour each setting takes.
local ROLES = {
    npcNameColor = TEXT, playerNameColor = PINK, debuffTextColor = TEXT, nearbyColor = MUTED,
    npcHealthColor = RED, playerHealthColor = PINK, healthBgColor = BACKGROUND,
    dotColor = PURPLE, ccColor = CYAN, ccNpcColor = MUTED, tauntColor = ORANGE, barBgColor = BACKGROUND, tickColor = BACKGROUND,
    threatHighColor = RED, threatMidColor = YELLOW, threatLowColor = GREEN, expireColor = RED,
    targetColor = PURPLE, gcdColor = PURPLE, killColor = RED, ccPlateColor = CYAN,
    schoolPhysicalColor = RED, schoolHolyColor = YELLOW, schoolFireColor = ORANGE, schoolNatureColor = GREEN,
    schoolFrostColor = CYAN, schoolShadowColor = PURPLE, schoolArcaneColor = PINK,
    bgColor = BACKGROUND, borderColor = MUTED, healthBorderColor = MUTED, barBorderColor = MUTED,
    playerIconColor = PINK, eliteColor = YELLOW, rareColor = CYAN, bossColor = ORANGE, questColor = YELLOW,
}

-- The colours of the Forever Default style.
local WOW = {
    npcNameColor = "ffffffff", playerNameColor = "ffffffff", debuffTextColor = "ffffffff", nearbyColor = "ffffd100",
    npcHealthColor = "ffe01010", playerHealthColor = "ffd84f9a", healthBgColor = "ff000000",
    dotColor = "ff8a63c9", ccColor = "ff4f9fd8", ccNpcColor = "ff8c8c8c", tauntColor = "ffd8a13f", barBgColor = "ff000000", tickColor = "ff000000",
    threatHighColor = "ffff6b57", threatMidColor = "ffffc457", threatLowColor = "ff9fd37a", expireColor = "ffff4040",
    targetColor = "ffffd100", gcdColor = "ffffd100", killColor = "ffffffff", ccPlateColor = "ffffffff",
    schoolPhysicalColor = "ffffff00", schoolHolyColor = "ffffe680", schoolFireColor = "ffff8000", schoolNatureColor = "ff4dff4d",
    schoolFrostColor = "ff80ffff", schoolShadowColor = "ff8080ff", schoolArcaneColor = "ffff80ff",
    bgColor = "ff000000", borderColor = "ff8a6d3b", healthBorderColor = "ff8a6d3b", barBorderColor = "ff8a6d3b",
    playerIconColor = "ffff8080", eliteColor = "ffffd100", rareColor = "ffc0c0c0", bossColor = "ffff8040", questColor = "ffffd100",
}

-- The spell schools, in the order the settings show them.
ns.schools = { "Physical", "Holy", "Fire", "Nature", "Frost", "Shadow", "Arcane" }

ns.themes = {
    { "dracula", "Dracula" }, { "catppuccin", "Catppuccin Mocha" }, { "everforest", "Everforest" },
    { "github", "GitHub Dark" }, { "gruvbox", "Gruvbox" }, { "darcula", "JetBrains Darcula" }, { "monokai", "Monokai" },
    { "nightowl", "Night Owl" }, { "nord", "Nord" }, { "onedark", "One Dark" }, { "rosepine", "Rosé Pine" },
    { "solarized", "Solarized Dark" }, { "tokyonight", "Tokyo Night" }, { "vscode", "VS Code Dark+" },
    { "wow", "World of Warcraft" },
}

function ns.ThemeColors(name)
    if name == "wow" then return WOW end
    local colors = {}
    local palette = PALETTES[name] or PALETTES.dracula
    for key, role in pairs(ROLES) do colors[key] = "ff" .. palette[role] end
    return colors
end

-- The classes of Forever, in the order the settings show them.
ns.classes = {
    { "DRUID", "Druid" }, { "HUNTER", "Hunter" }, { "MAGE", "Mage" }, { "PALADIN", "Paladin" }, { "PRIEST", "Priest" },
    { "ROGUE", "Rogue" }, { "SHAMAN", "Shaman" }, { "WARLOCK", "Warlock" }, { "WARRIOR", "Warrior" },
}

-- Returns nothing for an unknown class. In dungeons the class can be secret: then only the game can look up its
-- colour, and the result may only be displayed.
function ns.ClassColor(class)
    if type(class) == "nil" then return end
    if not issecretvalue(class) and ns.db.customClassColors and ns.db["classColor" .. class] then
        return ns.Color("classColor" .. class)
    end
    local color = C_ClassColor.GetClassColor(class)
    if color then return color:GetRGB() end
end

function ns.ApplyTheme(name)
    ns.db.theme = name
    for key, color in pairs(ns.ThemeColors(name)) do ns.db[key] = color end
end

-- Version 1 saved its defaults, so those still at the old value move to the new look. Changed ones are kept.
local OLD_DEFAULTS = {
    npcNameColor = "ffffffff", npcHealthColor = "ffc4574c", targetColor = "ffffffff", gcdColor = "ffdca77f",
    playerNameColor = "ffff8080", nearbyColor = "ffbfbfbf",
    killIcon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01",
}
for key, color in pairs(WOW) do OLD_DEFAULTS[key] = OLD_DEFAULTS[key] or color end

function ns.MigrateColors()
    local db = ns.db
    if db.style == "blizzard" then
        db.theme, db.raidIcons = "wow", "blizzard"
        return
    end
    for key, old in pairs(OLD_DEFAULTS) do
        if db[key] == old then db[key] = nil end -- LoadConfig fills in the new default
    end
end
