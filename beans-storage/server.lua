
-- server.lua
local QBCore = exports['qb-core']:GetCoreObject()

lib.callback.register('storage:server:getAvailableUnits', function()
    local result = exports.oxmysql:query_async('SELECT unit_id FROM storage_units WHERE owner_citizenid IS NOT NULL') or {}
    local available = {}

    for unitId, unitData in pairs(Config.StorageUnits) do
        local taken = false
        for _, row in ipairs(result) do
            if row.unit_id == unitId then
                taken = true
                break
            end
        end
        if not taken then
            table.insert(available, { unit_id = unitId })
        end
    end

    return available
end)

RegisterNetEvent('storage:server:purchaseUnit', function(unitId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local citizenid = Player.PlayerData.citizenid
    local unit = Config.StorageUnits[unitId]
    if not unit then return end

    -- Check if already owned
    local existing = exports.oxmysql:singleSync('SELECT owner_citizenid FROM storage_units WHERE unit_id = ?', {unitId})
    if existing and existing.owner_citizenid then
        TriggerClientEvent('ox_lib:notify', src, {
            title = 'Storage',
            description = 'That unit is already owned.',
            type = 'error'
        })
        return
    end

    -- Check if they can afford it
    if not Player.Functions.RemoveMoney('bank', Config.PurchaseCost, "storage-purchase") then
        TriggerClientEvent('ox_lib:notify', src, {
            title = 'Storage',
            description = 'Not enough money in your bank.',
            type = 'error'
        })
        return
    end

    -- Define stashId now
    local stashId = 'storage_' .. unitId .. '_' .. citizenid
    exports.ox_inventory:RegisterStash(stashId, "Storage Unit #" .. unitId, Config.StashSize.slots, Config.StashSize.weight)

    -- Insert into DB
    exports.oxmysql:insert('INSERT INTO storage_units (unit_id, owner_citizenid, stash_id, door_id, last_paid, locked) VALUES (?, ?, ?, ?, NOW(), false)', {
        unitId, citizenid, stashId, unit.door
    })

    -- Unlock door initially
    TriggerEvent('ox_doorlock:setState', unit.door, false)

    -- Allow them to lock/unlock the door
exports.ox_doorlock:addUserToDoor(unit.door, {
    type = 'citizenid',
    identifier = citizenid
})


    -- Notify and send access
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Storage',
        description = ('Storage unit #%s purchased!'):format(unitId),
        type = 'success'
    })

    TriggerClientEvent('storage:client:setAccess', src, unitId, stashId)
end)


RegisterNetEvent('storage:server:payLateFee', function(unitId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local citizenid = Player.PlayerData.citizenid
    local unit = exports.oxmysql:singleSync('SELECT * FROM storage_units WHERE unit_id = ?', {unitId})

    if not unit or unit.owner_citizenid ~= citizenid then return end

    if not unit.locked then
        TriggerClientEvent('ox_lib:notify', src, {
            title = 'Storage',
            description = 'This unit is already unlocked.',
            type = 'info'
        })
        return
    end

    if not Player.Functions.RemoveMoney('bank', Config.LateFee, "storage-latefee") then
        TriggerClientEvent('ox_lib:notify', src, {
            title = 'Storage',
            description = 'Insufficient funds for late fee.',
            type = 'error'
        })
        return
    end

    exports.oxmysql:execute('UPDATE storage_units SET locked = false, last_paid = NOW() WHERE unit_id = ?', {unitId})

    TriggerClientEvent('ox_lib:notify', src, {
        title = 'Storage',
        description = ('Late fee paid. Unit #%s unlocked.'):format(unitId),
        type = 'success'
    })
end)

CreateThread(function()
    while true do
        local overdueUnits = exports.oxmysql:query_async([[
            SELECT unit_id, owner_citizenid, last_paid, locked
            FROM storage_units
            WHERE NOW() > DATE_ADD(last_paid, INTERVAL 7 DAY)
        ]]) or {}

        for _, row in ipairs(overdueUnits) do
            local daysSinceLastPaid = exports.oxmysql:scalarSync([[
                SELECT DATEDIFF(NOW(), last_paid) FROM storage_units WHERE unit_id = ?
            ]], {row.unit_id})

            for _, id in pairs(GetPlayers()) do
                local Player = QBCore.Functions.GetPlayer(tonumber(id))
                if Player and Player.PlayerData.citizenid == row.owner_citizenid then
                    if not row.locked then
                        exports.oxmysql:execute('UPDATE storage_units SET locked = true WHERE unit_id = ?', {row.unit_id})
                        TriggerClientEvent('ox_lib:notify', Player.PlayerData.source, {
                            title = 'Storage Locked',
                            description = ('Unit #%s is now locked due to non-payment.'):format(row.unit_id),
                            type = 'error'
                        })
                    end
                    break
                end
            end

            -- Hard delete if still unpaid after configured days
            if tonumber(daysSinceLastPaid) >= Config.DeleteAfterDays then
                exports.oxmysql:execute('DELETE FROM storage_units WHERE unit_id = ?', {row.unit_id})
            end
        end

        Wait(Config.PaymentCheckInterval)
    end
end)