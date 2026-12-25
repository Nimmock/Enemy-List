local _, ns = ...

local function Set(...)
    local set = {}
    for i = 1, select("#", ...) do set[(select(i, ...))] = true end
    return set
end

-- Damage over time spells whose tick marks can be placed. Every rank is listed, lowest first.
-- `every` is seconds between ticks; `lasts` is used when the spell's tooltip gives no duration.
-- `varies` spells get no marks, because their length depends on combo points.
-- `travels` spells are projectiles, so their first tick comes later.
local TICKING = {
    WARLOCK = {
        { school = "Shadow", every = 3, lasts = 18, 172, 6222, 6223, 7648, 11671, 11672, 25311 }, -- Corruption
        { school = "Fire", every = 3, lasts = 15, 348, 707, 1094, 2941, 11665, 11667, 11668, 25309 }, -- Immolate
        { school = "Shadow", every = 2, lasts = 24, 980, 1014, 6217, 11711, 11712, 11713 }, -- Curse of Agony
        { school = "Shadow", every = 3, lasts = 30, 18265, 18879, 18880, 18881 }, -- Siphon Life
    },
    PRIEST = {
        { school = "Shadow", every = 3, lasts = 18, 589, 594, 970, 992, 2767, 10892, 10893, 10894 }, -- Shadow Word: Pain
        { school = "Shadow", every = 3, lasts = 24, 2944, 19276, 19277, 19278, 19279, 19280 }, -- Devouring Plague
        { school = "Holy", every = 2, lasts = 10, 14914, 15262, 15263, 15264, 15265, 15266, 15267, 15261 }, -- Holy Fire
    },
    DRUID = {
        { school = "Arcane", every = 3, lasts = 12, 8921, 8924, 8925, 8926, 8927, 8928, 8929, 9833, 9834, 9835 }, -- Moonfire
        { school = "Nature", every = 2, lasts = 12, 5570, 24974, 24975, 24976, 24977 }, -- Insect Swarm
        { school = "Physical", every = 3, lasts = 9, 1822, 1823, 1824, 9904 }, -- Rake
        { school = "Physical", every = 2, lasts = 12, 1079, 9492, 9493, 9752, 9894, 9896 }, -- Rip
    },
    HUNTER = {
        { school = "Nature", every = 3, lasts = 15, travels = true, 1978, 13549, 13550, 13551, 13552, 13553, 13554, 13555, 25295 }, -- Serpent Sting
    },
    MAGE = {
        { school = "Fire", every = 3, lasts = 12, travels = true, 11366, 12505, 12522, 12523, 12524, 12525, 12526, 18809 }, -- Pyroblast
    },
    ROGUE = {
        { school = "Physical", every = 3, lasts = 18, 703, 8631, 8632, 8633, 11289, 11290 }, -- Garrote
        { school = "Nature", every = 3, lasts = 12, 2818, 2819, 11353, 11354, 25349 }, -- Deadly Poison
        { school = "Physical", every = 2, lasts = 16, varies = true, 1943, 8639, 8640, 11273, 11274, 11275 }, -- Rupture
    },
    WARRIOR = {
        { school = "Physical", every = 3, lasts = 21, 772, 6546, 6547, 6548, 11572, 11573, 11574 }, -- Rend
    },
    SHAMAN = {
        { school = "Fire", every = 3, lasts = 12, 8050, 8052, 8053, 10447, 10448, 29228 }, -- Flame Shock
    },
}

