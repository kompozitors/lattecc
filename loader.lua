local BASE = "https://raw.githubusercontent.com/kompozitors/lattecc/main/"

local GAME_IDS = {
	[66654135] = "Games/MurderMystery2/AntiStealer.lua",
}

local GAMES = {
	[105247986380800] = "Games/GrannyShooter/GrannyShooter.lua",
	[142823291] = "Games/MurderMystery2/AntiStealer.lua",
}

local path = GAME_IDS[game.GameId] or GAMES[game.PlaceId]
if not path then
	warn("[latte.cc] Игра не поддерживается (GameId: " .. tostring(game.GameId) .. ", PlaceId: " .. tostring(game.PlaceId) .. ")")
	return
end

local ok, src = pcall(function()
	return game:HttpGet(BASE .. path, true)
end)
if not ok or type(src) ~= "string" or #src == 0 then
	warn("[latte.cc] Не удалось загрузить скрипт")
	return
end

local fn, err = loadstring(src)
if not fn then
	warn("[latte.cc] Ошибка загрузки: " .. tostring(err))
	return
end

fn()
