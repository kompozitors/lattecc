<div align="center">

# ☕ latte.cc

**Качественные скрипты для Roblox**

[![Telegram](https://img.shields.io/badge/Telegram-@lattescripts-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/lattescripts)

</div>

---

## Скрипты

| Игра | Функции | Статус |
|:--|:--|:--:|
| [**Granny Shooter**](Games/GrannyShooter) | Сайлент Аим · Авто-огонь · Анти-Аим · Авто-хил · Визуалы · Звуки · Логи | ![работает](https://img.shields.io/badge/статус-работает-brightgreen) |
| [**Murder Mystery 2**](Games/MurderMystery2) | Антистиллер · Защита трейда · Авто-тролль · Метки · sUNC Anti-Tamper | ![работает](https://img.shields.io/badge/статус-работает-brightgreen) |

> Новые скрипты в разработке. За релизами и ключами следи в Telegram-канале.

## Как запустить

Одна строка для всех поддерживаемых игр — лоадер сам определит игру по `GameId` / `PlaceId`:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/kompozitors/lattecc/main/loader.lua"))()
```

Ключ доступа (где требуется) можно взять в [Telegram-канале](https://t.me/lattescripts).

## Структура

| Папка / файл | Назначение |
|:--|:--|
| `loader.lua` | универсальный лоадер (определяет игру по `GameId` / `PlaceId`) |
| `Games/` | скрипты и документация по играм |
| `Obsidian/` | библиотека интерфейса ([MIT License](Obsidian/LICENSE)) |
| `assets/` | картинки для интерфейса |
| `CHANGELOG.md` | история изменений и релизов |

## Предупреждение

Использование скриптов может привести к блокировке аккаунта. Используй на свой страх и риск.

<sub>Интерфейс на базе [Obsidian](https://github.com/deividcomsono/Obsidian) от deividcomsono ([MIT](Obsidian/LICENSE)).</sub>
