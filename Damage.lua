local _, ns = ...

-- Works out how much damage the player's own damage over time spells still have to deal to each enemy.
-- In combat the game hides debuffs, health and damage amounts. It still reports the player's own casts, the damage
-- in a spell's description, and that a hit of some school landed on an enemy. So each cast starts a countdown, and
-- hits at the expected times confirm that the spell is still ticking.
-- When unsure it counts less, so a mark comes late rather than wrongly.
-- shortcut: reads English descriptions only and leaves out critical ticks and rogue poisons, revisit if marks come late.

local WINDOW = 0.45 -- seconds a tick may be off from its expected time
local TRAVEL = 1.5 -- how much later the first tick of a projectile may come
local OUTCOME = 0.5 -- a resist this close to a cast may belong to it
local PHYSICAL, SHADOW = 1, 32
local SCHOOLS = { Holy = 2, Fire = 4, Nature = 8, Frost = 16, Shadow = SHADOW, Arcane = 64 }
local SPELL_AVOIDED = { RESIST = true, IMMUNE = true, EVADE = true, REFLECT = true }
local MELEE_AVOIDED = { MISS = true, DODGE = true, PARRY = true, DEFLECT = true, IMMUNE = true, EVADE = true }

local enemies = {} -- nameplate unit -> { unit =, guid =, effects = { spell name -> effect } }
local byGuid = {} -- the same tables, so an enemy whose nameplate comes back keeps its effects
local casts = {} -- cast id -> { enemy =, points =, at = }
local spellsByName

-- By name, so ranks missing from the spell list still count.
local function FindSpell(spellID)
    if not spellsByName then
        spellsByName = {}
        for _, spell in ipairs(ns.ticking) do
            for _, id in ipairs(spell) do
                local name = C_Spell.GetSpellName(id)
                if name then spellsByName[name] = spell end
            end
        end
    end
    local name = C_Spell.GetSpellName(spellID)
    if name and not issecretvalue(name) then return spellsByName[name], name end
end

-- Returns the total damage over time, how long it lasts and its school, or nothing.
local function ReadDescription(text, points)
    text = text:gsub("(%d),(%d%d%d)", "%1%2")

    -- Rupture: "1 point: 25 damage over 8 secs, 2 points: ..."
    local total, lasts
    for count, amount, seconds in text:gmatch("(%d+) points?%s*:%s*(%d+) damage over (%d+) sec") do
        if not total or tonumber(count) <= points then total, lasts = amount, seconds end
    end
    if total then return tonumber(total), tonumber(lasts), PHYSICAL end

    -- The last one, because Immolate names its direct damage first.
    local words
    for amount, between, seconds in text:gmatch("(%d+)%s*([%a ]-)%s*damage over (%d+) sec") do
        total, words, lasts = amount, between, seconds
    end
    if total then
        local school = PHYSICAL
        for word in words:gmatch("%a+") do school = SCHOOLS[word] or school end
        return tonumber(total), tonumber(lasts), school
    end

    -- Siphon Life: "Transfers 15 health from the target to the caster every 3 sec. Lasts 30 sec."
    local amount, every = text:match("(%d+) health.-every (%d+) sec")
    lasts = text:match("[Ll]asts (%d+) sec")
    if amount and lasts then
        return tonumber(amount) * math.floor(tonumber(lasts) / tonumber(every) + 0.5), tonumber(lasts), SHADOW
    end
end

-- Finds the schools of spells the player knows that are not in the spell lists, such as Forever's own spells and
-- ranks: from a listed spell of the same name, or else from the damage over time in the description.
-- shortcut: runs at login only, so a spell learned later gets its colour after a reload, revisit if that confuses.
function ns.LearnSchools()
    local schoolByName, listed = {}, {}
    local function List(id, school)
        listed[id] = true
        local name = school and C_Spell.GetSpellName(id)
        if name then schoolByName[name] = school end
    end
    for id in pairs(ns.crowdControl) do List(id) end
    for id in pairs(ns.taunts) do List(id) end
    for _, spell in ipairs(ns.ticking) do
        for _, id in ipairs(spell) do List(id, spell.school) end
    end
    for school, spells in pairs(ns.debuffsBySchool) do
        for id in pairs(spells) do List(id, school) end
    end

    local player = Enum.SpellBookSpellBank.Player
    for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
        local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
        for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
            local item = C_SpellBook.GetSpellBookItemInfo(slot, player)
            local id = item and not item.isPassive and item.spellID
            if id and not listed[id] then
                local school = schoolByName[item.name]
                local text = C_Spell.GetSpellDescription(id)
                if not school and text and not issecretvalue(text) and not text:find("^Heals") then
                    local _, _, mask = ReadDescription(text, 1)
                    if mask == PHYSICAL then school = "Physical" end
                    for name, value in pairs(SCHOOLS) do
                        if value == mask then school = name end
                    end
                end
                if school then
                    ns.debuffsBySchool[school] = ns.debuffsBySchool[school] or {}
                    ns.debuffsBySchool[school][id] = true
                    ns.classSchools[school] = true
                end
            end
        end
    end
end

local function EffectDamage(effect, now)
    if effect.doubtful then return 0 end
    local since = now - effect.start
    -- Two ticks in a row that did not land: it was resisted, removed or broken.
    if since > (effect.seen + 2) * effect.every + WINDOW + effect.travel then return 0 end
    return math.max(0, effect.ticks - math.floor(since / effect.every)) * effect.perTick
end

