Config = {}

Config.Language = 'pl'

Config.KeyItem = 'car_keys'

Config.Keys = {
    lock = 'U',
    engine = 'Y',
}

Config.KeyUI = {
    enable = false,
    range = 50.0,
    prop = {
        model = 'p_car_keys_01',
        bone = 28422,
        offset = vec3(0.02, 0.0, 0.0),
        rot = vec3(0.0, 0.0, 0.0),
    },
}

Config.LockDistance = 15.0

Config.Engine = {
    manual = true,
    keepRunning = true,
}

Config.OwnerAccess = true

Config.JobAccess = true

Config.UnownedEngine = false

Config.NPCVehicles = {
    enable = true,
    parkedLocked = true,
    drivenStealable = 'female',
}

Config.Lockpick = {
    enable = true,
    item = 'lockpick',
    consume = true,
    difficulty = { 'easy', 'easy', { areaSize = 60, speedMultiplier = 2 }, 'medium' },
    inputs = { '1', '2', '3', '4' },
}

Config.KeysCommand = 'givekeys'

Config.AdminAce = 'npk-carkeys.admin'

Config.Webhook = ''
