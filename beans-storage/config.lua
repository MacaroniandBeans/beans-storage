Config = {}

Config.StorageUnits = {
    -- Unit ID = {coords, door ID, stash coords}
    ["unit_24"] = {
        door = 1034, -- ox_doorlock door ID
        coords = vector3(1230.376, -3161.622, 8.169),
        stashCoords = vec3(112.1, -1006.0, 29.4),
    },
     ["unit_23"] = {
        door = 1035,
        coords = vector3(1230.426, -3165.977, 8.169),
        stashCoords = vec3(115.9, -1004.0, 29.4),
    }, 
}

Config.PedLocation = vector4(1219.895, -3172.344, 7.169, 173.822)
Config.StashSize = {slots = 30, weight = 100000}


Config.WeeklyRent = 500        -- Weekly fee
Config.PurchaseCost = 1500        -- Initial purchase cost
Config.LateFee = 250              -- Fee to unlock if overdue
Config.DeleteAfterDays = 14       -- Days after overdue before deletion
-- Rent check interval
Config.PaymentCheckInterval = 10 * 60000 -- every 10 min (for testing, change to 1hr+ later)

