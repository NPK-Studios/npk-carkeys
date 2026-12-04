Dodaj itemy w panelu jaksam_inventory (kluczyk jako niestackowalny) albo wykonaj w bazie:

```sql
INSERT IGNORE INTO `items` (`name`, `label`, `weight`, `rare`, `can_remove`) VALUES
    ('car_keys', 'Car Keys', 1, 0, 1),
    ('lockpick', 'Lockpick', 1, 0, 1);
```
