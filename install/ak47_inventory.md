QBCore: wklej do `qb-core/shared/items.lua`, przed ostatnim `}`.

```lua
['car_keys'] = {
    ['name'] = 'car_keys',
    ['label'] = 'Car Keys',
    ['weight'] = 50,
    ['type'] = 'item',
    ['image'] = 'carkey.png',
    ['unique'] = true,
    ['useable'] = true,
    ['shouldClose'] = true,
    ['combinable'] = nil,
    ['description'] = 'Kluczyki do pojazdu'
},

['lockpick'] = {
    ['name'] = 'lockpick',
    ['label'] = 'Lockpick',
    ['weight'] = 160,
    ['type'] = 'item',
    ['image'] = 'lockpick.png',
    ['unique'] = false,
    ['useable'] = true,
    ['shouldClose'] = true,
    ['combinable'] = nil,
    ['description'] = 'Wytrych do zamków samochodowych'
},
```

ESX: wykonaj w bazie:

```sql
INSERT IGNORE INTO `items` (`name`, `label`, `weight`, `rare`, `can_remove`) VALUES
    ('car_keys', 'Car Keys', 1, 0, 1),
    ('lockpick', 'Lockpick', 1, 0, 1);
```
