local L = Bridge.Locale.create(cache.resource)
L.load(Config.Language or Bridge.Config.Language)

local item = Config.KeyItem

local function trim(plate)
    return type(plate) == 'string' and plate:match('^%s*(.-)%s*$') or ''
end

local function stamp(key)
    return key.metadata and tonumber(key.metadata.timestamp) or 0
end

local function keySlots(src, plate)
    return Bridge.Inventory.searchSlots(src, item, { plate = plate }) or {}
end

local function removeOwnKeys(src, plate)
    for _, key in pairs(keySlots(src, plate)) do
        Bridge.Inventory.removeItem(src, item, 1, key.metadata, key.slot)
    end
end

local function removeKeys(plate)
    plate = trim(plate)
    for _, id in ipairs(GetPlayers()) do
        removeOwnKeys(tonumber(id), plate)
    end
end

local function createKeys(src, plate)
    plate = trim(plate)
    if plate == '' then return false end
    removeKeys(plate)
    return Bridge.Inventory.addItem(src, item, 1, { plate = plate, timestamp = os.time() }) ~= false
end

local function vehicleAccess(src, plate, engine)
    if not (Bridge.Vehicles and Bridge.Vehicles.getOwned) then return engine and Config.UnownedEngine end
    local vehicle = Bridge.Vehicles.getOwned(plate)
    if not vehicle then return engine and Config.UnownedEngine end
    if Config.OwnerAccess and vehicle.owner and vehicle.owner == Bridge.Framework.getUniqueId(src) then
        createKeys(src, plate)
        return true
    end
    if Config.JobAccess and vehicle.job then
        local job = Bridge.Framework.getPlayerJob(src)
        return job ~= nil and job.name == vehicle.job
    end
    return false
end

local function hasKeys(src, plate, engine)
    plate = trim(plate)
    local mine = keySlots(src, plate)
    if #mine == 0 then return vehicleAccess(src, plate, engine) end

    local best = 0
    for _, key in pairs(mine) do best = math.max(best, stamp(key)) end
    if best == 0 then
        removeOwnKeys(src, plate)
        best = os.time()
        Bridge.Inventory.addItem(src, item, 1, { plate = plate, timestamp = best })
        mine = keySlots(src, plate)
    end

    local center = GetEntityCoords(GetPlayerPed(src))
    for _, id in ipairs(GetPlayers()) do
        local player = tonumber(id)
        if player ~= src and #(GetEntityCoords(GetPlayerPed(player)) - center) <= 30.0 then
            for _, key in pairs(keySlots(player, plate)) do
                if stamp(key) > best then
                    removeOwnKeys(src, plate)
                    return false
                end
            end
        end
    end

    for _, key in pairs(mine) do
        if stamp(key) < best then
            Bridge.Inventory.removeItem(src, item, 1, key.metadata, key.slot)
        end
    end
    return true
end

local function vehicleFromNet(netId)
    netId = tonumber(netId)
    local vehicle = netId and NetworkGetEntityFromNetworkId(netId) or 0
    if vehicle == 0 or not DoesEntityExist(vehicle) then return end
    return vehicle, netId
end

local function near(src, entity, distance)
    return #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(entity)) <= distance
end

local function isAdmin(src)
    return IsPlayerAceAllowed(src, Config.AdminAce)
end

local function log(src, title, message)
    if Config.Webhook ~= '' then
        Bridge.Logs.Send(src, title, message, Config.Webhook)
    end
end

local function setLock(vehicle, netId, lock)
    if lock == nil then lock = GetVehicleDoorLockStatus(vehicle) <= 1 end
    SetVehicleDoorsLocked(vehicle, lock and 2 or 1)
    for _, player in ipairs(lib.getNearbyPlayers(GetEntityCoords(vehicle), 50.0)) do
        TriggerClientEvent('npk-carkeys:lockEffect', player.id, netId)
    end
    return lock and 'locked' or 'unlocked'
end

