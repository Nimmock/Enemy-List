local _, ns = ...

-- Whether an enemy is still needed for one of the player's quests, to kill or for an item it drops.
-- The game's own tooltip data says so for some; Questie, when installed, knows which enemies drop what.
-- In combat the game may hide both, so the last answer for each enemy name is kept.

local answers = {} -- enemy name -> { needed =, version = }
local version = 0

-- Returns true, false, or nil when the game hides the answer.
local function TooltipSaysNeeded(unit)
    local info = C_TooltipInfo.GetUnit(unit)
    if issecretvalue(info) or not info or not info.lines then return end
    local lineType = Enum.TooltipDataLineType
    local questID
    for _, line in ipairs(info.lines) do
        if issecretvalue(line.type) then return end
        if line.type == lineType.QuestTitle then
            questID = line.id
        elseif line.type == lineType.QuestObjective then
            if issecretvalue(line.completed) or issecretvalue(questID) then return end
            -- Party members' quests are listed too.
            if line.completed == false and (not questID or C_QuestLog.IsOnQuest(questID)) then return true end
        end
    end
    return false
end

local function QuestieSaysNeeded(unit)
    if not (Questie and Questie.API and Questie.API.isReady) then return false end
    local guid = UnitGUID(unit)
    if issecretvalue(guid) then return end
    return guid ~= nil and Questie.API.GetQuestObjectiveIconForUnit(guid) ~= nil
end

local function Ask(unit)
    local game = TooltipSaysNeeded(unit)
    if game then return true end
    local questie = QuestieSaysNeeded(unit)
    if questie then return true end
    if game == false and questie == false then return false end
end

function ns.IsQuestEnemy(unit)
    if UnitIsPlayer(unit) then return false end
    local name = UnitName(unit)
    if issecretvalue(name) or not name then return Ask(unit) == true end
    local answer = answers[name]
    if not answer then
        answer = { needed = false }
        answers[name] = answer
    end
    if answer.version ~= version then
        local needed = Ask(unit)
        if needed ~= nil then answer.needed, answer.version = needed, version end
    end
    return answer.needed
end

-- Quest progress changed, so every answer has to be asked for again.
function ns.QuestsChanged()
    version = version + 1
    ns.QueueUpdate()
end

function ns.ConnectQuestie()
    if not (Questie and Questie.API and Questie.API.RegisterForQuestUpdates) then return end
    Questie.API.RegisterForQuestUpdates(ns.QuestsChanged)
    Questie.API.RegisterOnReady(ns.QuestsChanged)
end
