Wklej do `ox_inventory/data/items.lua`, przed ostatnim `}`.

```lua
['car_keys'] = {
    label = 'Car Keys',
    weight = 50,
    stack = false,
    close = true,
    description = 'Kluczyki do pojazdu',
    client = { image = 'carkey.png' },
},

['lockpick'] = {
    label = 'Lockpick',
    weight = 160,
    close = true,
    description = 'Wytrych do zamków samochodowych',
    client = { image = 'lockpick.png' },
},
```
