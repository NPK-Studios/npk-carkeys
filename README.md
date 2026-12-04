# 🔑 NPK Car Keys

A vehicle key system for FiveM servers by NPK Studios. Keys are real inventory items, vehicles can be locked and unlocked with a remote or a keybind, the engine needs a key to start, and everything can be tuned to fit your server.

📖 **Documentation:** [docs.npkstudios.pl](https://docs.npkstudios.pl/)
💬 **Discord / Support:** [Join us](https://discord.gg/7kmYqtYHsn)

## ✨ Features

- Car keys as an inventory item with the plate stored in metadata
- Optional key fob UI: lock, unlock, trunk, engine, lights, horn and "find my car"
- Lock / unlock with a keybind, with light flash and horn feedback
- Manual engine start with a keybind, only with a key or other valid access
- Owner and job vehicle access without needing a physical key
- Locked ambient NPC vehicles, with the option to carjack drivers
- Lockpick item with a skill check, consumed and validated server-side
- Admin command `/givekeys` with Discord webhook logging
- Works with 12 inventories: ox, qb, ps, jpr, qs, tgiann, codem, origen, core, ak47, jaksam and S-inventory
- 20 languages (notifications, logs, keybinds and key fob UI)
- Exports and events for integration with other scripts
- Server-side validation of every action (distance, key ownership, allowed actions)

## 📦 Installation

1. Download the latest release.
2. Drop the `npk-carkeys` folder into your server's `resources/` directory.
3. Make sure you have `ox_lib`, `npk-bridge` (an up-to-date version) and one of the supported inventories installed, and that OneSync is enabled.
4. Add the items for your inventory. Ready-made files for every supported inventory are in `install/<inventory>.md` (see `install/INSTALL.md`). For `ox_inventory`, in `data/items.lua`:

```lua
['car_keys'] = {
    label = 'Car Keys',
    weight = 50,
    stack = false,
    close = true,
    client = { image = 'carkey.png' },
},
['lockpick'] = {
    label = 'Lockpick',
    weight = 160,
},
```

   Keys must not stack (`stack = false` in ox, `unique = true` in qb/qs format), otherwise keys to different cars merge and lose their plates. Add the `carkey.png` and `lockpick.png` images to your inventory's image folder.

5. If `web/dist` is missing, build the UI:

```
cd web && npm i && npm run build
```

6. Add to `server.cfg` (after `ox_lib`, your inventory and `npk-bridge`):

```
ensure npk-carkeys
```

7. Grant admin permission via ACE:

```
add_ace group.admin npk-carkeys.admin allow
```

8. Configure the script in `shared/config.lua` according to the [documentation](https://docs.npkstudios.pl/). Pick your language with `Config.Language`.
9. Restart your server, or run `refresh` and `ensure npk-carkeys` in the console.

## 🔧 Requirements

| Resource | Purpose |
|---|---|
| OneSync | server-side vehicle entities |
| `ox_lib` | keybinds, skill check, cache |
| `npk-bridge` | framework, notifications, callbacks, logs, inventory adapter |
| Inventory | any inventory supported by `npk-bridge` (see above); with `ox_inventory` the plate is shown in the key description |

## 🌍 Languages

Set `Config.Language` in `shared/config.lua`. Available: `ar`, `bg`, `cs`, `de`, `en`, `es`, `fr`, `hu`, `it`, `ja`, `ko`, `nl`, `pl`, `pt`, `ro`, `ru`, `sv`, `tr`, `uk`, `zh`.

Missing keys fall back to `en.json`. To add a new language, copy `locales/en.json`, translate the values (keep the keys and `%s` placeholders) and set `Config.Language`.

## 💻 For developers

```lua
-- Server
exports['npk-carkeys']:CreateKeys(source, 'ABC 123')
exports['npk-carkeys']:RemoveKeys('ABC 123')
exports['npk-carkeys']:HasKeys(source, 'ABC 123')
```

Other NPK scripts (`npk-taxijob`, `npk-logistics`, `npk-cardealer`, `npk-carsale`) hand out keys automatically through the `npk-bridge` adapter when `Config.CarKeys = 'auto'`.

Vehicles spawned without that call (for example by an admin) have no keys. Issue them with `/givekeys [id] [plate]`.

## 📚 Documentation

Full configuration guide, exports, events, and security notes:
👉 https://docs.npkstudios.pl

## 🆘 Support

Got a problem or a question? Jump on our Discord:
👉 https://discord.gg/7kmYqtYHsn

You can also report bugs in the [Issues](https://github.com/NPK-Studios/npk-carkeys/issues) tab.

## 📄 License

See the [LICENSE](https://github.com/NPK-Studios/npk-carkeys/blob/main/LICENSE) file for details.

---

Made with ❤️ by NPK Studios