Bridge.Callback.register('npk-carkeys:toggleLocks', function(src, netIds, fallbackId)
    if type(netIds) ~= 'table' then netIds = {} end
    for i = 1, math.min(#netIds, 32) do
        local vehicle, netId = vehicleFromNet(netIds[i])
        if vehicle and near(src, vehicle, Config.LockDistance + 5.0) then
            local plate = trim(GetVehicleNumberPlateText(vehicle))
            if #keySlots(src, plate) > 0 then
                if not hasKeys(src, plate) then return 'nokeys' end
                return setLock(vehicle, netId), plate
            end
        end
    end
    local vehicle, netId = vehicleFromNet(fallbackId)
    if not vehicle or not near(src, vehicle, Config.LockDistance + 5.0) then return end
    local plate = trim(GetVehicleNumberPlateText(vehicle))
    if not hasKeys(src, plate) then return 'nokeys' end
    return setLock(vehicle, netId), plate
end)

local remoteActions = { lock = true, unlock = true, trunk = true, engine = true, lights = true, horn = true, find = true }

Bridge.Callback.register('npk-carkeys:remote', function(src, netId, action)
    local vehicle
    vehicle, netId = vehicleFromNet(netId)
    if not vehicle or not remoteActions[action] then return false end
    if action ~= 'find' and not near(src, vehicle, Config.KeyUI.range + 5.0) then return false end
    local plate = trim(GetVehicleNumberPlateText(vehicle))
    if not hasKeys(src, plate, action == 'engine') then return false end
    if action == 'lock' or action == 'unlock' then
        return setLock(vehicle, netId, action == 'lock')
    end
    if action == 'trunk' and GetVehicleDoorLockStatus(vehicle) > 1 then return 'locked' end
    return true
end)

Bridge.Framework.registerItem(Config.KeyItem, function(src, item, data)
    data = type(data) == 'table' and data or item
    local meta = type(data) == 'table' and (data.metadata or data.info)
    local plate = trim(type(meta) == 'table' and meta.plate)
    if plate == '' then return end
    if Config.KeyUI.enable then
        return TriggerClientEvent('npk-carkeys:openRemote', src, plate)
    end
    local ped = GetPlayerPed(src)
    local closest, closestDist
    for _, vehicle in ipairs(GetAllVehicles()) do
        if trim(GetVehicleNumberPlateText(vehicle)) == plate then
            local dist = #(GetEntityCoords(ped) - GetEntityCoords(vehicle))
            if dist <= Config.LockDistance and (not closestDist or dist < closestDist) then
                closest, closestDist = vehicle, dist
            end
        end
    end
    if not closest then
        return Bridge.Notify.showNotify(src, L.t('tooFar'), 'error')
    end
    if not hasKeys(src, plate) then
        return Bridge.Notify.showNotify(src, L.t('keyExpired'), 'error')
    end
    local state = setLock(closest, NetworkGetNetworkIdFromEntity(closest))
    Bridge.Notify.showNotify(src, L.t(state, plate), 'success')
end)

Bridge.Callback.register('npk-carkeys:hasKeys', function(src, netId)
    local vehicle = vehicleFromNet(netId)
    if not vehicle or not near(src, vehicle, 5.0) then return false end
    return hasKeys(src, GetVehicleNumberPlateText(vehicle), true)
end)

Bridge.Callback.register('npk-carkeys:lockpick', function(src, netId, success)
    local lp = Config.Lockpick
    local vehicle = vehicleFromNet(netId)
    if not lp.enable or not vehicle or not near(src, vehicle, 6.0) then return false end
    if Bridge.Inventory.getItemCount(src, lp.item) < 1 then return false end
    if lp.consume then Bridge.Inventory.removeItem(src, lp.item, 1) end
    if not success then return false end
    if GetVehicleDoorLockStatus(vehicle) > 1 then SetVehicleDoorsLocked(vehicle, 1) end
    return true
end)

if Config.Lockpick.enable then
    Bridge.Framework.registerItem(Config.Lockpick.item, function(src)
        TriggerClientEvent('npk-carkeys:useLockpick', src)
    end)
end

RegisterNetEvent('npk-carkeys:requestKeys', function(netId)
    local src = source
    local vehicle = vehicleFromNet(netId)
    if not vehicle or not near(src, vehicle, 15.0) then return end
    local plate = trim(GetVehicleNumberPlateText(vehicle))
    local owned = Bridge.Vehicles and Bridge.Vehicles.getOwned and Bridge.Vehicles.getOwned(plate)
    if owned and owned.owner and owned.owner ~= Bridge.Framework.getUniqueId(src) then return end
    if #keySlots(src, plate) == 0 then createKeys(src, plate) end
end)

RegisterNetEvent('npk-carkeys:dropKeys', function(plate)
    removeOwnKeys(source, trim(plate))
end)

RegisterNetEvent('npk-carkeys:AddKeys', function(plate)
    local src = source
    if not isAdmin(src) then return end
    plate = trim(plate)
    if createKeys(src, plate) then
        Bridge.Notify.showNotify(src, L.t('keysAdded', plate), 'success')
        log(src, L.t('logCreateTitle'), L.t('logGotKeys', Bridge.Framework.getPlayerName(src) or src, plate))
    end
end)

RegisterNetEvent('npk-carkeys:RemoveKeys', function(plate)
    local src = source
    if not isAdmin(src) then return end
    removeKeys(plate)
    log(src, L.t('logRemoveTitle'), L.t('logRemovedKeys', Bridge.Framework.getPlayerName(src) or src, trim(plate)))
end)

local function closestVehicle(src, distance)
    local ped = GetPlayerPed(src)
    local inside = GetVehiclePedIsIn(ped, false)
    if inside ~= 0 then return inside end
    local coords, best, bestDist = GetEntityCoords(ped), nil, distance
    for _, vehicle in ipairs(GetAllVehicles()) do
        local dist = #(coords - GetEntityCoords(vehicle))
        if dist <= bestDist then best, bestDist = vehicle, dist end
    end
    return best
end

if Config.KeysCommand then
    RegisterCommand(Config.KeysCommand, function(src, args)
        local console = src == 0
        local admin = console and L.t('console') or ('%s (%s)'):format(GetPlayerName(src) or '?', src)
        local function result(ok, msg)
            print(('[npk-carkeys] %s %s: %s'):format(admin, L.t(ok and 'cmdGave' or 'cmdNotGave'), msg))
            if not console then Bridge.Notify.showNotify(src, msg, ok and 'success' or 'error') end
        end

        if not console and not isAdmin(src) then
            return print(('[npk-carkeys] %s %s: %s'):format(admin, L.t('cmdNotGave'), L.t('cmdNoPerm')))
        end

        local target = tonumber(args[1])
        if target and GetPlayerName(target) then
            table.remove(args, 1)
        elseif console then
            return result(false, L.t('cmdConsoleId', Config.KeysCommand))
        else
            target = src
        end

        local plate = trim(table.concat(args, ' '))
        if plate == '' then
            local vehicle = closestVehicle(target, 5.0)
            if not vehicle then
                return result(false, L.t('cmdNoVehicle', target))
            end
            plate = trim(GetVehicleNumberPlateText(vehicle))
        end
        plate = plate:upper()

        local name = ('%s (%s)'):format(Bridge.Framework.getPlayerName(target) or GetPlayerName(target), target)
        if not createKeys(target, plate) then
            return result(false, L.t('cmdNoSpace', name, plate))
        end
        if target ~= src then
            Bridge.Notify.showNotify(target, L.t('keysReceived', plate), 'success')
        end
        result(true, L.t('cmdDone', name, plate))
        log(not console and src or nil, L.t('logCreateTitle'), L.t('logGaveKeys', admin, name, plate))
    end, false)
end

local ambient = { [1] = true, [2] = true, [3] = true, [4] = true, [5] = true }

local function stealable(female)
    local mode = Config.NPCVehicles.drivenStealable
    return mode == 'all' or (mode == 'female' and female) or (mode == 'male' and not female)
end

Bridge.Callback.register('npk-carkeys:npcVehicle', function(src, netId, female)
    local vehicle = vehicleFromNet(netId)
    if not Config.NPCVehicles.enable or not vehicle or not near(src, vehicle, 15.0) then return end
    local state = Entity(vehicle).state
    if state.npkNpc ~= nil then return state.npkNpc end

    local driver = GetPedInVehicleSeat(vehicle, -1)
    if driver ~= 0 and IsPedAPlayer(driver) then return end
    local lock = false
    if ambient[GetEntityPopulationType(vehicle)] and not (Bridge.Vehicles and Bridge.Vehicles.getOwned and Bridge.Vehicles.getOwned(trim(GetVehicleNumberPlateText(vehicle)))) then
        if driver ~= 0 then
            lock = not stealable(female == true)
        else
            lock = Config.NPCVehicles.parkedLocked
        end
        if lock then SetVehicleDoorsLocked(vehicle, 2) end
    end
    state:set('npkNpc', lock, true)
    return lock
end)

exports('CreateKeys', createKeys)
exports('RemoveKeys', removeKeys)
exports('HasKeys', hasKeys)
