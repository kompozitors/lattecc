<div align="center">

# ☕ latte.cc

**Качественные скрипты для Roblox**

[![Telegram](https://img.shields.io/badge/Telegram-@lattescripts-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/lattescripts)

</div>

---

## Скрипты

| Игра | Функции | Платформы | Статус |
|:--|:--|:--:|:--:|
| [**Granny Shooter**](Games/GrannyShooter) | Сайлент Аим · Авто-огонь · Анти-Аим · Авто-хил · Визуалы · Звуки · Логи | ПК | ![работает](https://img.shields.io/badge/статус-работает-brightgreen) |
| [**Murder Mystery 2**](Games/MurderMystery2) | Антистиллер · Защита трейда · Авто-тролль · Метки · sUNC Anti-Tamper | ПК · Телефон | ![работает](https://img.shields.io/badge/статус-работает-brightgreen) |
| [**Word Game (Игра в Слова)**](Games/WordGame) | Авто-игра · Автофарм (0ms) · Словарь 19 409 слов · Печать как человек · HUD · Конфиги | ПК · Телефон | ![работает](https://img.shields.io/badge/статус-работает-brightgreen) |
| [**Zombie House**](Games/ZombieHouse) | Полёт · Стрейфы · Таргет · Авто-динамиты · Визуалы · Сервер-инструменты · Конфиги | ПК · Телефон | ![работает](https://img.shields.io/badge/статус-работает-brightgreen) |

> Новые скрипты в разработке. За релизами и ключами следи в [Telegram-канале](https://t.me/lattescripts).

## Как запустить

Одна строка для всех поддерживаемых игр — лоадер сам определит игру по `GameId` / `PlaceId`:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/kompozitors/lattecc/main/loader.lua"))()
```

Ключ доступа (где требуется) можно взять в [Telegram-канале](https://t.me/lattescripts).

## Структура

| Папка / файл | Назначение |
|:--|:--|
| `loader.lua` | универсальный лоадер (определяет игру по `GameId` / `PlaceId`, ПК и телефоны) |
| `Games/` | скрипты и документация по играм |
| `UI/` | автономная библиотека интерфейса `LatteUI v3.4.0` (RU / UA / EN, Mobile Friendly) |
| `Obsidian/` | библиотека интерфейса для старых скриптов ([MIT License](Obsidian/LICENSE)) |
| `assets/` | картинки для интерфейса |
| `CHANGELOG.md` | история изменений и релизов |

## Предупреждение

Использование скриптов может привести к блокировке аккаунта. Используй на свой страх и риск.

<sub>Новые скрипты работают на `LatteUI` (`author - @lattescripts`). Старые скрипты используют [Obsidian](https://github.com/deividcomsono/Obsidian) от deividcomsono ([MIT](Obsidian/LICENSE)).</sub>
