local _, ns = ...

-- Keeps enemies in the order they joined the fight. `order` is updated in place.
-- `eligible` maps a unit token to "npc" or "player". Returns the units to show, best first.
function ns.UpdateRoster(order, eligible, tokens, max, playersFirst)
    local listed = {}
    for i = #order, 1, -1 do
        if eligible[order[i]] then
            listed[order[i]] = true
        else
            table.remove(order, i)
        end
    end
    for _, unit in ipairs(tokens) do
        if eligible[unit] and not listed[unit] then order[#order + 1] = unit end
    end

    local shown = {}
    local function Add(kind)
        for _, unit in ipairs(order) do
            if #shown < max and (not kind or eligible[unit] == kind) then shown[#shown + 1] = unit end
        end
    end
    if playersFirst then
        Add("player")
        Add("npc")
    else
        Add()
    end
    return shown
end