-- Other debuffs of each class by school, because the game does not tell addons the school of a debuff. Only used for
-- colour: one that is missing here is still listed, in the general debuff colour. ns.LearnSchools adds to it.
-- Ids from 400000 up are Forever's own.
local DEBUFFS = {
    WARLOCK = {
        Shadow = Set(
            702, 1108, 6205, 7646, 11707, 11708, 704, 7658, 7659, 11717,      -- Curse of Weakness, Curse of Recklessness
            1714, 11719, 1490, 11721, 11722, 17862, 17937, 18223, 603,        -- Curses of Tongues, Elements, Shadow, Exhaustion, Doom
            689, 699, 709, 7651, 11699, 11700, 5138, 6226, 11703, 11704,      -- Drain Life, Drain Mana
            1120, 8288, 8289, 11675, 17794, 17797, 17798, 17799, 17800,       -- Drain Soul, Shadow Vulnerability
            440892, 1311676, 1311677, 1311680, 17877,                         -- Curse of the Elements, Shadowburn
            1293695, 1293696, 1293697, 1293698, 1316697                       -- Demonic Brand, Wrack
        ),
    },
    PRIEST = {
        Shadow = Set(
            15407, 17311, 17312, 17313, 17314, 18807, 15286, 15258,           -- Mind Flay, Vampiric Embrace, Shadow Weaving
            453, 8192, 10953, 15487                                           -- Mind Soothe, Silence
        ),
    },
    DRUID = {
        Nature = Set(
            770, 778, 9749, 9907, 16857, 17390, 17391, 17392,                 -- Faerie Fire
            16914, 17401, 17402                                               -- Hurricane
        ),
        Physical = Set(
            99, 1735, 9490, 9747, 9898,                                       -- Demoralizing Roar
            9007, 9824, 9826, 1328616, 1328617                                -- Pounce Bleed, Lacerate
        ),
    },
    HUNTER = {
        Arcane = Set(1130, 14323, 14324, 14325),                              -- Hunter's Mark
        Fire = Set(13797, 14298, 14299, 14300, 14301, 13812, 14314, 14315),   -- Immolation Trap, Explosive Trap
        Frost = Set(13810),                                                   -- Frost Trap
        Nature = Set(3043, 14275, 14276, 14277, 3034, 14279, 14280),          -- Scorpid Sting, Viper Sting
        Physical = Set(2974, 14267, 14268, 5116),                             -- Wing Clip, Concussive Shot
    },
    MAGE = {
        Fire = Set(
            133, 143, 145, 3140, 8400, 8401, 8402, 10148, 10149, 10150, 10151, 25306, -- Fireball
            2120, 2121, 8422, 8423, 10215, 10216,                             -- Flamestrike
            11113, 13018, 13019, 13020, 13021, 12654, 412545, 22959,          -- Blast Wave, Ignite, Fire Vulnerability
            1237313                                                           -- Frostfire Bolt, which is Frost as well
        ),
        Frost = Set(
            116, 205, 837, 7322, 8406, 8407, 8408, 10179, 10180, 10181, 25304, -- Frostbolt
            120, 8492, 10159, 10160, 10161, 12484, 12485, 12486, 7321, 12579  -- Cone of Cold, Blizzard, Chilled, Winter's Chill
        ),
    },
    PALADIN = {
        Holy = Set(
            21183, 20188, 20300, 20301, 20302, 20303, 20184,                  -- Judgement of the Crusader, of Justice
            20185, 20344, 20345, 20346, 20186, 20354, 20355                   -- Judgement of Light, of Wisdom
        ),
    },
    ROGUE = {
        Nature = Set(
            3409, 11201, 5760, 8692, 11398, 13218, 13222, 13223, 13224        -- Crippling, Mind-numbing and Wound Poison
        ),
        Physical = Set(
            8647, 8649, 8650, 11197, 11198, 16511, 17347, 17348,              -- Expose Armor, Hemorrhage
            1316709, 1325756, 1325757, 1325758                                -- Death Mark
        ),
    },
    SHAMAN = {
        Frost = Set(8056, 8058, 10472, 10473),                                -- Frost Shock
        Nature = Set(3600, 17364),                                            -- Earthbind, Stormstrike
    },
    WARRIOR = {
        Physical = Set(
            7386, 7405, 8380, 11596, 11597, 1715, 7372, 7373, 12323,          -- Sunder Armor, Hamstring, Piercing Howl
            1160, 6190, 11554, 11555, 11556, 6343, 8198, 8204, 8205, 11580, 11581, -- Demoralizing Shout, Thunder Clap
            12294, 21551, 21552, 21553, 12721                                 -- Mortal Strike, Deep Wounds
        ),
    },
}

ns.taunts = Set(
    355, 1161,                             -- Taunt, Challenging Shout
    694, 7400, 7402, 20559, 20560,         -- Mocking Blow
    6795, 5209,                            -- Growl, Challenging Roar
    17735, 17750, 17751, 17752,            -- Suffering
    31790, 62124                           -- Righteous Defense, Hand of Reckoning
)

