# Інструкція оновлення клієнта YukonRP (`Bin\`)

Репозиторій GitHub: `https://github.com/oleksiikolovanov-coder/yukon-client`  
Локальна staging-папка Git: `H:\yukon-client-repo`

## Як випустити оновлення гри / клієнта (1 команда!)
Коли ти замінив будь-який `.dll` (`client.dll`, `core.dll`, `multiplayer_sa.dll`), `.fx` шейдер, `.IMG` карту, додав новий файл або видалив старий файл у `Bin\`, просто виконай:

```powershell
cd c:\Users\oleks\Desktop\client\Bin
powershell -ExecutionPolicy Bypass -File .\publish_client.ps1 -Notes "Опис оновлення"
```

## Як працює дельта-оновлення:
- **Додані / змінені файли `<= 45 MB`** (`dll`, `exe`, `fx`, `ini`, `IDE`, тощо) — комітяться в Git за ~5 секунд. Гравці докачають **лише змінений файл** (наприклад, 2 MB `client.dll`).
- **Змінені великі файли `> 45 MB`** (`BEACH.IMG`, `MAINLA.IMG`, `gta3.img`, тощо) — автоматично завантажуються як окремі асети в GitHub Release `client-assets` (файли >1.5 GB самі ріжуться на частини `.part001..N` і збираються лаунчером). Незмінені великі файли **пропускаються за 0.01 секунди**.
- **Видалені з `Bin\` файли** — автоматично зникають із `manifest.json`, і лаунчер **сам видаляє їх** у гравців (не чіпаючи `coreconfig.xml`, `gta_sa.set` та кеш ресурсів `mods\deathmatch\resources\`).
- **Сміття автоматично ігнорується**: `*.bak`, `*.pdb`, `*.lib`, `*.exp`, `*.log`, `MTA\dumps\`, `MTA\logs\`, `server\`, `tests\`.
