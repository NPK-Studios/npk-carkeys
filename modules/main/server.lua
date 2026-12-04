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
        Bridge.Inventory.removeItem(src, item, 1, nil, key.slot)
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
            Bridge.Inventory.removeItem(src, item, 1, nil, key.slot)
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
    if GetResourceState('npk-admin') == 'started' then
        return exports['npk-admin']:hasPerm(src, 'carkeys') == true
    end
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

Bridge.Callback.register('npk-carkeys:toggleLocks', function(src, netId)
    local vehicle
    vehicle, netId = vehicleFromNet(netId)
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

Bridge.Framework.registerItem(Config.KeyItem, function(src, _, data)
    local plate = trim(type(data) == 'table' and data.metadata and data.metadata.plate)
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
        return Bridge.Notify.showNotify(src, 'Pojazd jest za daleko', 'error')
    end
    if not hasKeys(src, plate) then
        return Bridge.Notify.showNotify(src, 'Ten kluczyk już nie działa', 'error')
    end
    local state = setLock(closest, NetworkGetNetworkIdFromEntity(closest))
    Bridge.Notify.showNotify(src, (state == 'locked' and 'Zamknąłeś pojazd %s' or 'Otworzyłeś pojazd %s'):format(plate), 'success')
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
        Bridge.Notify.showNotify(src, ('Dodano kluczyki do pojazdu %s'):format(plate), 'success')
        log(src, 'Utworzenie kluczyków', ('%s otrzymał kluczyki do pojazdu %s'):format(Bridge.Framework.getPlayerName(src) or src, plate))
    end
end)

RegisterNetEvent('npk-carkeys:RemoveKeys', function(plate)
    local src = source
    if not isAdmin(src) then return end
    removeKeys(plate)
    log(src, 'Usunięcie kluczyków', ('%s usunął kluczyki do pojazdu %s'):format(Bridge.Framework.getPlayerName(src) or src, trim(plate)))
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
        local admin = console and 'Konsola' or ('%s (%s)'):format(GetPlayerName(src) or '?', src)
        local function result(ok, msg)
            print(('[npk-carkeys] %s %s: %s'):format(admin, ok and 'DAŁ KLUCZYKI' or 'NIE DAŁ KLUCZYKÓW', msg))
            if not console then Bridge.Notify.showNotify(src, msg, ok and 'success' or 'error') end
        end

        if not console and not isAdmin(src) then
            return print(('[npk-carkeys] %s NIE DAŁ KLUCZYKÓW: brak uprawnień'):format(admin))
        end

        local target = tonumber(args[1])
        if target and GetPlayerName(target) then
            table.remove(args, 1)
        elseif console then
            return result(false, ('podaj ID gracza online: %s <id> [tablica]'):format(Config.KeysCommand))
        else
            target = src
        end

        local plate = trim(table.concat(args, ' '))
        if plate == '' then
            local vehicle = closestVehicle(target, 5.0)
            if not vehicle then
                return result(false, ('gracz %s nie stoi przy żadnym aucie, podaj tablicę'):format(target))
            end
            plate = trim(GetVehicleNumberPlateText(vehicle))
        end
        plate = plate:upper()

        local name = ('%s (%s)'):format(Bridge.Framework.getPlayerName(target) or GetPlayerName(target), target)
        if not createKeys(target, plate) then
            return result(false, ('%s nie ma miejsca w ekwipunku na kluczyki %s'):format(name, plate))
        end
        if target ~= src then
            Bridge.Notify.showNotify(target, ('Otrzymałeś kluczyki do pojazdu %s'):format(plate), 'success')
        end
        result(true, ('%s dostał kluczyki do pojazdu %s'):format(name, plate))
        log(not console and src or nil, 'Utworzenie kluczyków', ('%s dał %s kluczyki do pojazdu %s'):format(admin, name, plate))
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
