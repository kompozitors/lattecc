local BASE = "https://raw.githubusercontent.com/kompozitors/lattecc/main/"

local GAME_IDS = {
	[66654135] = "Games/MurderMystery2/AntiStealer.lua",
}

local GAMES = {
	[105247986380800] = "Games/GrannyShooter/GrannyShooter.lua",
	[142823291] = "Games/MurderMystery2/AntiStealer.lua",
	[71106427459865] = "Games/WordGame/WordGame.lua",
}

local path = GAME_IDS[game.GameId] or GAMES[game.PlaceId]
if not path then
	warn("[latte.cc] Игра не поддерживается (GameId: " .. tostring(game.GameId) .. ", PlaceId: " .. tostring(game.PlaceId) .. ")")
	return
end

local url = BASE .. path
local src = nil

local ok1, r1 = pcall(function()
	return game:HttpGet(url)
end)
if ok1 and type(r1) == "string" and #r1 > 0 then
	src = r1
end

if not src then
	local ok2, r2 = pcall(function()
		return game:HttpGet(url, true)
	end)
	if ok2 and type(r2) == "string" and #r2 > 0 then
		src = r2
	end
end

if not src then
	local reqFn = (type(request) == "function" and request)
		or (type(http_request) == "function" and http_request)
		or (type(http) == "table" and type(http.request) == "function" and http.request)
		or nil
	if not reqFn and type(getgenv) == "function" then
		local okG, g = pcall(getgenv)
		if okG and type(g) == "table" then
			reqFn = (type(g.request) == "function" and g.request)
				or (type(g.http_request) == "function" and g.http_request)
				or nil
		end
	end
	if reqFn then
		local ok3, resp = pcall(reqFn, { Url = url, Method = "GET" })
		if ok3 and type(resp) == "table" and type(resp.Body) == "string" and #resp.Body > 0 then
			src = resp.Body
		end
	end
end

if not src then
	warn("[latte.cc] Не удалось загрузить скрипт")
	return
end

local fn, err = loadstring(src)
if not fn then
	warn("[latte.cc] Ошибка загрузки: " .. tostring(err))
	return
end

fn()
