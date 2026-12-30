# Changelog

Все заметные изменения в репозитории **latte.cc** фиксируются в этом файле.

## 2026-12-30

- Релиз **Word Game (Игра в Слова)** (`Games/WordGame/WordGame.lua`, `PlaceId: 71106427459865`) — 100% Mobile Friendly, автофарм с 0ms задержкой, словарь на 19 409 слов, HUD-статусы, конфиги и Server Tools.
- Релиз **Zombie House** (`Games/ZombieHouse/ZombieHouse.lua`) — 100% Mobile Friendly, полёт с тач-панелью, стрейфы, визуалы, конфиги и Server Tools.
- Добавлена общая библиотека интерфейса **LatteUI v3.4.0** (`UI/LatteUI.lua`) с поддержкой RU / UA / EN, мобильной кнопкой, подсказками и кэшированием.
- Обновлён универсальный `loader.lua` (добавлен Word Game и мобильный фолбэк `request` / `http_request`).

## 2026-12-12

- Добавлен файл лицензии MIT для завендоренной UI-библиотеки (`Obsidian/LICENSE`).
- Добавлены `.gitignore`, `CHANGELOG.md` и шаблоны Issue в `.github/ISSUE_TEMPLATE/`.
- Унифицирована и дополнена документация (`README.md`, `Games/GrannyShooter/README.md`, `Games/MurderMystery2/README.md`).

## 2026-12-11

- Релиз **Murder Mystery 2 — AntiStealer** (`Games/MurderMystery2/AntiStealer.lua`).
- Обновлён универсальный `loader.lua` с поддержкой Murder Mystery 2.

## 2026-12-09

- Исправлена загрузка скрипта **Granny Shooter** (`Games/GrannyShooter/GrannyShooter.lua`).

## 2026-12-07

- Первый релиз **Granny Shooter** (`Games/GrannyShooter/GrannyShooter.lua`) с интерфейсом на базе **Obsidian**.
- Добавлен универсальный лоадер `loader.lua`.
- Скрипты перенесены в директорию `Games/`.
- Документация репозитория переведена на русский язык.
