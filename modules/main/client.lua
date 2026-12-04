local L = Bridge.Locale.create(cache.resource)
L.load(Config.Language or Bridge.Config.Language)

local function trim(vehicle)
    return (GetVehicleNumberPlateText(vehicle) or ''):match('^%s*(.-)%s*$')
end

local function notify(msg, kind)
    Bridge.Notify.showNotify(msg, kind or 'inform')
end

local function blocked()
    return cache.dead or cache.cuffed
end

local function setPedFlags(ped)
    SetPedConfigFlag(ped, 184, true)
    if Config.Engine.keepRunning then SetPedConfigFlag(ped, 241, true) end
    if Config.Engine.manual then SetPedConfigFlag(ped, 429, true) end
end

local function toggleLocks()
    if blocked() then return end
    local function netOf(vehicle)
        return vehicle and vehicle ~= 0 and NetworkGetEntityIsNetworked(vehicle) and VehToNet(vehicle) or nil
    end
    local candidates, fallback = {}, nil
    if cache.vehicle then
        fallback = netOf(cache.vehicle)
        candidates[1] = fallback
    else
        local coords = GetEntityCoords(cache.ped)
        for _, nearby in ipairs(lib.getNearbyVehicles(coords, Config.LockDistance, false)) do
            candidates[#candidates + 1] = netOf(nearby.vehicle)
        end
        fallback = netOf(lib.getClosestVehicle(coords, 5.0, false))
    end
    if #candidates == 0 and not fallback then return end

    if not cache.vehicle then
        Bridge.Anim.Play({ dict = 'anim@mp_player_intmenu@key_fob@', name = 'fob_click_fp', duration = 500, flag = 49 })
    end

    local result, plate = Bridge.Callback.await('npk-carkeys:toggleLocks', candidates, fallback)
    if result == 'nokeys' then
        notify(L.t('noKeys'), 'error')
    elseif result == 'locked' then
        notify(L.t('locked', plate), 'success')
    elseif result == 'unlocked' then
        notify(L.t('unlocked', plate), 'success')
    end
end

local function toggleEngine()
    if blocked() then return end
    local vehicle = cache.vehicle
    if not vehicle or GetPedInVehicleSeat(vehicle, -1) ~= cache.ped then return end
    if not Bridge.Callback.await('npk-carkeys:hasKeys', VehToNet(vehicle)) then
        return notify(L.t('noKeys'), 'error')
    end
    if not IsEntityAMissionEntity(vehicle) then SetEntityAsMissionEntity(vehicle, true, true) end
    local running = GetIsVehicleEngineRunning(vehicle)
    SetVehicleEngineOn(vehicle, not running, false, true)
    notify(L.t(running and 'engineOff' or 'engineOn'), 'inform')
end

local function lockpick()
    local lp = Config.Lockpick
    local vehicle = cache.vehicle
    local hotwire = vehicle and not GetIsVehicleEngineRunning(vehicle)
    if not hotwire then
        vehicle = lib.getClosestVehicle(GetEntityCoords(cache.ped), 4.0, false)
        if not vehicle or GetVehicleDoorLockStatus(vehicle) <= 1 then
            return notify(L.t('noLockedNearby'), 'error')
        end
    end

    local dict = hotwire and 'amb@prop_human_parking_meter@male@base' or 'veh@break_in@0h@p_m_one@'
    local name = hotwire and 'base' or 'low_force_entry_ds'
    Bridge.Anim.Play({ dict = dict, name = name, duration = -1, flag = hotwire and 49 or 1 })
    local success = lib.skillCheck(lp.difficulty, lp.inputs)
    Bridge.Anim.Stop(cache.ped, dict, name)

    if not Bridge.Callback.await('npk-carkeys:lockpick', VehToNet(vehicle), success) then
        return notify(L.t('failed'), 'error')
    end
    if hotwire then
        if not IsEntityAMissionEntity(vehicle) then SetEntityAsMissionEntity(vehicle, true, true) end
        SetVehicleEngineOn(vehicle, true, false, true)
        notify(L.t('hotwired'), 'success')
    else
        notify(L.t('unlocked', trim(vehicle)), 'success')
    end
end

RegisterNetEvent('npk-carkeys:useLockpick', lockpick)

RegisterNetEvent('npk-carkeys:lockEffect', function(netId)
    local vehicle = NetworkDoesNetworkIdExist(netId) and NetToVeh(netId) or 0
    if vehicle == 0 then return end
    for i = 1, 2 do
        SetVehicleLights(vehicle, 2)
        SetVehicleIndicatorLights(vehicle, 0, true)
        SetVehicleIndicatorLights(vehicle, 1, true)
        if i == 1 then
            PlayVehicleDoorCloseSound(vehicle, 0)
            StartVehicleHorn(vehicle, 50, GetHashKey('HELDDOWN'), false)
        end
        Wait(200)
        SetVehicleLights(vehicle, 0)
        SetVehicleIndicatorLights(vehicle, 0, false)
        SetVehicleIndicatorLights(vehicle, 1, false)
        Wait(200)
    end
end)

local remote = { plate = nil, vehicle = nil, lights = {} }

local function findByPlate(plate)
    local coords = GetEntityCoords(cache.ped)
    local best, bestDist
    for _, vehicle in ipairs(GetGamePool('CVehicle')) do
        if trim(vehicle) == plate then
            local dist = #(coords - GetEntityCoords(vehicle))
            if not bestDist or dist < bestDist then best, bestDist = vehicle, dist end
        end
    end
    return best
end

local function takeControl(vehicle)
    local timeout = GetGameTimer() + 1000
    NetworkRequestControlOfEntity(vehicle)
    while not NetworkHasControlOfEntity(vehicle) and GetGameTimer() < timeout do
        Wait(0)
        NetworkRequestControlOfEntity(vehicle)
    end
    return NetworkHasControlOfEntity(vehicle)
end

local function remoteState()
    local vehicle = remote.vehicle
    local dist = #(GetEntityCoords(cache.ped) - GetEntityCoords(vehicle))
    local name = GetDisplayNameFromVehicleModel(GetEntityModel(vehicle))
    local label = GetLabelText(name)
    return {
        plate = remote.plate,
        model = label ~= 'NULL' and label or name,
        locked = GetVehicleDoorLockStatus(vehicle) >= 2,
        engine = GetIsVehicleEngineRunning(vehicle),
        lights = remote.lights[remote.plate] == true,
        trunk = GetVehicleDoorAngleRatio(vehicle, 5) > 0.1,
        distance = math.floor(dist),
        inRange = dist <= Config.KeyUI.range,
    }
end

local fob = { prop = 0, dict = 'anim@mp_player_intmenu@key_fob@', click = 'fob_click' }

local function hideFob()
    Bridge.Anim.Stop(cache.ped, fob.dict, fob.click, -3.0)
    Bridge.Anim.RemoveProp(fob.prop)
    fob.prop = 0
end

local function clickFob()
    fob.clicks = (fob.clicks or 0) + 1
    local id = fob.clicks
    if not DoesEntityExist(fob.prop) then
        local cfg = Config.KeyUI.prop
        fob.prop = Bridge.Anim.AttachProp({ model = cfg.model, bone = cfg.bone, offset = cfg.offset, rot = cfg.rot })
    end
    Bridge.Anim.Play({ dict = fob.dict, name = fob.click, blendIn = 6.0, blendOut = -3.0, duration = 900, flag = 48 })
    SetTimeout(900, function()
        if id == fob.clicks then hideFob() end
    end)
end

local function uiLabels()
    local labels = {}
    for _, key in ipairs({ 'remote', 'lock', 'unlock', 'trunk', 'engine', 'horn', 'lights', 'find' }) do
        labels[key] = L.t('ui.' .. key)
    end
    return labels
end

local function closeRemote()
    if not remote.plate then return end
    remote.plate, remote.vehicle = nil, nil
    hideFob()
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

local function openRemote(plate)
    local vehicle = findByPlate(plate)
    if not vehicle then return notify(L.t('outOfRange'), 'error') end
    remote.plate, remote.vehicle = plate, vehicle
    SendNUIMessage({ action = 'open', data = remoteState(), labels = uiLabels() })
    SetNuiFocus(true, true)
    CreateThread(function()
        while remote.plate == plate do
            if not DoesEntityExist(vehicle) or blocked() then
                closeRemote()
                break
            end
            SendNUIMessage({ action = 'update', data = remoteState() })
            Wait(300)
        end
    end)
end

local remoteHandlers = {
    trunk = function(vehicle)
        if not takeControl(vehicle) then return end
        if GetVehicleDoorAngleRatio(vehicle, 5) > 0.1 then
            SetVehicleDoorShut(vehicle, 5, false)
        else
            SetVehicleDoorOpen(vehicle, 5, false, false)
        end
    end,
    engine = function(vehicle)
        if not takeControl(vehicle) then return end
        if not IsEntityAMissionEntity(vehicle) then SetEntityAsMissionEntity(vehicle, true, true) end
        SetVehicleEngineOn(vehicle, not GetIsVehicleEngineRunning(vehicle), false, true)
    end,
    lights = function(vehicle)
        if not takeControl(vehicle) then return end
        local on = not remote.lights[remote.plate]
        remote.lights[remote.plate] = on or nil
        SetVehicleLights(vehicle, on and 2 or 0)
    end,
    horn = function(vehicle)
        if takeControl(vehicle) then StartVehicleHorn(vehicle, 600, GetHashKey('HELDDOWN'), false) end
    end,
    find = function(vehicle)
        local coords = GetEntityCoords(vehicle)
        SetNewWaypoint(coords.x, coords.y)
        notify(L.t('found', math.floor(#(GetEntityCoords(cache.ped) - coords))), 'inform')
        if #(GetEntityCoords(cache.ped) - coords) <= Config.KeyUI.range then
            CreateThread(function() TriggerEvent('npk-carkeys:lockEffect', VehToNet(vehicle)) end)
        end
    end,
}

RegisterNUICallback('action', function(data, cb)
    local vehicle, action = remote.vehicle, type(data) == 'table' and data.action
    if not vehicle or not DoesEntityExist(vehicle) or type(action) ~= 'string' then return cb(false) end
    if action ~= 'find' then clickFob() end
    local ok = Bridge.Callback.await('npk-carkeys:remote', VehToNet(vehicle), action)
    if not ok then
        notify(L.t(action ~= 'find' and remoteState().inRange == false and 'remoteOutOfRange' or 'keyInvalid'), 'error')
    elseif ok == 'locked' then
        notify(L.t('lockedFirst'), 'error')
    elseif remoteHandlers[action] then
        remoteHandlers[action](vehicle)
    end
    cb(remote.vehicle and remoteState() or false)
end)

RegisterNUICallback('close', function(_, cb)
    closeRemote()
    cb(true)
end)

RegisterNetEvent('npk-carkeys:openRemote', openRemote)

local function checkNpcVehicle(vehicle)
    if Entity(vehicle).state.npkNpc ~= nil or not NetworkGetEntityIsNetworked(vehicle) then return end
    local driver = GetPedInVehicleSeat(vehicle, -1)
    if driver ~= 0 and IsPedAPlayer(driver) then return end
    local locked = Bridge.Callback.await('npk-carkeys:npcVehicle', VehToNet(vehicle), driver ~= 0 and not IsPedMale(driver))
    if locked then ClearPedTasks(cache.ped) end
end

if Config.NPCVehicles.enable then
    CreateThread(function()
        local last = 0
        while true do
            local vehicle = GetVehiclePedIsTryingToEnter(cache.ped)
            if vehicle ~= 0 and vehicle ~= last and DoesEntityExist(vehicle) then
                checkNpcVehicle(vehicle)
            end
            last = vehicle
            Wait(100)
        end
    end)
end

if not Config.KeyUI.enable then
    lib.addKeybind({
        name = 'npk_carkeys_lock',
        description = L.t('bindLock'),
        defaultKey = Config.Keys.lock,
        onReleased = toggleLocks,
    })
end

lib.addKeybind({
    name = 'npk_carkeys_engine',
    description = L.t('bindEngine'),
    defaultKey = Config.Keys.engine,
    onReleased = toggleEngine,
})

lib.onCache('ped', setPedFlags)
setPedFlags(cache.ped)

lib.onCache('vehicle', function(vehicle)
    if vehicle and Config.Engine.keepRunning and GetIsVehicleEngineRunning(vehicle) then
        SetVehicleEngineOn(vehicle, true, true, true)
    end
end)

CreateThread(function()
    if GetResourceState('ox_inventory') ~= 'started' then return end
    pcall(function() exports.ox_inventory:displayMetadata({ plate = L.t('metaPlate') }) end)
end)

AddEventHandler('onResourceStop', function(name)
    if name == GetCurrentResourceName() then Bridge.Anim.RemoveProp(fob.prop) end
end)

exports('toggleEngine', toggleEngine)
exports('toggleLocks', toggleLocks)