local function EnemyDamage(enemy)
    local now, total = GetTime(), 0
    for _, effect in pairs(enemy.effects) do total = total + EffectDamage(effect, now) end
    return total
end

function ns.DamageLeft(unit)
    return enemies[unit] and EnemyDamage(enemies[unit]) or 0
end

-- Nameplates ----------------------------------------------------------------------------------------------

function ns.TrackEnemy(unit)
    local guid = UnitGUID(unit)
    if issecretvalue(guid) then guid = nil end
    local enemy = guid and byGuid[guid] or { guid = guid, effects = {} }
    enemy.unit = unit
    enemies[unit] = enemy
    if guid then byGuid[guid] = enemy end
    -- Ticks could not be seen while the nameplate was gone.
    for _, effect in pairs(enemy.effects) do
        effect.seen = math.max(effect.seen, math.floor((GetTime() - effect.start) / effect.every))
    end
end

function ns.UntrackEnemy(unit)
    enemies[unit] = nil
end

function ns.ForgetFinished()
    for guid, enemy in pairs(byGuid) do
        if enemies[enemy.unit] ~= enemy and EnemyDamage(enemy) == 0 then byGuid[guid] = nil end
    end
end

-- Casts ---------------------------------------------------------------------------------------------------

local function EnemyOf(unit)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if not plate then return end
    for token, enemy in pairs(enemies) do
        if C_NamePlate.GetNamePlateForUnit(token) == plate then return enemy end
    end
end

-- The game only names the target of a cast, so focus and mouseover casts are recognised by that name.
local function CastTarget(name)
    local named = not issecretvalue(name) and name ~= nil and name ~= ""
    for _, unit in ipairs({ "target", "focus", "mouseover", "softenemy" }) do
        if UnitExists(unit) and UnitCanAttack("player", unit) and not UnitIsDead(unit) then
            local unitName = UnitName(unit)
            if not named or issecretvalue(unitName) or unitName == name then return EnemyOf(unit) end
        end
    end
end

local function ComboPoints()
    local points = UnitPower("player", Enum.PowerType.ComboPoints)
    if issecretvalue(points) then return 1 end
    return math.max(1, points or 1)
end

-- Combo points are spent by the time the cast succeeds, so they are read here.
function ns.CastSent(unit, targetName, castID)
    if unit ~= "player" or issecretvalue(castID) then return end
    local now = GetTime()
    for id, cast in pairs(casts) do
        if now - cast.at > 15 then casts[id] = nil end -- never finished
    end
    casts[castID] = { enemy = CastTarget(targetName), points = ComboPoints(), at = now }
end

-- White hits and pets miss too. Only a miss in the spell's own school is certain to be the spell's. After one that
-- may be, physical or without a school, the effect counts only once it has ticked.
local function Avoided(enemy, name, effect, avoided)
    if effect.school ~= PHYSICAL and avoided.school == effect.school then
        enemy.effects[name] = effect.previous
    elseif avoided.school <= PHYSICAL and (effect.school == PHYSICAL and MELEE_AVOIDED or SPELL_AVOIDED)[avoided.action] then
        effect.doubtful = true
    end
end

function ns.CastSucceeded(unit, castID, spellID)
    if unit ~= "player" or issecretvalue(castID) or issecretvalue(spellID) then return end
    local cast = casts[castID]
    casts[castID] = nil
    local enemy = cast and cast.enemy
    if not enemy then return end
    local spell, name = FindSpell(spellID)
    local text = spell and C_Spell.GetSpellDescription(spellID)
    if not text or issecretvalue(text) then return end
    local total, lasts, school = ReadDescription(text, cast.points)
    if not total then return end

    local now = GetTime()
    local ticks = math.max(1, math.floor(lasts / spell.every + 0.5))
    local previous = enemy.effects[name]
    if previous then previous.previous = nil end
    local effect = { start = now, every = spell.every, ticks = ticks, perTick = total / ticks, school = school,
        seen = 0, travel = spell.travels and TRAVEL or 0, previous = previous }
    enemy.effects[name] = effect
    if enemy.avoided and now - enemy.avoided.at <= OUTCOME then Avoided(enemy, name, effect, enemy.avoided) end

    local function Changed()
        if enemies[enemy.unit] == enemy then ns.DamageChanged(enemy.unit) end
    end
    Changed()
    for i = 1, ticks do C_Timer.After(i * spell.every + 0.05, Changed) end
end

-- Hits and misses on enemies, from anyone. The amount is hidden, but not the school.
function ns.UnitCombat(unit, action, _, _, school)
    local enemy = enemies[unit]
    if not enemy or issecretvalue(action) or issecretvalue(school) then return end
    local now = GetTime()
    if SPELL_AVOIDED[action] or MELEE_AVOIDED[action] then
        enemy.avoided = { at = now, action = action, school = school }
        for name, effect in pairs(enemy.effects) do
            if effect.seen == 0 and now - effect.start <= OUTCOME then Avoided(enemy, name, effect, enemy.avoided) end
        end
    else
        for _, effect in pairs(enemy.effects) do
            if effect.school == school then
                local since = now - effect.start
                local tick = math.floor(since / effect.every + 0.5)
                if effect.seen == 0 and since >= effect.every - WINDOW and since <= effect.every + WINDOW + effect.travel then
                    effect.start, effect.seen, effect.doubtful = now - effect.every, 1, nil
                elseif tick >= 1 and tick <= effect.ticks and math.abs(since - tick * effect.every) <= WINDOW then
                    effect.seen, effect.doubtful = tick, nil
                end
            end
        end
    end
    ns.DamageChanged(unit)
end
