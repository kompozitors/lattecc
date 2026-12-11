# Murder Mystery 2 — AntiStealer

Защита от стиллеров для **Murder Mystery 2** (`GameId: 66654135`) в Roblox.

## Запуск (autoexec)

Поместите эту строку в папку `autoexec` экзекьютора, чтобы защита загружалась **до** сторонних скриптов (прямой URL рекомендуется для минимальной задержки):

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/kompozitors/lattecc/main/Games/MurderMystery2/AntiStealer.lua"))()
```

Для обычного запуска можно использовать общий лоадер `latte.cc` — он сам определит Murder Mystery 2 по `GameId`:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/kompozitors/lattecc/main/loader.lua"))()
```

## Возможности

- Блокировка скрытых `OfferItem` / `AcceptTrade` / `CompleteTrade` через `__namecall` и прямой `FireServer`.
- Защита от подмены и снятия хуков по стандарту **sUNC** (`hookfunction`, `restorefunction`, `hookmetamethod`, `setrawmetatable`, `setreadonly`, `setnamecallmethod`, `firesignal`, `replicatesignal`, `getconnections`, `debug.*`, `getgc`/`filtergc`/`getreg`, `task.cancel`, `clonefunction`, `cache.*`, `run_on_actor`, `VirtualInputManager`/`VirtualUser`/`mouse1*`).
- Авто-тролль: при трейде с подтверждённым стиллерщиком циклично кладёт и убирает предметы, блокируя подтверждение трейда.
- Локальная метка, подсветка, камера и ТП к стиллерщику, компактная панель **latte.cc** в `gethui()`.

**Требования:** экзекьютор с поддержкой sUNC (`hookfunction`, `hookmetamethod`, `newcclosure`, `clonefunction`, `checkcaller`, `getcallingscript`, `getconnections`, `getupvalues` / `debug.getupvalues`, `getgc`). Работает на ПК и телефоне (`TradeGUI_Phone`).