-- Can last 10 seconds or more: these get the nameplate mark.
ns.longCrowdControl = Set(
    6770, 2070, 11297, 2094,                                                  -- Sap, Blind
    118, 12824, 12825, 12826, 28271, 28272,                                   -- Polymorph
    5782, 6213, 6215, 5484, 17928, 710, 18647, 6358,                          -- Fear, Howl of Terror, Banish, Seduction
    9484, 9485, 10955, 605, 10911, 10912,                                     -- Shackle Undead, Mind Control
    3355, 14308, 14309, 19386, 24132, 24133, 1513, 14326, 14327,              -- Freezing Trap, Wyvern Sting, Scare Beast
    2637, 18657, 18658, 339, 1062, 5195, 5196, 9852, 9853,                    -- Hibernate, Entangling Roots
    2878, 5627, 10326                                                         -- Turn Undead
)

-- Whose crowd control is whose, pets included, because the game does not tell addons who cast a debuff.
-- The game flags most crowd control itself. The list also catches spells it might leave unflagged.
ns.crowdControlByClass = {
    DRUID = Set(
        2637, 18657, 18658, 339, 1062, 5195, 5196, 9852, 9853,                -- Hibernate, Entangling Roots
        5211, 6798, 8983, 9005, 9823, 9827, 19675                             -- Bash, Pounce, Feral Charge
    ),
    HUNTER = Set(
        3355, 14308, 14309, 19386, 24132, 24133, 1513, 14326, 14327,          -- Freezing Trap, Wyvern Sting, Scare Beast
        19503, 24394                                                          -- Scatter Shot, Intimidation
    ),
    MAGE = Set(
        118, 12824, 12825, 12826, 28271, 28272,                               -- Polymorph
        122, 865, 6131, 10230, 12494, 12355                                   -- Frost Nova, Frostbite, Impact
    ),
    PALADIN = Set(
        2878, 5627, 10326, 853, 5588, 5589, 10308, 20066                      -- Turn Undead, Hammer of Justice, Repentance
    ),
    PRIEST = Set(
        9484, 9485, 10955, 605, 10911, 10912,                                 -- Shackle Undead, Mind Control
        8122, 8124, 10888, 10890, 15269                                       -- Psychic Scream, Blackout
    ),
    ROGUE = Set(
        6770, 2070, 11297, 2094, 1776, 1777, 8629, 11285, 11286,              -- Sap, Blind, Gouge
        408, 8643, 1833                                                       -- Kidney Shot, Cheap Shot
    ),
    WARLOCK = Set(
        5782, 6213, 6215, 5484, 17928, 710, 18647, 6358,                      -- Fear, Howl of Terror, Banish, Seduction
        6789, 17925, 17926                                                    -- Death Coil
    ),
    WARRIOR = Set(
        5246, 7922, 20253, 20614, 20615, 12809                                -- Intimidating Shout, Charge, Intercept, Concussion Blow
    ),
}
ns.crowdControl = {}
for _, spells in pairs(ns.crowdControlByClass) do
    for id in pairs(spells) do ns.crowdControl[id] = true end
end

local _, class = UnitClass("player")
ns.ticking = TICKING[class] or {}
ns.debuffsBySchool = DEBUFFS[class] or {}
ns.classSchools = {} -- the schools the settings show
for school in pairs(ns.debuffsBySchool) do ns.classSchools[school] = true end
for _, spell in ipairs(ns.ticking) do
    ns.classSchools[spell.school] = true
    spell.ids = {}
    for _, id in ipairs(spell) do spell.ids[id] = true end
end

-- Seconds the player's highest known rank lasts.
-- shortcut: assumes that rank is the one cast, revisit if downranked marks matter.
function ns.SpellLasts(spell)
    for i = #spell, 1, -1 do
        if C_SpellBook.IsSpellKnown(spell[i]) then
            local description = C_Spell.GetSpellDescription(spell[i])
            -- Other languages do not match and use the listed length.
            local seconds = description and not issecretvalue(description) and description:match("over (%d+) sec")
            return tonumber(seconds) or spell.lasts
        end
    end
    return spell.lasts
end
