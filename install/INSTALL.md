# npk-carkeys — Instalacja

## 1. Zasoby

Te zasoby muszą startować przed `npk-carkeys`:

```cfg
ensure ox_lib
ensure twoj-ekwipunek
ensure npk-bridge
ensure npk-carkeys
```

Wymagany jest OneSync.

## 2. Obsługiwane ekwipunki

Działa z każdym ekwipunkiem obsługiwanym przez npk-bridge. Kluczyk to przedmiot z metadanymi (`plate`, `timestamp`), które ekwipunek zapisuje na przedmiocie. Ekwipunek wykrywa bridge sam przy `Config.Inventory = 'auto'` w `npk-bridge/config.lua`.

| Ekwipunek (`Config.Inventory`) | Itemy |
|---|---|
| `ox_inventory` | [`ox_inventory.md`](ox_inventory.md) |
| `qb-inventory` | [`qb-inventory.md`](qb-inventory.md) |
| `ps-inventory` | [`ps-inventory.md`](ps-inventory.md) |
| `jpr-inventory` | [`jpr-inventory.md`](jpr-inventory.md) |
| `qs-inventory` | [`qs-inventory.md`](qs-inventory.md) |
| `tgiann-inventory` | [`tgiann-inventory.md`](tgiann-inventory.md) |
| `codem-inventory` | [`codem-inventory.md`](codem-inventory.md) |
| `origen_inventory` | [`origen_inventory.md`](origen_inventory.md) |
| `core_inventory` | [`core_inventory.md`](core_inventory.md) |
| `ak47_inventory` | [`ak47_inventory.md`](ak47_inventory.md) |
| `jaksam_inventory` | [`jaksam_inventory.md`](jaksam_inventory.md) |
| `S-inventory` | [`S-inventory.md`](S-inventory.md) |

> **Wymagana aktualna wersja npk-bridge**
>
> Szukanie po metadanych (`searchSlots`) jest w npk-bridge dla wszystkich 12 ekwipunków z tabeli. Ze starszym bridge'em kluczyki działają tylko z ox_inventory.

## 3. Itemy

1. Otwórz plik swojego ekwipunku z tabeli wyżej, np. [`ox_inventory.md`](ox_inventory.md).
2. Wklej itemy tam, gdzie wskazuje plik (**przed ostatnim zamykającym `}`**), albo wykonaj podany SQL.
3. Dodaj grafiki `carkey.png` i `lockpick.png` do folderu z grafikami ekwipunku. Oba pliki są w `ox_inventory/web/images/`.
4. Zrestartuj ekwipunek, potem `npk-carkeys`.

| Item | Nazwa | Do czego |
|---|---|---|
| `car_keys` | Car Keys | kluczyk z tablicą auta; użycie otwiera pilota albo zamyka/otwiera auto |
| `lockpick` | Lockpick | otwiera zamknięte auto albo odpala je „na krótko” |

> **Kluczyk nie może się stackować**
>
> W ox_inventory `stack = false`, w formacie qb/qs `unique = true`. W panelach i SQL ustaw item jako unikalny, jeśli ekwipunek ma taką opcję. Inaczej kluczyki do różnych aut zleją się w jeden i stracą tablicę.

`lockpick` jest domyślnie w qb-core i w wielu paczkach ESX. Jeśli już go masz, nie dodawaj drugi raz. Inną nazwę ustawisz w `Config.Lockpick.item`, a nazwę kluczyka w `Config.KeyItem`.

Itemy rejestruje jako używalne npk-bridge, przez framework (ESX, QBCore albo Qbox). Nie dopisujesz ich nigdzie indziej.

## 4. Uprawnienia

Komendę `/givekeys` i akcje administracyjne odblokowuje ace z `Config.AdminAce`:

```cfg
add_ace group.admin npk-carkeys.admin allow
```

## 5. Kluczyki z innych skryptów

Skrypty, które dają kluczyki przez `Bridge.CarKeys.CreateKeys` (salony, jazdy próbne, prace), działają od razu. npk-bridge wykrywa npk-carkeys przy `Config.CarKeys = 'auto'`. Auto zrespione bez kluczyków, np. przez admina, nie odpali przy `Config.UnownedEngine = false`. Wydaj je komendą `/givekeys`.

## 6. Język

`Config.Language` w `shared/config.lua`, 20 języków: `ar`, `bg`, `cs`, `de`, `en`, `es`, `fr`, `hu`, `it`, `ja`, `ko`, `nl`, `pl`, `pt`, `ro`, `ru`, `sv`, `tr`, `uk`, `zh`. Pliki są w `locales/`.

Opis wszystkich opcji: [`../DOKUMENTACJA.md`](../DOKUMENTACJA.md).
