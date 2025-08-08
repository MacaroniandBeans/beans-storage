local QBCore = exports['qb-core']:GetCoreObject()
local ped = nil
local model = `cs_bankman`

-- Spawn storage ped
local function spawnStoragePed()
    if DoesEntityExist(ped) then return end
    lib.requestModel(model)
    ped = CreatePed(0, model, Config.PedLocation.xyz, Config.PedLocation.w, false, true)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)

    exports.ox_target:addLocalEntity(ped, {
        {
            name = 'storage_purchase',
            icon = 'fa-solid fa-warehouse',
            label = 'Storage Options',
            event = 'storage:client:openMenu'
        }
    })
end

-- Despawn storage ped
local function despawnStoragePed()
    if ped and DoesEntityExist(ped) then
        exports.ox_target:removeLocalEntity(ped)
        DeleteEntity(ped)
        ped = nil
    end
end

-- Zone to spawn/despawn ped
lib.zones.sphere({
    coords = Config.PedLocation.xyz,
    radius = 40.0,
    debug = false,
    inside = function()
        spawnStoragePed()
    end,
    onExit = function()
        despawnStoragePed()
    end
})

-- Open menu to select unit
RegisterNetEvent('storage:client:openMenu', function()
    lib.callback('storage:server:getAvailableUnits', false, function(units)
        if not units or #units == 0 then
            lib.notify({
                title = 'Storage',
                description = 'No units available at this time.',
                type = 'error'
            })
            return
        end

        local options = {}
        for _, unit in ipairs(units) do
            table.insert(options, {
                title = ('Unit #%s'):format(unit.unit_id),
                description = ('Buy-in: $%s | Rent: $%s/week'):format(Config.PurchaseCost, Config.WeeklyRent),
                icon = 'warehouse',
                onSelect = function()
                    TriggerServerEvent('storage:server:purchaseUnit', unit.unit_id)
                end
            })
        end

        lib.registerContext({
            id = 'storage_units_menu',
            title = 'Available Storage Units',
            options = options
        })

        lib.showContext('storage_units_menu')
    end)
end)

-- Access granted / unlocked stash
RegisterNetEvent('storage:client:setAccess', function(unitId, stashId)
    lib.notify({
        title = 'Storage',
        description = ('You now have access to unit #%s.'):format(unitId),
        type = 'success'
    })
end)
