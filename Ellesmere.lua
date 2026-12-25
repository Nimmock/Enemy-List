local addonName, ns = ...

-- Optional EllesmereUI support. RegisterSkin is its documented interface for other addons. The Unlock Mode calls
-- are not documented, so they are guarded; without them the list is moved with its own drag handle.

-- True once EllesmereUI has handed over its skin: installed, enabled and running. Only then do its settings work.
function ns.EllesmereActive() return ns.skin ~= nil end

function ns.ConnectEllesmere()
    local EUI = EllesmereUI
    if not EUI then return end

    if EUI.RegisterSkin then
        EUI.RegisterSkin(addonName, function(skin)
            ns.skin = skin
            skin.OnLooksChanged(ns.QueueRefresh)
            ns.QueueRefresh()
        end)
    end

    if not (EUI.RegisterUnlockElements and EUI.MakeUnlockElement and EUI.RegisterUnlockModeListener) then return end
    EUI:RegisterUnlockElements({
        EUI.MakeUnlockElement({
            key = "EnemyList",
            label = "Enemy List",
            group = "Enemy List",
            order = 900,
            noResize = true,
            getFrame = function() return ns.list end,
            getSize = function() return ns.list:GetSize() end,
            savePos = function(_, point, relPoint, x, y)
                ns.db.position = { point = point, relPoint = relPoint or point, x = x, y = y }
                if not EUI._unlockActive then ns.ApplyPosition() end
            end,
            loadPos = function()
                local pos = ns.db.position
                return pos and { point = pos.point, relPoint = pos.relPoint, x = pos.x, y = pos.y }
            end,
            clearPos = function() ns.db.position = nil end,
            applyPos = ns.ApplyPosition,
        }),
    }, addonName)
    EUI:RegisterUnlockModeListener(addonName, function(active)
        ns.moverActive = active
        ns.UpdateList()
    end)
end
