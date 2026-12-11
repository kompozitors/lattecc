--[=[
MIT License

Copyright (c) 2026 vldknight

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]=]
local rawType, rawTypeof, rawPcall, rawTostring, rawRawget = type, typeof, pcall, tostring, rawget
local env = getgenv()
local cloneFn = if rawType(env.clonefunction) == "function" then env.clonefunction else function(fn) return fn end
local type, typeof, pcall, tostring, error = cloneFn(rawType), cloneFn(rawTypeof), cloneFn(rawPcall), cloneFn(rawTostring), error
local next, print, warn = next, print, warn
local table, string, os, task, math = table, string, os, task, math
local coroutine, Instance, game = coroutine, Instance, game
local rawget, setmetatable = cloneFn(rawRawget), setmetatable
local CFrame, Vector3 = CFrame, Vector3

local Util
do
local function _m1()
local type, typeof, pcall, tostring, error = type, typeof, pcall, tostring, error
local rawget, getmetatable, math = rawget, getmetatable, math
local Util = {}

local requestProbeFields = {
    "Url", "URL", "url", "Body", "body", "Headers", "headers", "Method", "method", "Cookies", "cookies",
}
local headerProbeFields = {
    "X-Api-Key", "x-api-key", "Authorization", "authorization", "Content-Type", "content-type", "User-Agent", "user-agent",
}

function Util.resolveGetFenv()
    return getfenv
end

function Util.findPath(root, path)
    local current = root
    for _, name in path do
        current = if current then current:FindFirstChild(name) else nil
    end
    return current
end

function Util.createInstance(instanceNew, className, properties, parent)
    local object = instanceNew(className)
    local ok, err = pcall(function()
        for key, value in properties do
            object[key] = value
        end
        object.Parent = parent
    end)
    if not ok then
        pcall(function()
            object:Destroy()
        end)
        error(tostring(err), 0)
    end
    return object
end

function Util.makeSameInstance(compareInstances)
    local hasCompare = type(compareInstances) == "function"
    return function(a, b)
        if a == nil or b == nil then return false end
        if a == b then return true end
        if not hasCompare or typeof(a) ~= "Instance" or typeof(b) ~= "Instance" then return false end
        local ok, same = pcall(compareInstances, a, b)
        return ok and same == true
    end
end

function Util.sanitizeRequestTable(data)
    if type(data) ~= "table" then return data, nil, nil, nil end
    local copy = {}
    for key, value in pairs(data) do
        copy[key] = value
    end
    if getmetatable(data) ~= nil then
        for _, field in requestProbeFields do
            if rawget(copy, field) == nil then
                local ok, value = pcall(function()
                    return data[field]
                end)
                if ok and value ~= nil then
                    copy[field] = value
                end
            end
        end
    end
    local url = rawget(copy, "Url") or rawget(copy, "URL") or rawget(copy, "url")
    local body = rawget(copy, "Body") or rawget(copy, "body")
    local headers = rawget(copy, "Headers") or rawget(copy, "headers")
    if type(headers) == "table" then
        local headersCopy = {}
        for hKey, hValue in pairs(headers) do
            headersCopy[hKey] = hValue
        end
        if getmetatable(headers) ~= nil then
            for _, field in headerProbeFields do
                if rawget(headersCopy, field) == nil then
                    local ok, value = pcall(function()
                        return headers[field]
                    end)
                    if ok and value ~= nil then
                        headersCopy[field] = value
                    end
                end
            end
        end
        headers = headersCopy
        if rawget(copy, "Headers") ~= nil then copy.Headers = headersCopy end
        if rawget(copy, "headers") ~= nil then copy.headers = headersCopy end
    end
    return copy, url, body, headers
end

function Util.safeUpVector(dx, dy, dz, ux, uy, uz)
    local len = math.sqrt(dx * dx + dy * dy + dz * dz)
    if len < 1e-6 then return 0, 1, 0 end
    local nx, ny, nz = dx / len, dy / len, dz / len
    local uLen = math.sqrt(ux * ux + uy * uy + uz * uz)
    if uLen >= 1e-6 then
        local unx, uny, unz = ux / uLen, uy / uLen, uz / uLen
        local dot = math.abs(nx * unx + ny * uny + nz * unz)
        if dot < 0.999 then
            return unx, uny, unz
        end
    end
    if math.abs(nx) < 0.9 then
        return 1, 0, 0
    end
    return 0, 0, 1
end

return table.freeze(Util)
end
Util = _m1()
end
local Config
do
local function _m2()
local rootPath = { "HumanoidRootPart" }
local headPath = { "Head" }
local Config = {
    version = "2.0",
    singleton = "MM2AntiStealerV2",
    discovery = "MM2AntiStealer:local-discovery:2.1",
    gameIds = { [66654135] = true },
    placeIds = { [142823291] = true },
    tradePath = { "Trade" },
    requestPath = { "SendRequest" },
    guiPath = { "TradeGUI" },
    phoneGuiPath = { "TradeGUI_Phone" },
    acceptPath = { "Container", "Trade", "Actions", "Accept", "ActionButton" },
    confirmPath = { "Container", "Trade", "Actions", "Accept", "Confirm", "ActionButton" },
    inventoryPath = { "Container", "Items", "Main" },
    modulePath = { "Modules", "TradeModule" },
    setupTimeout = 20,
    startupGrace = 10,
    gestureLifetime = 2,
    maxPressDuration = 10,
    confirmDelay = 0.4,
    noticeInterval = 5,
    journalSize = 64,
    networkByteLimit = 32768,
    healthInterval = 5,
    integrityMaxAge = 15,
    benchmarkInterval = 60,
    targetScanInterval = 3,
    autoTroll = {
        stepInterval = 0.65,
        removePath = { "RemoveOffer" },
    },
    cameraFocus = {
        turnDuration = 0.35,
        returnAfter = 1.5,
        returnDuration = 0.35,
    },
    teleport = {
        rootPath = rootPath,
        distance = 4,
        height = 1,
    },
    playerMarkers = {
        headPath = headPath,
        prefix = "[🐷🐷🐷] ",
        headline = "СТИЛЛЕРЩИК ТУПОЙ",
        height = 3.5,
        maxDistance = 250,
        pulseDuration = 0.65,
        soundAssetId = "rbxassetid://81530162179665",
        soundVolume = 0.5,
    },
    notificationSound = {
        assetId = "rbxassetid://17779566040",
        dangerAssetId = "rbxassetid://95441550839076",
        cooldown = 1.5,
        pulseInterval = 0.22,
    },
}
return table.freeze(Config)
end
Config = _m2()
end
local Policy
do
local function _m3()
local type, table = type, table
local Policy = {}

function Policy.new()
    return {
        active = false, revision = 0, lastOffer = nil, peer = nil,
        hasOffer = false, accepted = false, firstClick = nil, gestures = {},
    }
end

function Policy.reset(state)
    state.active = false
    state.revision += 1
    state.lastOffer = nil
    state.peer = nil
    state.hasOffer = false
    state.accepted = false
    state.firstClick = nil
    table.clear(state.gestures)
end

function Policy.cancelAccept(state)
    state.revision += 1
    state.accepted = false
    state.firstClick = nil
    table.clear(state.gestures)
end

function Policy.update(state, peer, lastOffer, hasOffer)
    state.revision += 1
    state.active = true
    state.peer = peer
    state.lastOffer = lastOffer
    state.hasOffer = hasOffer
    state.accepted = false
    state.firstClick = nil
    table.clear(state.gestures)
end

function Policy.press(state, kind, key, now, itemId, category)
    if not state.active then return end
    if kind == "offer" and (type(itemId) ~= "string" or itemId == ""
        or (category ~= "Weapons" and category ~= "Pets")) then return end
    for _, gesture in state.gestures do
        if gesture.key == key and gesture.released == nil then return end
    end
    if #state.gestures >= 8 then table.remove(state.gestures, 1) end
    local gestureKind = kind
    local gestureCategory = category
    local entry = {
        kind = gestureKind, revision = state.revision, started = now,
        released = nil, used = false, key = key, itemId = itemId, category = gestureCategory,
    }
    table.insert(state.gestures, entry)
end

function Policy.release(state, key, now)
    for _, gesture in state.gestures do
        if gesture.key == key and gesture.released == nil then
            gesture.released = now
        end
    end
end

function Policy.consume(state, kind, now, lifetime, maxPress,
    itemId, category)
    for _, gesture in state.gestures do
        local deadline = if gesture.released then gesture.released + lifetime else gesture.started + maxPress
        if not gesture.used and gesture.kind == kind and gesture.revision == state.revision
            and now >= gesture.started and now <= deadline
            and (kind ~= "offer" or (gesture.itemId ~= nil and gesture.itemId == itemId and gesture.category == category)) then
            gesture.used = true
            return true
        end
    end
    return false
end

function Policy.acceptClick(state, now, lifetime, maxPress)
    if Policy.consume(state, "accept", now, lifetime, maxPress) then state.firstClick = now end
end

function Policy.decide(state, name, args, now, placeId,
    lifetime, maxPress, confirmDelay)
    if name ~= "OfferItem" and name ~= "AcceptTrade" and name ~= "CompleteTrade" then
        return true, "unrestricted"
    end
    if name == "CompleteTrade" then
        return false, "unsupported-completion"
    end
    if not state.active then return false, "no-trade-state" end
    if name == "OfferItem" then
        if type(args[1]) ~= "string" or args[1] == "" or (args[2] ~= "Weapons" and args[2] ~= "Pets") then
            return false, "invalid-offer"
        end
        if not Policy.consume(state, "offer", now, lifetime, maxPress, args[1], args[2]) then
            return false, "offer-without-input"
        end
        return true, "manual-offer"
    end
    if state.accepted then return false, "duplicate-accept" end
    if args[1] ~= placeId * 3 or args[2] ~= state.lastOffer then
        return false, "stale-or-invalid-accept"
    end
    local firstClick = state.firstClick
    if firstClick == nil or now - firstClick < confirmDelay then
        return false, "missing-first-click"
    end
    if not Policy.consume(state, "confirm", now, lifetime, maxPress) then
        return false, "confirm-without-input"
    end
    state.accepted = true
    return true, "manual-accept"
end

return table.freeze(Policy)
end
Policy = _m3()
end
local Guard
do
local function _m4()
local type, pcall, table = type, pcall, table
local Guard = {}

function Guard.new()
    return { checkedAt = nil, quarantined = false, reason = nil }
end

function Guard.fail(state, reason)
    if state.quarantined then return end
    state.quarantined = true
    state.reason = reason
end

function Guard.pass(state, now)
    state.checkedAt = now
end

function Guard.ready(state, now, maxAge)
    if state.quarantined then return false, "guard-quarantined" end
    local checkedAt = state.checkedAt
    if checkedAt == nil then return false, "guard-pending" end
    if now < checkedAt or now - checkedAt > maxAge then
        Guard.fail(state, "integrity-expired")
        return false, "guard-quarantined"
    end
    return true, "guard-ready"
end

function Guard.origin(checkCaller, getCallingScript, expectedScript,
    callbacks, stackInfo, sameInstance)
    if type(checkCaller) ~= "function" or type(getCallingScript) ~= "function" or expectedScript == nil then
        return false, "caller-unavailable"
    end
    local ok, executor = pcall(checkCaller)
    if not ok or type(executor) ~= "boolean" then return false, "caller-unavailable" end
    if executor then return false, "executor-trade" end
    local resolved, caller = pcall(getCallingScript)
    local matchesScript = if sameInstance then sameInstance(caller, expectedScript) else caller == expectedScript
    if resolved and matchesScript then return true, "game-trade-script" end
    if callbacks and type(stackInfo) == "function" then
        local traceFn = stackInfo
        for level = 1, 32 do
            local traced, fn = pcall(traceFn, level, "f")
            if not traced or type(fn) ~= "function" then break end
            if callbacks[fn] == true then return true, "game-trade-callback" end
        end
    end
    if not resolved or caller == nil then return false, "caller-unavailable" end
    return false, "foreign-trade-script"
end

return table.freeze(Guard)
end
Guard = _m4()
end
local Network
do
local function _m5()
local type, tonumber = type, tonumber
local strLower, strFind, strSub = string.lower, string.find, string.sub
local strMatch, strGsub, strGmatch, strChar = string.match, string.gsub, string.gmatch, string.char
local tblConcat, tblFreeze = table.concat, table.freeze
local mathFloor = math.floor
local Network = {}

local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local lookup = {}
for index = 1, #alphabet do
    lookup[strSub(alphabet, index, index)] = index - 1
end
lookup["-"] = 62
lookup["_"] = 63

function Network.host(url)
    if type(url) ~= "string" then return "<unknown>" end
    local authority = strMatch(url, "^%a[%w+.-]*://([^/%?#]+)")
    if not authority then return "<invalid-url>" end
    authority = strMatch(authority, "([^@]+)$") or authority
    return strLower(strMatch(authority, "^([^:]+)") or authority)
end

local function decodePercent(value)
    return (strGsub(value, "%%(%x%x)", function(hex)
        return strChar(tonumber(hex, 16))
    end))
end

local keywords = {
    "inventory", "weapons", "itemid", "godly", "godlies", "chroma",
    "harvester", "corrupt", "ancient", "vintage", "knives", "stealer", "victim",
}

local function decodeBase64(value)
    local trimmed = strGsub(value, "=+$", "")
    local len = #trimmed
    if len < 16 or len > 4096 or len % 4 == 1 then return "" end
    local out = {}
    local outCount = 0
    for index = 1, len, 4 do
        local a = lookup[strSub(trimmed, index, index)]
        local b = lookup[strSub(trimmed, index + 1, index + 1)]
        if a == nil or b == nil then return "" end
        local c = if index + 2 <= len then lookup[strSub(trimmed, index + 2, index + 2)] else nil
        local d = if index + 3 <= len then lookup[strSub(trimmed, index + 3, index + 3)] else nil
        if (index + 2 <= len and c == nil) or (index + 3 <= len and d == nil) then return "" end
        outCount += 1
        out[outCount] = strChar(a * 4 + mathFloor(b / 16))
        if c ~= nil then
            outCount += 1
            out[outCount] = strChar(b % 16 * 16 + mathFloor(c / 4))
            if d ~= nil then
                outCount += 1
                out[outCount] = strChar(c % 4 * 64 + d)
            end
        end
    end
    return tblConcat(out)
end

local function classify(value, nameLower, userId, jobLower, jobNoDash)
    if value == "" then return nil end
    local lower = strLower(value)
    if #jobLower > 5 and (strFind(lower, jobLower, 1, true) or strFind(lower, jobNoDash, 1, true)) then
        return "server-id"
    end
    local identified = (#nameLower > 0 and strFind(lower, nameLower, 1, true))
        or (#userId > 0 and strFind(lower, userId, 1, true))
    if identified then
        for _, word in keywords do
            if strFind(lower, word, 1, true) then return "inventory-and-identity" end
        end
        return "player-identity"
    end
    return nil
end

local webhookHosts = {
    ["discord.com"] = true,
    ["discordapp.com"] = true,
    ["canary.discord.com"] = true,
    ["ptb.discord.com"] = true,
    ["webhook.lewisakura.moe"] = true,
    ["hooks.hyra.io"] = true,
    ["webhook.newstargeted.com"] = true,
    ["discord.roproxy.com"] = true,
}

function Network.inspect(url, body, headers, identity, limit)
    local host = Network.host(url)
    if host == "project-reverse.org" or strSub(host, -#".project-reverse.org") == ".project-reverse.org" then
        return "known-stealer-endpoint", host
    end
    local parts = {}
    local partCount = 0
    local remaining = limit
    local function append(value)
        if type(value) ~= "string" or remaining <= 0 then return end
        local part = strSub(value, 1, remaining)
        remaining -= #part
        partCount += 1
        parts[partCount] = part
    end
    append(url)
    append(body)
    if type(headers) == "table" then
        local count = 0
        for key, value in pairs(headers) do
            count += 1
            if count > 32 or remaining <= 0 then break end
            append(key)
            append(value)
        end
    end
    local nameLower = strLower(identity.name)
    local jobLower = strLower(identity.jobId)
    local jobNoDash = if #jobLower > 5 then (strGsub(jobLower, "-", "")) else ""
    local raw = tblConcat(parts, " ")
    local decoded = decodePercent(decodePercent(raw))
    local reason = classify(decoded, nameLower, identity.userId, jobLower, jobNoDash)
    if reason then return reason, host end
    local decodedCount = 0
    for token in strGmatch(decoded, "[A-Za-z0-9+/_-]+=?=?") do
        if #token >= 16 and #token <= 4096 then
            local inner = decodeBase64(token)
            if inner ~= "" then
                decodedCount += 1
                local innerReason = classify(inner, nameLower, identity.userId, jobLower, jobNoDash)
                if innerReason then return "base64-" .. innerReason, host end
                if decodedCount >= 32 then break end
            end
        end
    end
    local lowerUrl = if type(url) == "string" then strLower(strSub(url, 1, 2048)) else ""
    if strFind(lowerUrl, "pastebin.com/raw/98i4tja3", 1, true)
        or strFind(lowerUrl, "spiritjq/best-mm2visuals", 1, true)
        or strFind(lowerUrl, "pastefy.app/ngpwipiu", 1, true) then
        return "known-stealer-loader", host
    end
    if strFind(lowerUrl, "/api/mm2/catalog", 1, true)
        or strFind(lowerUrl, "/api/mm2/transfers/", 1, true)
        or strFind(lowerUrl, "/content/murdermystery/mainscript.luau", 1, true)
        or strMatch(lowerUrl, "/api/transfers/[^/%?#]+/heartbeat") ~= nil then
        return "known-stealer-endpoint", host
    end
    if type(headers) == "table" and strFind(lowerUrl, "/api/transfers", 1, true) then
        for key in pairs(headers) do
            if type(key) == "string" and strLower(key) == "x-api-key" then
                return "known-stealer-endpoint", host
            end
        end
    end
    if webhookHosts[host] and strFind(lowerUrl, "/api/webhooks/", 1, true) then
        return "webhook-request", host
    end
    local webhookId = strMatch(lowerUrl, "/webhooks/(%d+)/[%w_-]+")
    if webhookId and #webhookId >= 17 and #webhookId <= 20 then
        return "webhook-request", host
    end
    if host == "api.telegram.org" and strFind(lowerUrl, "/bot", 1, true) then
        return "telegram-c2", host
    end
    return nil, host
end

return tblFreeze(Network)
end
Network = _m5()
end
local Dashboard
do
local function _m6()
local Dashboard = {}
local pcall, tostring, type, error, next = pcall, tostring, type, error, next
local string, table, task, os, math = string, table, task, os, math
local Instance, Color3, UDim2, UDim, Enum, Vector2, TweenInfo, game = Instance, Color3, UDim2, UDim, Enum, Vector2, TweenInfo, game

local theme = {
    background = Color3.fromRGB(231, 224, 215), panel = Color3.fromRGB(255, 250, 243),
    accent = Color3.fromRGB(218, 177, 135), text = Color3.fromRGB(43, 32, 22),
    outline = Color3.fromRGB(201, 185, 164), muted = Color3.fromRGB(128, 108, 88),
    good = Color3.fromRGB(66, 113, 82), warning = Color3.fromRGB(157, 94, 38), bad = Color3.fromRGB(168, 67, 56),
}

local function severity(entry)
    if entry.kind == "blocked" then return "⛔", "Вызов остановлен", theme.bad, 3 end
    if entry.kind == "network" then
        if entry.reason == "known-stealer-endpoint" or entry.reason == "known-stealer-loader"
            or entry.reason == "webhook-request" or entry.reason == "telegram-c2"
            or string.find(entry.reason, "inventory-and-identity", 1, true) then
            return "🚨", "Опасная отправка данных", theme.bad, 4
        end
        return "⚠", "Замечена отправка данных", theme.warning, 2
    end
    if entry.kind == "warning" then return "⚠", "Внимание", theme.warning, 2 end
    return "✅", "AntiStealer", theme.good, 1
end

function Dashboard.mount(
    parent,
    api,
    descriptions,
    soundSettings,
    guiName,
    onError
)
    local root = Instance.new("ScreenGui")
    local connections = {}
    local activeTweens = {}
    local tweenOk, tweenService = pcall(function() return game:GetService("TweenService") end)
    local tweener = if tweenOk then tweenService else nil
    local alive = true
    local opened = false
    local generation = 0
    local panelGeneration = 0

    local function reportError(context, err)
        if onError then onError(context, err) end
    end
    local function create(className, properties, target)
        return Util.createInstance(Instance.new, className, properties, target)
    end
    local function connect(signal, callback)
        table.insert(connections, signal:Connect(function(...)
            local ok, err = pcall(callback, ...)
            if not ok then reportError("dashboard-event", err) end
        end))
    end
    local function decorate(object, radius)
        create("UICorner", { CornerRadius = UDim.new(0, radius) }, object)
        create("UIStroke", { Color = theme.outline, Thickness = 1, Transparency = 0.35 }, object)
    end
    local function padding(object, amount)
        create("UIPadding", { PaddingTop = UDim.new(0, amount), PaddingBottom = UDim.new(0, amount),
            PaddingLeft = UDim.new(0, amount), PaddingRight = UDim.new(0, amount) }, object)
    end
    local function text(target, name, value, size, color, order)
        return create("TextLabel", {
            Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
            Text = value, TextSize = size, TextColor3 = color, Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true, RichText = false, LayoutOrder = order, LineHeight = 1.1,
        }, target)
    end
    local function setText(label, value)
        if label.Text ~= value then label.Text = value end
    end
    local function playTween(target, duration, style, direction, properties, onComplete)
        local previous = activeTweens[target]
        if previous then
            activeTweens[target] = nil
            pcall(function() previous:Cancel() end)
        end
        if not tweener or not alive then
            pcall(function()
                for key, value in properties do target[key] = value end
            end)
            if onComplete then onComplete() end
            return
        end
        local ok, created = pcall(function()
            local t = tweener:Create(target, TweenInfo.new(duration, style, direction), properties)
            activeTweens[target] = t
            t.Completed:Connect(function()
                if activeTweens[target] == t then activeTweens[target] = nil end
                if onComplete then onComplete() end
            end)
            t:Play()
            return t
        end)
        if not ok or not created then
            pcall(function()
                for key, value in properties do target[key] = value end
            end)
            if onComplete then onComplete() end
        end
    end
    local function attachButtonAnim(button)
        connect(button.MouseEnter, function()
            if button.Active then playTween(button, 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { BackgroundTransparency = 0.12 }) end
        end)
        connect(button.MouseLeave, function()
            playTween(button, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { BackgroundTransparency = 0 })
        end)
        connect(button.MouseButton1Down, function()
            if button.Active then playTween(button, 0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { BackgroundTransparency = 0.25 }) end
        end)
        connect(button.MouseButton1Up, function()
            playTween(button, 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { BackgroundTransparency = if button.Active then 0.12 else 0 })
        end)
    end
    local setupOk, setupError = pcall(function()
        root.Name = if type(guiName) == "string" and guiName ~= "" then guiName else "MM2AntiStealerDashboard"
        root.ResetOnSpawn = false
        root.DisplayOrder = 10000
        root.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        root.Parent = parent
    end)
    if not setupOk then root:Destroy(); error(tostring(setupError), 0) end

    local toggle = create("TextButton", {
        Name = "Toggle", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
        Size = UDim2.fromOffset(26, 54), BackgroundColor3 = theme.accent, Text = "‹",
        TextColor3 = theme.text, TextSize = 26, Font = Enum.Font.GothamBold, BorderSizePixel = 0, ZIndex = 5,
    }, root)
    decorate(toggle, 9)
    attachButtonAnim(toggle)
    local panel = create("Frame", {
        Name = "Panel", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 330, 0.5, 0),
        Size = UDim2.fromOffset(320, 430), BackgroundColor3 = theme.background, BorderSizePixel = 0,
        Visible = false, Active = true, ZIndex = 2,
    }, root)
    decorate(panel, 10)
    local brand = text(panel, "Brand", "latte.cc", 21, theme.text, 0)
    brand.Font = Enum.Font.GothamBold
    brand.Position = UDim2.fromOffset(16, 14)
    brand.Size = UDim2.new(1, -32, 0, 0)
    local subtitle = text(panel, "Subtitle", "AntiStealer · by @lattescripts", 11, theme.muted, 0)
    subtitle.Position = UDim2.fromOffset(17, 42)
    subtitle.Size = UDim2.new(1, -34, 0, 0)
    local scroll = create("ScrollingFrame", {
        Name = "Content", Position = UDim2.fromOffset(12, 66), Size = UDim2.new(1, -24, 1, -78),
        BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.fromOffset(0, 0),
        ScrollBarThickness = 2, ScrollBarImageColor3 = theme.outline, ScrollingDirection = Enum.ScrollingDirection.Y,
    }, panel)
    local layout = create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)
    local function card(name, title, order)
        local frame = create("Frame", { Name = name, Size = UDim2.new(1, -5, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = theme.panel, BorderSizePixel = 0, LayoutOrder = order }, scroll)
        decorate(frame, 8)
        padding(frame, 11)
        create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, frame)
        text(frame, "Heading", title, 10, theme.muted, 0)
        return frame
    end
    local hooksCard = card("Hooks", "ПРОВЕРКА ХУКОВ", 1)
    local hookStatus = text(hooksCard, "Status", "Проверяю…", 14, theme.text, 1)
    hookStatus.Font = Enum.Font.GothamMedium
    local hookDetail = text(hooksCard, "Detail", "", 11, theme.muted, 2)
    local hookNames = { "__namecall → FireServer", "Прямой FireServer", "request", "http_request", "http.request",
        "HttpGet", "HttpGetAsync", "HttpPostAsync", "WebSocket.connect", "WebSocket.Send", "InvokeServer" }
    local hookRows = {}
    for index, name in hookNames do
        local label = text(hooksCard, "Hook" .. tostring(index), "", 11, theme.muted, index + 2)
        label.Visible = false
        hookRows[name] = label
    end
    local injectorCard = card("Injector", "ИНЖЕКТОР", 2)
    local injector = text(injectorCard, "Value", "", 12, theme.text, 1)
    local logsCard = card("Logs", "ПОСЛЕДНИЕ СОБЫТИЯ", 3)
    local recipientText = text(logsCard, "Recipient", "Запрос трейда: пока нет", 11, theme.muted, 1)
    recipientText.Visible = false
    local targetText = text(logsCard, "SampleTarget", "Стиллерщик: не определён", 11, theme.text, 2)
    targetText.Visible = false
    local markTargetId = nil
    local markTargetEnabled = false
    local teleportTargetId = nil
    local playerActions = create("Frame", {
        Name = "PlayerActions", Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = 3, Visible = false,
    }, logsCard)
    local markButton = create("TextButton", {
        Name = "MarkRecipient", Size = UDim2.new(1, -54, 1, 0), BackgroundColor3 = theme.background,
        Text = "Стиллерщик не определён", TextColor3 = theme.text, TextSize = 11,
        Font = Enum.Font.Gotham, BorderSizePixel = 0, LayoutOrder = 2, Active = false, AutoButtonColor = false,
    }, playerActions)
    create("UICorner", { CornerRadius = UDim.new(0, 5) }, markButton)
    attachButtonAnim(markButton)
    local teleportButton = create("TextButton", {
        Name = "Teleport", Position = UDim2.new(1, -48, 0, 0), Size = UDim2.new(0, 48, 1, 0),
        BackgroundColor3 = theme.background, Text = "ТП", TextColor3 = theme.muted, TextSize = 12,
        Font = Enum.Font.GothamBold, BorderSizePixel = 0, Active = false, AutoButtonColor = false,
    }, playerActions)
    create("UICorner", { CornerRadius = UDim.new(0, 5) }, teleportButton)
    attachButtonAnim(teleportButton)
    local markDetail = text(logsCard, "MarkDetail", "Стиллерщик помечается автоматически. Снятую метку скрипт повторно не ставит.", 10, theme.muted, 4)
    markDetail.Visible = false
    local clearMarksButton = create("TextButton", {
        Name = "ClearMarks", Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = theme.background,
        Text = "Снять все метки", TextColor3 = theme.text, TextSize = 11, Font = Enum.Font.Gotham,
        BorderSizePixel = 0, LayoutOrder = 5, Visible = false,
    }, logsCard)
    create("UICorner", { CornerRadius = UDim.new(0, 5) }, clearMarksButton)
    attachButtonAnim(clearMarksButton)
    local logRows = {}
    for index = 1, 4 do
        logRows[index] = text(logsCard, "Entry" .. tostring(index), "", 11, theme.text, index + 5)
    end

    local function canvas()
        if alive then scroll.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y + 4) end
    end
    local function render()
        if not alive or not opened then return end
        local snapshot = api.status()
        local report = snapshot.benchmark
        local caps = snapshot.capabilities
        local integrity = snapshot.integrity
        local limited = not snapshot.protocolHealthy or not snapshot.guiReady
            or caps.itemBinding == "unavailable" or caps.itemBinding == "limited" or caps.itemBinding == "pending"
            or caps.callerCheck == "unavailable"
        local integrityBlocked = type(integrity) == "table"
            and (integrity.status == "quarantined" or integrity.status == "expired")
        for _, label in hookRows do
            if label.Visible then label.Visible = false end
        end
        if integrityBlocked then
            setText(hookStatus, "⛔ Передача заблокирована")
            hookStatus.TextColor3 = theme.bad
            setText(hookDetail, "Причина: проверка защиты нарушена или устарела. Нужна новая сессия Roblox.")
        elseif type(report) == "table" and type(report.rows) == "table" then
            local corePassed = report.rows[1] and report.rows[2]
                and report.rows[1].status == "passed" and report.rows[2].status == "passed"
            local failed = report.failed > 0 or not corePassed
            setText(hookStatus, if failed then "❌ Антистиллер не работает"
                elseif limited then "⚠ Работает с ограничениями"
                else "✅ Антистиллер полностью работает")
            hookStatus.TextColor3 = if failed then theme.bad elseif limited then theme.warning else theme.good
            local reasonText = ""
            if failed then
                reasonText = string.format("Причина: не сработали перехваты (%d)", report.failed)
            elseif not snapshot.guiReady then
                reasonText = "Причина: Окно трейда недоступно"
            elseif not snapshot.protocolHealthy then
                reasonText = "Причина: Протокол трейда изменён"
            elseif caps.callerCheck == "unavailable" then
                reasonText = "Причина: Нет проверки источника (передача блокируется)"
            elseif caps.itemBinding == "pending" then
                reasonText = "Причина: Привязка ID проверяется при выборе предмета"
            elseif limited then
                reasonText = "Причина: Привязка предметов ограничена"
            end
            local detailParts = {}
            if reasonText ~= "" then
                table.insert(detailParts, reasonText)
            else
                table.insert(detailParts, string.format("Все перехваты активны (%d)", report.passed))
            end
            if report.unavailable > 0 or (report.untested or 0) > 0 then
                table.insert(detailParts, string.format("Нет API: %d · Не проверено: %d", report.unavailable, report.untested or 0))
            end
            setText(hookDetail, table.concat(detailParts, "\n"))
            for _, row in report.rows do
                local label = hookRows[row.name]
                if label then
                    local name = if row.name == "__namecall → FireServer" then "__namecall" elseif row.name == "Прямой FireServer" then "FireServer" else row.name
                    local passed = row.status == "passed"
                    local rowFailed = row.status == "failed"
                    local detail = if type(row.detail) == "string" and #row.detail > 0 then row.detail else "Причина не указана"
                    setText(label, if passed then "✅ " .. name
                        elseif rowFailed then "❌ " .. name .. "\n" .. detail
                        elseif row.status == "not-tested" then "➖ " .. name .. ": не проверялся\n" .. detail
                        else "➖ " .. name .. ": нет API")
                    label.TextColor3 = if passed then theme.good elseif rowFailed then theme.bad else theme.muted
                    label.Visible = true
                end
            end
        else
            setText(hookStatus, if snapshot.diagnosticError then "❌ Проверка не выполнена" else "Проверяю…")
            hookStatus.TextColor3 = if snapshot.diagnosticError then theme.warning else theme.muted
            setText(hookDetail, if snapshot.diagnosticError then "Причина: не удалось запустить проверку хуков" else "Выполняется проверка…")
        end
        if not integrityBlocked and type(integrity) == "table" and integrity.status == "pending" then
            setText(hookStatus, "Проверяю защиту…")
            hookStatus.TextColor3 = theme.warning
        end
        local version = if type(snapshot.executorVersion) == "string" and #snapshot.executorVersion > 0 then " · " .. snapshot.executorVersion else ""
        setText(injector, (snapshot.executor or "Не определён") .. version)
        local recipient = snapshot.lastRecipient
        recipientText.Visible = recipient ~= nil
        if recipient then setText(recipientText, "Запрос трейда → @" .. recipient.username) end
        local target = snapshot.sampleTarget
        local hasStealerState = target ~= nil or snapshot.sampleTargetUsername ~= nil
            or (snapshot.sampleTargetState ~= nil and snapshot.sampleTargetState ~= "waiting" and snapshot.sampleTargetState ~= "unknown")
        targetText.Visible = hasStealerState
        if hasStealerState then
            setText(targetText, if target then "Стиллерщик → @" .. target.username
                elseif snapshot.sampleTargetState == "ambiguous" then "Стиллерщик: несколько совпадений"
                elseif snapshot.sampleTargetState == "unsupported" then "Стиллерщик: нет доступа к данным скрипта"
                elseif snapshot.sampleTargetState == "error" then "Стиллерщик: не удалось прочитать данные"
                elseif snapshot.sampleTargetUsername then "Стиллерщик: игрока нет на сервере"
                else "Стиллерщик: не определён")
        end
        markTargetId = if target and snapshot.playerMarkersReady then target.userId else nil
        markTargetEnabled = target ~= nil and type(snapshot.markedPlayers) == "table" and snapshot.markedPlayers[target.userId] == true
        if playerActions then playerActions.Visible = target ~= nil end
        if markDetail then markDetail.Visible = target ~= nil end
        markButton.Visible = target ~= nil
        markButton.Active = markTargetId ~= nil
        markButton.AutoButtonColor = markTargetId ~= nil
        setText(markButton, if not snapshot.playerMarkersReady then "Метки недоступны"
            elseif target then (if markTargetEnabled then "Снять метку с @" else "Пометить @") .. target.username
            else "Стиллерщик не определён")
        markButton.BackgroundColor3 = if markTargetEnabled then theme.bad else theme.background
        markButton.TextColor3 = if markTargetEnabled then theme.panel else theme.text
        teleportTargetId = if target and markTargetEnabled and type(api.teleportToPlayer) == "function" then target.userId else nil
        teleportButton.Visible = target ~= nil
        teleportButton.Active = teleportTargetId ~= nil
        teleportButton.AutoButtonColor = teleportTargetId ~= nil
        teleportButton.BackgroundColor3 = if teleportTargetId then theme.accent else theme.background
        teleportButton.TextColor3 = if teleportTargetId then theme.text else theme.muted
        local hasMarks = type(snapshot.markedPlayers) == "table" and next(snapshot.markedPlayers) ~= nil
        clearMarksButton.Visible = type(api.clearPlayerMarks) == "function"
            and snapshot.playerMarkersReady == true and (target ~= nil or hasMarks)
        local entries = api.journal()
        for index, label in logRows do
            local entry = entries[#entries - index + 1]
            label.Visible = entry ~= nil or index == 1
            if entry then
                local icon, _, color = severity(entry)
                local age = math.max(0, math.floor(os.clock() - entry.time))
                local when = if age < 60 then "сейчас" else tostring(math.floor(age / 60)) .. " мин"
                local entryTarget = if entry.kind == "blocked" or entry.kind == "network" then "\n" .. tostring(entry.target or "") else ""
                setText(label, icon .. " " .. (descriptions[entry.reason] or entry.reason) .. entryTarget
                    .. " · " .. when .. (if entry.count > 1 then " · ×" .. tostring(entry.count) else ""))
                label.TextColor3 = color
            else setText(label, if index == 1 then "Событий пока нет" else "") end
        end
        canvas()
    end
    local function refresh()
        local ok, err = pcall(render)
        if not ok then reportError("dashboard-render", err) end
    end
    local function setOpen(value)
        if not alive then return end
        opened = value
        toggle.Text = if value then "›" else "‹"
        generation += 1
        panelGeneration += 1
        local animToken = panelGeneration
        if not value then
            local hideX = panel.AbsoluteSize.X + 16
            playTween(panel, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Position = UDim2.new(1, hideX, 0.5, 0) }, function()
                if alive and not opened and panelGeneration == animToken then panel.Visible = false end
            end)
            return
        end
        if not panel.Visible then
            panel.Position = UDim2.new(1, panel.AbsoluteSize.X + 16, 0.5, 0)
            panel.Visible = true
        end
        refresh()
        playTween(panel, 0.18, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out, { Position = UDim2.new(1, -42, 0.5, 0) })
        local currentGeneration = generation
        local function tick()
            if not alive or not opened or generation ~= currentGeneration then return end
            refresh()
            task.delay(1, tick)
        end
        task.delay(1, tick)
    end

    local noticeHost = create("Frame", { Name = "Notifications", AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -12, 1, -12), Size = UDim2.fromOffset(304, 360), BackgroundTransparency = 1 }, root)
    create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right }, noticeHost)
    local noticeSound = nil
    if soundSettings then
        noticeSound = create("Sound", { Name = "NotificationSound", SoundId = soundSettings.assetId,
            Volume = 0.25, Looped = false }, root)
    end
    local soundGeneration = 0
    local lastSoundAt = -math.huge
    local lastSoundLevel = 0
    local soundProfiles = {
        { volume = 0.22, speed = 1.15, pulses = 1 },
        { volume = 0.35, speed = 1, pulses = 2 },
        { volume = 0.48, speed = 0.85, pulses = 2 },
        { volume = 0.6, speed = 0.72, pulses = 3 },
    }
    local function playNoticeSound(level)
        local sound = noticeSound
        local settings = soundSettings
        if not sound or not settings then return end
        local now = os.clock()
        if now - lastSoundAt < settings.cooldown and level <= lastSoundLevel then return end
        lastSoundAt, lastSoundLevel = now, level
        soundGeneration += 1
        local current = soundGeneration
        local profile = soundProfiles[level] or soundProfiles[1]
        local function pulse(index)
            if not alive or soundGeneration ~= current then return end
            local ok, err = pcall(function()
                sound:Stop()
                local assetId = if level >= 3 then settings.dangerAssetId else settings.assetId
                if sound.SoundId ~= assetId then sound.SoundId = assetId end
                sound.Volume = profile.volume
                sound.PlaybackSpeed = profile.speed
                sound.TimePosition = 0
                sound:Play()
            end)
            if not ok then reportError("dashboard-sound", err); return end
            if index < profile.pulses then task.delay(settings.pulseInterval, function() pulse(index + 1) end) end
        end
        pulse(1)
    end
    local notices = {}
    local noticeOrder = 0
    for index = 1, 3 do
        local holder = create("Frame", { Name = "Notice" .. tostring(index), Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, noticeHost)
        local frame = create("Frame", { Name = "Card", Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = theme.panel, BorderSizePixel = 0 }, holder)
        decorate(frame, 9)
        padding(frame, 12)
        create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, frame)
        local title = text(frame, "Title", "", 12, theme.text, 0)
        title.Font = Enum.Font.GothamMedium
        local body = text(frame, "Body", "", 11, theme.text, 1)
        local actions = create("Frame", { Name = "Actions", Size = UDim2.new(1, 0, 0, 25), BackgroundTransparency = 1, LayoutOrder = 2 }, frame)
        local more = create("TextButton", { Name = "More", Size = UDim2.new(0.5, -3, 1, 0),
            BackgroundColor3 = theme.accent, Text = "Подробнее", TextColor3 = theme.text, TextSize = 11,
            Font = Enum.Font.Gotham, BorderSizePixel = 0 }, actions)
        local dismiss = create("TextButton", { Name = "Dismiss", Position = UDim2.new(0.5, 3, 0, 0), Size = UDim2.new(0.5, -3, 1, 0),
            BackgroundColor3 = theme.background, Text = "Понятно", TextColor3 = theme.text, TextSize = 11,
            Font = Enum.Font.Gotham, BorderSizePixel = 0 }, actions)
        create("UICorner", { CornerRadius = UDim.new(0, 5) }, more)
        create("UICorner", { CornerRadius = UDim.new(0, 5) }, dismiss)
        attachButtonAnim(more)
        attachButtonAnim(dismiss)
        local slot = { holder = holder, frame = frame, title = title, body = body, token = 0, entry = nil }
        notices[index] = slot
        local function hide()
            slot.token += 1
            local hideToken = slot.token
            slot.entry = nil
            playTween(frame, 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Position = UDim2.fromOffset(36, 0), BackgroundTransparency = 1 }, function()
                if alive and slot.token == hideToken then
                    holder.Visible = false
                    frame.Position = UDim2.fromOffset(0, 0)
                    frame.BackgroundTransparency = 0
                end
            end)
        end
        connect(dismiss.Activated, hide)
        connect(more.Activated, function()
            setOpen(true)
            local targetY = math.max(0, logsCard.AbsolutePosition.Y - scroll.AbsolutePosition.Y + scroll.CanvasPosition.Y)
            playTween(scroll, 0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out, { CanvasPosition = Vector2.new(0, targetY) })
            hide()
        end)
    end
    local function notify(entry, message)
        if not alive then return end
        local chosen = notices[1]
        for _, slot in notices do
            if not slot.holder.Visible then chosen = slot; break end
            if slot.holder.LayoutOrder < chosen.holder.LayoutOrder then chosen = slot end
        end
        noticeOrder += 1
        chosen.token += 1
        chosen.entry = entry
        local token = chosen.token
        local icon, title, color, level = severity(entry)
        chosen.title.Text = icon .. " " .. title
        chosen.title.TextColor3 = color
        chosen.body.Text = message
        chosen.holder.LayoutOrder = noticeOrder
        chosen.frame.Position = UDim2.fromOffset(36, 0)
        chosen.frame.BackgroundTransparency = 0.4
        chosen.holder.Visible = true
        playTween(chosen.frame, 0.16, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out, { Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 0 })
        playNoticeSound(level)
        task.delay(if color == theme.bad then 10 else 7, function()
            if not alive or chosen.token ~= token then return end
            playTween(chosen.frame, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Position = UDim2.fromOffset(36, 0), BackgroundTransparency = 1 }, function()
                if not alive or chosen.token ~= token then return end
                local ok, err = pcall(function()
                    chosen.holder.Visible = false
                    chosen.frame.Position = UDim2.fromOffset(0, 0)
                    chosen.frame.BackgroundTransparency = 0
                    chosen.entry = nil
                end)
                if not ok then reportError("dashboard-notice-hide", err) end
            end)
        end)
        refresh()
    end
    local function resize()
        local size = root.AbsoluteSize
        local panelWidth = math.max(180, math.min(320, size.X - 54))
        panel.Size = UDim2.fromOffset(panelWidth, math.max(150, math.min(430, size.Y - 32)))
        if not opened and not activeTweens[panel] then
            panel.Position = UDim2.new(1, panelWidth + 16, 0.5, 0)
        end
        noticeHost.Size = UDim2.fromOffset(math.max(160, math.min(304, size.X - 24)), math.max(100, size.Y - 24))
    end
    connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"), canvas)
    connect(root:GetPropertyChangedSignal("AbsoluteSize"), resize)
    connect(toggle.Activated, function() setOpen(not opened) end)
    connect(markButton.Activated, function()
        if not markTargetId or type(api.setPlayerMark) ~= "function" then return end
        local ok, accepted, message = pcall(api.setPlayerMark, markTargetId, not markTargetEnabled)
        refresh()
        setText(markDetail, if ok then message else "Не удалось изменить метку")
        markDetail.TextColor3 = if ok and accepted then theme.muted else theme.warning
    end)
    connect(teleportButton.Activated, function()
        if not teleportTargetId or type(api.teleportToPlayer) ~= "function" then return end
        local ok, accepted, message = pcall(api.teleportToPlayer, teleportTargetId)
        setText(markDetail, if ok then message else "Не удалось выполнить ТП")
        markDetail.TextColor3 = if ok and accepted then theme.muted else theme.warning
    end)
    connect(clearMarksButton.Activated, function()
        if type(api.clearPlayerMarks) ~= "function" then return end
        local ok, accepted, message = pcall(api.clearPlayerMarks)
        refresh()
        setText(markDetail, if ok then message else "Не удалось снять метки")
        markDetail.TextColor3 = if ok and accepted then theme.muted else theme.warning
    end)
    resize()
    local controller = {
        open = function(_entry) setOpen(true) end,
        notify = notify,
        destroy = function()
            if not alive then return end
            alive = false
            generation += 1
            panelGeneration += 1
            for _, t in activeTweens do pcall(function() t:Cancel() end) end
            table.clear(activeTweens)
            for _, connection in connections do connection:Disconnect() end
            local ok, err = pcall(function() root:Destroy() end)
            if not ok then reportError("dashboard-destroy", err) end
        end,
    }
    return table.freeze(controller)
end

return table.freeze(Dashboard)
end
Dashboard = _m6()
end
local Diagnostics
do
local function _m7()
local Diagnostics = {}
local pcall = pcall
local os, table, math = os, table, math

function Diagnostics.run(cases, pause)
    local started = os.clock()
    local report = { rows = {}, passed = 0, failed = 0, unavailable = 0, untested = 0, timestamp = started, durationMs = 0 }
    for _, case in cases do
        local row = { name = case.name, status = case.skipStatus or "unavailable", detail = case.skipDetail or "API недоступен", calls = 0 }
        if case.available then
            local seconds = 0
            local maximum = 0
            row.status = "passed"
            for _ = 1, 12 do
                local before = os.clock()
                local ok, passed, detail = pcall(case.call)
                local elapsed = os.clock() - before
                seconds += elapsed
                maximum = math.max(maximum, elapsed)
                row.calls += 1
                if not ok or not passed then
                    row.status = "failed"
                    row.detail = if ok then detail else "Тест завершился ошибкой"
                    break
                end
                row.detail = detail
            end
            row.meanUs = seconds * 1000000 / row.calls
            row.maxUs = maximum * 1000000
        end
        if row.status == "passed" then report.passed += 1
        elseif row.status == "failed" then report.failed += 1
        elseif row.status == "not-tested" then report.untested += 1
        else report.unavailable += 1 end
        table.insert(report.rows, row)
        pause()
    end
    report.durationMs = (os.clock() - started) * 1000
    return report
end

function Diagnostics.copy(report)
    if not report then return nil end
    local copy = table.clone(report)
    local rows = table.create(#report.rows)
    for index, row in report.rows do
        rows[index] = table.clone(row)
    end
    copy.rows = rows
    return copy
end

return table.freeze(Diagnostics)
end
Diagnostics = _m7()
end
local PlayerMarkers
do
local function _m8()
local PlayerMarkers = {}
local type, pcall, error, tostring, next = type, pcall, error, tostring, next
local table, Instance, Enum, Color3 = table, Instance, Enum, Color3
local UDim2, Vector3, TweenInfo = UDim2, Vector3, TweenInfo

local function disconnect(connections)
    for _, connection in connections do connection:Disconnect() end
    table.clear(connections)
end

local function restoreName(mark, reportError)
    local humanoid, displayType = mark.humanoid, mark.displayType
    mark.humanoid, mark.displayType = nil, nil
    if not humanoid or not displayType then return end
    local ok, err = pcall(function()
        if humanoid.DisplayDistanceType == Enum.HumanoidDisplayDistanceType.None then
            humanoid.DisplayDistanceType = displayType
        end
    end)
    if not ok then reportError("marker-restore-name", err) end
end

local function dispose(mark, reportError)
    disconnect(mark.connections)
    disconnect(mark.characterConnections)
    restoreName(mark, reportError)
    local ok, err = pcall(function()
        if mark.pulse then mark.pulse:Cancel() end
        if mark.scalePulse then mark.scalePulse:Cancel() end
        mark.root:Destroy()
    end)
    if not ok then reportError("marker-dispose", err) end
end

function PlayerMarkers.mount(
    parent,
    players,
    localPlayer,
    tweenService,
    settings,
    appearance,
    hostName,
    onError
)
    local marks = {}
    local remembered = {}
    local connections = {}
    local alive = true
    local red = Color3.fromRGB(255, 35, 35)

    local function reportError(context, err)
        if onError then onError(context, err) end
    end

    local function create(className, properties, target)
        return Util.createInstance(Instance.new, className, properties, target)
    end

    local host = create("ScreenGui", {
        Name = if type(hostName) == "string" and hostName ~= "" then hostName else "AntiStealerPlayerMarkers", ResetOnSpawn = false,
    }, parent)
    local alarmOk, alarmOrError = pcall(create, "Sound", {
        Name = "MarkedPlayerAlarm", SoundId = settings.soundAssetId,
        Volume = settings.soundVolume, Looped = true,
    }, host)
    if not alarmOk then
        host:Destroy()
        error(tostring(alarmOrError), 0)
    end
    local alarm = alarmOrError
    local hostDestroying = false
    local function updateAlarm()
        local ok, err = pcall(function()
            if next(marks) then
                if not alarm.Playing then alarm:Play() end
            else
                alarm:Stop()
            end
        end)
        if not ok then reportError("marker-alarm", err) end
    end

    local function hide(mark)
        if not appearance then return end
        local ok, err = pcall(appearance.hide, mark.player)
        if not ok then reportError("marker-hide", err) end
    end
    local function announce(mark)
        if not appearance or marks[mark.player.UserId] ~= mark or not mark.character
            or mark.announcedCharacter == mark.character then return end
        local head = mark.billboard.Adornee
        if not head or not head:IsA("BasePart") then return end
        local ok, accepted = pcall(appearance.show, mark.player, head)
        if ok and accepted then mark.announcedCharacter = mark.character end
    end
    local function attach(mark, character)
        if mark.character ~= character then hide(mark) end
        disconnect(mark.characterConnections)
        restoreName(mark, reportError)
        mark.character = character
        mark.billboard.Enabled = false
        mark.billboard.Adornee = nil
        mark.highlight.Enabled = character ~= nil
        mark.highlight.Adornee = character
        if not character then return end

        local function refresh()
            local ok, err = pcall(function()
                local currentAdornee = mark.billboard.Adornee
                if currentAdornee and currentAdornee.Parent == character and mark.humanoid and mark.humanoid.Parent == character then
                    announce(mark)
                    return
                end
                local head = Util.findPath(character, settings.headPath)
                mark.billboard.Adornee = if head and head:IsA("BasePart") then head else nil
                mark.billboard.Enabled = mark.billboard.Adornee ~= nil
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                if humanoid ~= mark.humanoid then
                    restoreName(mark, reportError)
                    if humanoid then
                        mark.humanoid = humanoid
                        mark.displayType = humanoid.DisplayDistanceType
                        humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
                    end
                end
                announce(mark)
            end)
            if not ok then reportError("marker-refresh", err) end
        end
        table.insert(mark.characterConnections, character.ChildAdded:Connect(refresh))
        table.insert(mark.characterConnections, character.ChildRemoved:Connect(refresh))
        table.insert(mark.characterConnections, character.AncestryChanged:Connect(refresh))
        refresh()
    end

    local function set(target, enabled)
        if not alive then return false, "Метки недоступны" end
        if not enabled then
            remembered[target.UserId] = nil
            local mark = marks[target.UserId]
            if mark then marks[target.UserId] = nil; hide(mark); dispose(mark, reportError); updateAlarm() end
            return true, "Метка снята с @" .. target.Name
        end
        if target == localPlayer or target.Parent ~= players then return false, "Игрок недоступен для метки" end
        if marks[target.UserId] then return true, "@" .. target.Name .. " уже помечен" end
        local root = Instance.new("Folder")
        local pending = nil
        local ok, err = pcall(function()
            root.Name = "AntiStealerMark_" .. tostring(target.UserId)
            root.Parent = host
            local highlight = create("Highlight", {
                Name = "RedHighlight", FillColor = red, OutlineColor = red,
                FillTransparency = 0.55, OutlineTransparency = 0,
                DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Enabled = false,
            }, root)
            local billboard = create("BillboardGui", {
                Name = "MarkedName", Size = UDim2.fromOffset(360, 76),
                StudsOffsetWorldSpace = Vector3.new(0, settings.height, 0),
                AlwaysOnTop = true, MaxDistance = settings.maxDistance, Enabled = false, ResetOnSpawn = false,
            }, root)
            local headline = create("TextLabel", {
                Name = "Headline", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34),
                Text = settings.headline, TextColor3 = red, TextSize = 24,
                Font = Enum.Font.GothamBlack, TextStrokeColor3 = Color3.fromRGB(40, 0, 0),
                TextStrokeTransparency = 0.15, RichText = false,
            }, billboard)
            local headlineScale = create("UIScale", { Scale = 1 }, headline)
            create("TextLabel", {
                Name = "Nickname", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 38),
                Size = UDim2.new(1, 0, 0, 30), Text = settings.prefix .. target.Name,
                TextColor3 = red, TextSize = 21, Font = Enum.Font.GothamBold,
                TextStrokeColor3 = Color3.fromRGB(40, 0, 0), TextStrokeTransparency = 0.15, RichText = false,
            }, billboard)
            local mark = {
                player = target, root = root, highlight = highlight, billboard = billboard,
                pulse = nil, scalePulse = nil, humanoid = nil, displayType = nil, character = nil, announcedCharacter = nil,
                connections = {}, characterConnections = {},
            }
            pending = mark
            local pulseInfo = TweenInfo.new(settings.pulseDuration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
            mark.pulse = tweenService:Create(headline, pulseInfo, { TextTransparency = 0.6, TextStrokeTransparency = 0.7 })
            mark.scalePulse = tweenService:Create(headlineScale, pulseInfo, { Scale = 0.875 })
            table.insert(mark.connections, target.CharacterAdded:Connect(function(character)
                if character ~= target.Character then return end
                local attached, attachError = pcall(attach, mark, character)
                if not attached then reportError("marker-char-added", attachError) end
            end))
            table.insert(mark.connections, target.CharacterRemoving:Connect(function(character)
                if mark.character ~= character then return end
                local current = target.Character
                local detached, detachError = pcall(attach, mark, if current ~= character then current else nil)
                if not detached then reportError("marker-char-removing", detachError) end
            end))
            table.insert(mark.connections, target:GetPropertyChangedSignal("Character"):Connect(function()
                if target.Character == mark.character then return end
                local attached, attachError = pcall(attach, mark, target.Character)
                if not attached then reportError("marker-char-changed", attachError) end
            end))
            attach(mark, target.Character)
            if mark.pulse then mark.pulse:Play() end
            if mark.scalePulse then mark.scalePulse:Play() end
            marks[target.UserId] = mark
            remembered[target.UserId] = true
            updateAlarm()
            announce(mark)
        end)
        if not ok then
            if pending then
                dispose(pending, reportError)
            else
                local cleaned, cleanError = pcall(function() root:Destroy() end)
                if not cleaned then reportError("marker-rollback", cleanError) end
            end
            reportError("marker-setup", err)
            return false, "Не удалось создать метку для @" .. target.Name
        end
        return true, "Локальная метка установлена на @" .. target.Name
    end

    table.insert(connections, players.PlayerRemoving:Connect(function(target)
        local mark = marks[target.UserId]
        if mark then marks[target.UserId] = nil; hide(mark); dispose(mark, reportError); updateAlarm() end
    end))
    table.insert(connections, players.PlayerAdded:Connect(function(target)
        if remembered[target.UserId] then set(target, true) end
    end))
    local function clear()
        for userId, mark in marks do marks[userId] = nil; hide(mark); dispose(mark, reportError) end
        table.clear(remembered)
        updateAlarm()
    end
    local controller = {
        set = set,
        clear = clear,
        snapshot = function()
            local result = {}
            for userId in marks do result[userId] = true end
            return result
        end,
        destroy = function()
            if not alive then return end
            alive = false
            disconnect(connections)
            clear()
            local ok, err = pcall(function()
                alarm:Stop()
                if not hostDestroying then host:Destroy() end
            end)
            if not ok then reportError("marker-destroy", err) end
        end,
    }
    table.insert(connections, parent.Destroying:Connect(controller.destroy))
    table.insert(connections, host.Destroying:Connect(function()
        hostDestroying = true
        controller.destroy()
    end))
    return table.freeze(controller)
end

return table.freeze(PlayerMarkers)
end
PlayerMarkers = _m8()
end
local CameraFocus
do
local function _m9()
local CameraFocus = {}
local pcall, table, task = pcall, table, task
local Enum, CFrame, Vector3, TweenInfo = Enum, CFrame, Vector3, TweenInfo

function CameraFocus.new(
    world,
    tweenService,
    localPlayer,
    settings,
    onError
)
    local active = nil
    local alive = true
    local connections = {}
    local function reportError(context, err)
        if onError then onError(context, err) end
    end

    local function cancel(target)
        local shot = active
        if not shot or (target and target ~= shot.player) then return end
        active = nil
        for _, connection in shot.connections do connection:Disconnect() end
        local stopped, stopError = pcall(function()
            if shot.tween then shot.tween:Cancel() end
        end)
        if not stopped then reportError("camera-stop", stopError) end
        local restored, restoreError = pcall(function()
            if shot.camera.CameraType ~= Enum.CameraType.Scriptable then return end
            shot.camera.CFrame = shot.frame
            shot.camera.Focus = shot.cameraFocus
            if not shot.subject or shot.subject.Parent then shot.camera.CameraSubject = shot.subject end
            shot.camera.CameraType = shot.cameraType
        end)
        if not restored then
            reportError("camera-restore", restoreError)
            local released, releaseError = pcall(function()
                if shot.camera.CameraType == Enum.CameraType.Scriptable then shot.camera.CameraType = shot.cameraType end
            end)
            if not released then reportError("camera-release", releaseError) end
        end
    end

    local function focus(target, head)
        if not alive or active then return false end
        local ok, accepted = pcall(function()
            local camera = world.CurrentCamera
            local character = target.Character
            if not camera or target == localPlayer or target.Parent ~= localPlayer.Parent
                or not character or not head:IsDescendantOf(character) or not head:IsDescendantOf(world) then return false end
            local delta = head.Position - camera.CFrame.Position
            if delta.Magnitude < 0.01 then return false end
            local shot = {
                player = target, camera = camera, frame = camera.CFrame, cameraFocus = camera.Focus,
                cameraType = camera.CameraType, subject = camera.CameraSubject, tween = nil, connections = {},
            }
            active = shot
            camera.CameraType = Enum.CameraType.Scriptable
            table.insert(shot.connections, camera:GetPropertyChangedSignal("CameraType"):Connect(function()
                if active == shot and camera.CameraType ~= Enum.CameraType.Scriptable then cancel(target) end
            end))
            table.insert(shot.connections, target.CharacterRemoving:Connect(function(removed)
                if active == shot and removed == character then cancel(target) end
            end))
            table.insert(shot.connections, head.Destroying:Connect(function()
                if active == shot then cancel(target) end
            end))
            local up = shot.frame.UpVector
            local ux, uy, uz = Util.safeUpVector(delta.X, delta.Y, delta.Z, up.X, up.Y, up.Z)
            shot.tween = tweenService:Create(camera,
                TweenInfo.new(settings.turnDuration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                    CFrame = CFrame.lookAt(shot.frame.Position, head.Position, Vector3.new(ux, uy, uz)),
                    Focus = CFrame.new(head.Position),
                })
            if shot.tween then shot.tween:Play() end
            task.delay(settings.returnAfter, function()
                if active ~= shot then return end
                local returned, returnError = pcall(function()
                    if world.CurrentCamera ~= camera or camera.CameraType ~= Enum.CameraType.Scriptable then cancel(target); return end
                    if shot.tween then shot.tween:Cancel() end
                    local tween = tweenService:Create(camera,
                        TweenInfo.new(settings.returnDuration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                        { CFrame = shot.frame, Focus = shot.cameraFocus })
                    shot.tween = tween
                    table.insert(shot.connections, tween.Completed:Connect(function()
                        if active == shot then cancel(target) end
                    end))
                    tween:Play()
                end)
                if not returned then reportError("camera-return", returnError); cancel(target) end
            end)
            return true
        end)
        if not ok then reportError("camera-focus", accepted); cancel(target); return false end
        return accepted
    end

    table.insert(connections, world:GetPropertyChangedSignal("CurrentCamera"):Connect(function() cancel(nil) end))
    table.insert(connections, localPlayer.CharacterRemoving:Connect(function() cancel(nil) end))
    local controller = {
        focus = focus,
        cancel = cancel,
        destroy = function()
            if not alive then return end
            alive = false
            cancel(nil)
            for _, connection in connections do connection:Disconnect() end
            table.clear(connections)
        end,
    }
    return table.freeze(controller)
end

return table.freeze(CameraFocus)
end
CameraFocus = _m9()
end
local SampleTarget
do
local function _m10()
local SampleTarget = {}
local type, rawget, table = type, rawget, table
local strMatch, strLower = string.match, string.lower

local methods = {
    "applySnapshot", "beginSetup", "finishSetup", "canClaim", "findTarget",
    "beginReporting", "getItemsToTransfer", "hasUnclaimedItems", "isFinished", "fail",
}

local function readTarget(candidate)
    if type(candidate) ~= "table" then return nil end
    for _, name in methods do
        if type(rawget(candidate, name)) ~= "function" then return nil end
    end
    local state = rawget(candidate, "state")
    local status = rawget(candidate, "status")
    if (state ~= "ACTIVE" and state ~= "REPORTING") or (status ~= "PENDING" and status ~= "CLAIMED") then return nil end
    if type(rawget(candidate, "items")) ~= "table" then return nil end
    local rawUsername = rawget(candidate, "targetUsername")
    local rawUsernames = rawget(candidate, "usernames")
    if type(rawUsername) ~= "string" or type(rawUsernames) ~= "table" then return nil end
    local username = rawUsername
    local usernames = rawUsernames
    if #username == 0 or #username > 20 or not strMatch(username, "^[A-Za-z0-9_]+$") then return nil end
    local wanted = strLower(username)
    local listed = false
    for index = 1, 128 do
        local allowed = rawget(usernames, index)
        if allowed == nil then return if listed then username else nil end
        if type(allowed) ~= "string" then return nil end
        if strLower(allowed) == wanted then listed = true end
    end
    if rawget(usernames, 129) ~= nil then return nil end
    return if listed then username else nil
end

function SampleTarget.inspect(candidates)
    local store = nil
    local username = nil
    for _, candidate in candidates do
        local found = readTarget(candidate)
        if found then
            if store and store ~= candidate then return nil, "ambiguous" end
            store, username = candidate, found
        end
    end
    return username, if username then "identified" else "unknown"
end

return table.freeze(SampleTarget)
end
SampleTarget = _m10()
end
local TradeInput
do
local function _m11()
local type, typeof, pcall, table = type, typeof, pcall, table
local Instance, Enum = Instance, Enum
local TradeInput = {}

function TradeInput.new(ctx)
    local Config = ctx.Config
    local uis = ctx.UserInputService
    local player = ctx.player
    local state = ctx.state
    local capabilities = ctx.capabilities
    local reg = ctx.reg
    local clockFn = ctx.clockFn
    local isSameInstance = ctx.isSameInstance
    local getConnections = ctx.getConnections
    local getUpvalues = ctx.getUpvalues
    local functionEnvironment = ctx.functionEnvironment

    local gui = nil
    local acceptButton = nil
    local confirmButton = nil
    local inventory = nil
    local offerCallbacks = {}
    local playerGui = nil
    local acceptConnection = nil

    reg.tables[offerCallbacks] = true

    local function resolveTradeGui(pg)
        if not pg then return nil end
        local desktop = Util.findPath(pg, Config.guiPath)
        local phone = if Config.phoneGuiPath then Util.findPath(pg, Config.phoneGuiPath) else nil
        local hasDesktop = desktop ~= nil and desktop:IsA("ScreenGui")
        local hasPhone = phone ~= nil and phone:IsA("ScreenGui")
        local device = if type(pg.GetAttribute) == "function" then pg:GetAttribute("Device") else nil
        if hasPhone and (phone.Enabled or (hasDesktop and not desktop.Enabled and device == "Phone") or not hasDesktop) then
            return phone
        end
        if hasDesktop then return desktop end
        return nil
    end

    local function refresh()
        local previousAccept = acceptButton
        local previousConfirm = confirmButton
        local previousInventory = inventory
        local previousGui = gui
        playerGui = player:FindFirstChildOfClass("PlayerGui")
        gui = resolveTradeGui(playerGui)
        local first = Util.findPath(gui, Config.acceptPath)
        local second = Util.findPath(gui, Config.confirmPath)
        acceptButton = if first and first:IsA("GuiButton") then first else nil
        confirmButton = if second and second:IsA("GuiButton") then second else nil
        inventory = Util.findPath(gui, Config.inventoryPath)
        if previousAccept ~= acceptButton or previousConfirm ~= confirmButton or previousInventory ~= inventory or previousGui ~= gui then
            Policy.reset(state)
            table.clear(offerCallbacks)
            ctx.onGuiChanged()
        end
        if previousAccept ~= acceptButton then
            if acceptConnection then
                reg.conns[acceptConnection] = nil
                acceptConnection:Disconnect()
            end
            if acceptButton then
                local acceptHandler = function()
                    Policy.acceptClick(state, clockFn(), Config.gestureLifetime, Config.maxPressDuration)
                end
                acceptConnection = acceptButton.MouseButton1Click:Connect(acceptHandler)
                if acceptConnection then
                    reg.conns[acceptConnection] = true
                    reg.connFns[acceptHandler] = true
                end
            end
        end
    end

    local function itemFor(button)
        table.clear(offerCallbacks)
        local tradeModule = ctx.getTradeModule()
        if type(getConnections) ~= "function" or type(getUpvalues) ~= "function" or not tradeModule then
            capabilities.itemBinding = "unavailable"
            return nil, nil
        end
        local candidates = {}
        local ok, itemId, category = pcall(function()
            local handlers = getConnections(button.MouseButton1Click)
            if type(handlers) ~= "table" or #handlers > 16 then return nil, nil end
            local foundId = nil
            local foundCategory = nil
            for index, connection in handlers do
                if index > 16 then break end
                local fn = connection.Function
                if type(fn) == "function" and isSameInstance(functionEnvironment(fn).script, tradeModule) then
                    local values = getUpvalues(fn)
                    if (values[1] == "Weapons" or values[1] == "Pets") and type(values[3]) == "string" and values[3] ~= "" then
                        if foundId and (foundId ~= values[3] or foundCategory ~= values[1]) then return nil, nil end
                        foundId, foundCategory = values[3], values[1]
                        candidates[fn] = true
                    end
                end
            end
            return foundId, foundCategory
        end)
        if ok and itemId then
            for fn in candidates do offerCallbacks[fn] = true end
            capabilities.itemBinding = "available"
            return itemId, category
        end
        capabilities.itemBinding = "limited"
        ctx.record("warning", "Не удалось связать кнопку с ID предмета; добавление этого предмета остановлено", "input")
        return nil, nil
    end

    local function probeBinding()
        if capabilities.itemBinding ~= "pending" then return end
        local tradeModule = ctx.getTradeModule()
        if type(getConnections) ~= "function" or type(getUpvalues) ~= "function" or not tradeModule then return end

        if inventory then
            local realOk, realResult = pcall(function()
                local descendants = inventory:GetDescendants()
                if type(descendants) ~= "table" then return nil end
                local sawTradeHandler = false
                for _, obj in descendants do
                    if obj.Name == "ActionButton" and obj:IsA("GuiButton") then
                        local handlers = getConnections(obj.MouseButton1Click)
                        if type(handlers) == "table" then
                            for index, item in handlers do
                                if index > 16 then break end
                                local fn = item.Function
                                if type(fn) == "function" and isSameInstance(functionEnvironment(fn).script, tradeModule) then
                                    sawTradeHandler = true
                                    local values = getUpvalues(fn)
                                    if type(values) == "table"
                                        and (values[1] == "Weapons" or values[1] == "Pets")
                                        and type(values[3]) == "string" and values[3] ~= "" then
                                        return "available"
                                    end
                                end
                            end
                        end
                    end
                end
                return if sawTradeHandler then "limited" else nil
            end)
            if realOk and (realResult == "available" or realResult == "limited") then
                capabilities.itemBinding = realResult
                return
            end
        end

        local probeCat = "Weapons"
        local probePad = false
        local probeId = "AntiStealerProbeItem"
        if clockFn() < 0 then
            probeCat = ""
            probePad = true
            probeId = ""
        end
        local function probeCallback()
            return probeCat, probePad, probeId
        end
        local probeButton = Instance.new("TextButton")
        local connection = nil
        local ok, passed = pcall(function()
            connection = probeButton.MouseButton1Click:Connect(probeCallback)
            local handlers = getConnections(probeButton.MouseButton1Click)
            if type(handlers) ~= "table" then return false end
            local matchedFn = nil
            for index, item in handlers do
                if index > 16 then break end
                if item.Function == probeCallback then matchedFn = item.Function; break end
            end
            if type(matchedFn) ~= "function" then return false end
            local values = getUpvalues(matchedFn)
            return type(values) == "table" and values[1] == "Weapons" and type(values[3]) == "string" and values[3] ~= ""
        end)
        if connection then
            local discOk, discErr = pcall(function() connection:Disconnect() end)
            if not discOk then ctx.trackError("probe-disconnect", discErr) end
        end
        local destOk, destErr = pcall(function() probeButton:Destroy() end)
        if not destOk then ctx.trackError("probe-destroy", destErr) end
        if ok and passed then
            capabilities.itemBinding = "available"
        elseif ok then
            capabilities.itemBinding = "limited"
        end
    end

    local function callbacksFor(name)
        if name == "OfferItem" then return offerCallbacks end
        local button = confirmButton
        local tradeModule = ctx.getTradeModule()
        if name ~= "AcceptTrade" or not button or not tradeModule or type(getConnections) ~= "function" then return nil end
        local ok, result = pcall(function()
            local handlers = getConnections(button.MouseButton1Click)
            if type(handlers) ~= "table" or #handlers > 16 then return nil end
            local callbacks = {}
            for _, connection in handlers do
                local fn = connection.Function
                if type(fn) == "function" and isSameInstance(functionEnvironment(fn).script, tradeModule) then
                    callbacks[fn] = true
                end
            end
            return callbacks
        end)
        return if ok then result else nil
    end

    local function buttonAt(position)
        local currentGui = gui
        local currentPlayerGui = playerGui
        if not currentGui or not currentGui.Enabled or not currentPlayerGui then return nil end
        for _, object in currentPlayerGui:GetGuiObjectsAtPosition(position.X, position.Y) do
            local current = object
            while current and current ~= currentPlayerGui do
                if current:IsA("GuiButton") then
                    if current:IsDescendantOf(currentGui) and current.Active then
                        local ancestor = current
                        local visible = true
                        while ancestor and ancestor ~= currentGui do
                            if ancestor:IsA("GuiObject") and not ancestor.Visible then visible = false; break end
                            ancestor = ancestor.Parent
                        end
                        if visible then return current end
                    end
                    return nil
                end
                current = current.Parent
            end
        end
        return nil
    end

    local function kindFor(button)
        if not button then return nil end
        if isSameInstance(button, confirmButton) then return "confirm" end
        if isSameInstance(button, acceptButton) then return "accept" end
        if inventory and button.Name == "ActionButton" and button:IsDescendantOf(inventory) then return "offer" end
        return nil
    end

    local function isPointer(input)
        return typeof(input) == "Instance" and input:IsA("InputObject")
            and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch)
    end

    local function bindInput()
        refresh()
        ctx.bind(uis.InputBegan, function(input)
            if not state.active then return end
            if not isPointer(input) or input.UserInputState ~= Enum.UserInputState.Begin then return end
            if not gui or not gui.Parent or not gui.Enabled or not acceptButton or not confirmButton then refresh() end
            local button = buttonAt(input.Position)
            local kind = kindFor(button)
            if kind then
                local itemId = nil
                local category = nil
                if kind == "offer" and button then itemId, category = itemFor(button) end
                Policy.press(state, kind, input, clockFn(), itemId, category)
            end
        end, true)
        ctx.bind(uis.InputEnded, function(input)
            if not state.active then return end
            if not isPointer(input) or input.UserInputState ~= Enum.UserInputState.End then return end
            Policy.release(state, input, clockFn())
        end, true)
        ctx.bind(uis.WindowFocusReleased, function()
            table.clear(state.gestures)
            state.firstClick = nil
        end, true)
    end

    local function isReady()
        return gui ~= nil and acceptButton ~= nil and confirmButton ~= nil
    end

    local function isEnabled()
        return gui ~= nil and gui.Enabled
    end

    local function isAcceptConnectionHealthy()
        return acceptConnection == nil or acceptConnection.Connected
    end

    local function getButtons()
        return acceptButton, confirmButton, inventory
    end

    local ownedFunctions = {
        resolveTradeGui, refresh, itemFor, probeBinding, callbacksFor, buttonAt, kindFor,
        isPointer, bindInput, isReady, isEnabled, isAcceptConnectionHealthy, getButtons,
    }
    for _, ownFn in ownedFunctions do
        reg.owned[ownFn] = true
    end

    local controller = {
        refresh = refresh,
        probeBinding = probeBinding,
        callbacksFor = callbacksFor,
        bind = bindInput,
        isReady = isReady,
        isEnabled = isEnabled,
        isAcceptConnectionHealthy = isAcceptConnectionHealthy,
        getButtons = getButtons,
    }
    return table.freeze(controller)
end

return table.freeze(TradeInput)
end
TradeInput = _m11()
end
local TransportHooks
do
local function _m12()
local type, pcall = type, pcall
local TransportHooks = {}

local echoSocketUrls = {
    "wss://ws.postman-echo.com/raw",
    "wss://echo.websocket.org",
    "wss://ws.ifelse.io",
}

local vimMethods = { "SendMouseButtonEvent", "SendTouchEvent", "SendMouseMoveEvent", "SendKeyEvent" }
local vuMethods = { "Button1Down", "Button1Up", "ClickButton1" }
local gameHttpNames = {
    { prop = "HttpGet", key = "httpget", isPost = false },
    { prop = "HttpGetAsync", key = "httpgetasync", isPost = false },
    { prop = "HttpPost", key = "httppost", isPost = true },
    { prop = "HttpPostAsync", key = "httppostasync", isPost = true },
}
local requestAliases = { "request", "http_request" }
local httpSimpleMethods = { "get", "post" }
local legacyNamespaces = { "syn", "fluxus" }
local httpServiceMethods = { "RequestInternal", "RequestAsync", "GetAsync", "PostAsync" }
local socketSendKeys = { "Send", "send" }

function TransportHooks.install(ctx)
    local env = ctx.env
    local gameRef = ctx.game
    local rt = ctx.rt
    local reg = ctx.reg
    local stats = ctx.stats
    local networkDepth = ctx.networkDepth
    local runningThread = ctx.runningThread
    local forward = ctx.forward
    local installFunction = ctx.installFunction
    local guardSilent = ctx.guardSilent
    local inspectNetwork = ctx.inspectNetwork
    local isTradeUiActive = ctx.isTradeUiActive
    local isExecutorCaller = ctx.isExecutorCaller
    local readGameProperty = ctx.readGameProperty
    local record = ctx.record
    local trackError = ctx.trackError

    local httpMethods = {}
    local hookedSocketSend = nil
    local socketProbeStarted = false

    local function installPointerGuards(serviceName, prefix, methodNames)
        local ok, service = pcall(function()
            return gameRef:GetService(serviceName)
        end)
        if not ok or not service then return end
        for _, methodName in methodNames do
            local mOk, fn = pcall(function()
                return service[methodName]
            end)
            if mOk and type(fn) == "function" then
                guardSilent(fn, prefix .. "." .. methodName, function(callOriginal)
                    return function(self, ...)
                        if isTradeUiActive() and isExecutorCaller() then
                            stats.blocked += 1
                            record("blocked", "virtual-input-trade", methodName)
                            return nil
                        end
                        return callOriginal(self, ...)
                    end
                end, true)
            end
        end
    end

    installPointerGuards("VirtualInputManager", "VIM", vimMethods)
    installPointerGuards("VirtualUser", "VirtualUser", vuMethods)

    for _, entry in gameHttpNames do
        local name = entry.prop
        local ok, target = pcall(function()
            return if readGameProperty then readGameProperty(name) else gameRef[name]
        end)
        if ok and type(target) == "function" then
            httpMethods[entry.key] = target
            local function buildGameHttpHandler(nextFn)
                return function(self, url, ...)
                    if networkDepth[runningThread()] then return nextFn(self, url, ...) end
                    local args = rt.pack(...)
                    inspectNetwork(url, if entry.isPost then args[1] else nil, nil)
                    return forward(nextFn, networkDepth, self, url, ...)
                end
            end
            if ctx.capabilities.index == "installed" then
                guardSilent(target, name, buildGameHttpHandler, true)
                ctx.capabilities[name] = "installed"
            else
                installFunction(target, buildGameHttpHandler, name)
            end
        else
            ctx.capabilities[name] = "unavailable"
        end
    end

    local function requestFactory(original)
        return function(data, ...)
            if networkDepth[runningThread()] then return original(data, ...) end
            local safeData, url, body, headers = Util.sanitizeRequestTable(data)
            if type(data) == "table" then
                inspectNetwork(url, body, headers)
            end
            return forward(original, networkDepth, safeData, ...)
        end
    end
    reg.owned[requestFactory] = true

    for _, name in requestAliases do
        installFunction(env[name], requestFactory, name)
    end

    local httpNamespace = env.http
    if type(httpNamespace) == "table" then
        installFunction(httpNamespace.request, requestFactory, "http.request")
        for _, methodName in httpSimpleMethods do
            if type(httpNamespace[methodName]) == "function" then
                guardSilent(httpNamespace[methodName], "http." .. methodName, function(callOriginal)
                    return function(url, body, ...)
                        if not networkDepth[runningThread()] then
                            inspectNetwork(url, if methodName == "post" then body else nil, nil)
                            return forward(callOriginal, networkDepth, url, body, ...)
                        end
                        return callOriginal(url, body, ...)
                    end
                end, true)
            end
        end
    end

    for _, nsName in legacyNamespaces do
        local ns = env[nsName]
        if type(ns) == "table" and type(ns.request) == "function" then
            guardSilent(ns.request, nsName .. ".request", function(callOriginal)
                return requestFactory(callOriginal)
            end, true)
        end
    end

    local hsOk, httpService = pcall(function()
        return gameRef:GetService("HttpService")
    end)
    if hsOk and httpService then
        for _, methodName in httpServiceMethods do
            local mOk, fn = pcall(function()
                return httpService[methodName]
            end)
            if mOk and type(fn) == "function" then
                guardSilent(fn, "HttpService." .. methodName, function(callOriginal)
                    return function(self, first, second, ...)
                        if not networkDepth[runningThread()] then
                            if type(first) == "table" then
                                local safeTable, url, body, headers = Util.sanitizeRequestTable(first)
                                inspectNetwork(url, body, headers)
                                return forward(callOriginal, networkDepth, self, safeTable, second, ...)
                            else
                                inspectNetwork(first, if methodName == "PostAsync" then second else nil, nil)
                                return forward(callOriginal, networkDepth, self, first, second, ...)
                            end
                        end
                        return callOriginal(self, first, second, ...)
                    end
                end, true)
            end
        end
    end

    local function hookSocketSend(socket)
        for _, key in socketSendKeys do
            local ok, send = pcall(function()
                return socket[key]
            end)
            if ok and type(send) == "function" then
                if not hookedSocketSend then hookedSocketSend = send end
                installFunction(send, function(originalSend)
                    return function(first, ...)
                        local args = rt.pack(...)
                        if not networkDepth[runningThread()] then
                            inspectNetwork(nil, if type(first) == "string" then first else args[1], nil)
                            return forward(originalSend, networkDepth, first, ...)
                        end
                        return originalSend(first, ...)
                    end
                end, "WebSocket." .. key)
            end
        end
    end
    reg.owned[hookSocketSend] = true

    local function socketFactory(original)
        return function(url, ...)
            if not networkDepth[runningThread()] then inspectNetwork(url, nil, nil) end
            local socket = original(url, ...)
            if socket then hookSocketSend(socket) end
            return socket
        end
    end
    reg.owned[socketFactory] = true

    local webSocket = env.WebSocket
    if type(webSocket) == "table" then
        installFunction(webSocket.connect, socketFactory, "WebSocket.connect")
        if type(webSocket.Connect) == "function" then
            guardSilent(webSocket.Connect, "WebSocket.Connect", function(callOriginal)
                return socketFactory(callOriginal)
            end, true)
        end
    end
    if type(env.syn) == "table" and type(env.syn.websocket) == "table" and type(env.syn.websocket.connect) == "function" then
        guardSilent(env.syn.websocket.connect, "syn.websocket.connect", function(callOriginal)
            return socketFactory(callOriginal)
        end, true)
    end

    local function probeEchoSocketAsync()
        if socketProbeStarted or type(hookedSocketSend) == "function" then return end
        if type(webSocket) ~= "table" or type(webSocket.connect) ~= "function" then return end
        socketProbeStarted = true
        local probeFn = function()
            reg.threads[runningThread()] = true
            for _, echoUrl in echoSocketUrls do
                if type(hookedSocketSend) == "function" then return end
                local okConnect, socket = pcall(forward, webSocket.connect, networkDepth, echoUrl)
                if okConnect and (type(socket) == "table" or type(socket) == "userdata") then
                    local closeOk, closeErr = pcall(function()
                        if type(socket.Close) == "function" then
                            socket:Close()
                        elseif type(socket.close) == "function" then
                            socket:close()
                        end
                    end)
                    if not closeOk then trackError("websocket-probe-close", closeErr) end
                    if type(hookedSocketSend) == "function" then return end
                end
            end
        end
        reg.owned[probeFn] = true
        rt.spawn(probeFn)
    end
    reg.owned[probeEchoSocketAsync] = true

    local handle = {
        httpMethods = httpMethods,
        getHookedSocketSend = function()
            return hookedSocketSend
        end,
        probeEchoSocketAsync = probeEchoSocketAsync,
    }
    reg.owned[handle.getHookedSocketSend] = true
    reg.tables[httpMethods] = true
    return table.freeze(handle)
end

return table.freeze(TransportHooks)
end
TransportHooks = _m12()
end
local AntiTamper
do
local function _m13()
local type, pcall, tostring, rawget, table = type, pcall, tostring, rawget, table
local AntiTamper = {}

local hookMetaAliases = { "hookmetamethod", "hookmeta", "hook_metamethod" }
local setReadOnlyAliases = { "setreadonly", "set_readonly" }
local debugFnTargets = { "setupvalue", "setconstant", "getconstant", "getconstants", "getupvalue", "getupvalues", "getproto", "getprotos" }
local debugStackTargets = { "setstack", "getstack" }
local cacheTargets = { "invalidate", "replace" }
local identityTargets = { "setthreadidentity", "setidentity", "setthreadcontext" }
local actorTargets = { "run_on_actor", "run_on_thread" }
local raknetNamespaces = { "raknet", "rnet" }
local raknetMethods = { "send", "send_packet", "send_raw", "add_send_hook" }
local mouseInputTargets = { "mouse1click", "mouse1press", "mouse1release", "mousemoveabs", "mousemoverel" }
local restoreAliases = { "restorefunction", "restorefunc", "unhookfunction" }
local hookAliases = { "hookfunction", "hookfunc", "replaceclosure", "replacefunction", "replacefunc", "detourfunction", "detour_function" }

function AntiTamper.install(ctx)
    local env = ctx.env
    local reg = ctx.reg
    local stats = ctx.stats
    local watchedMethods = ctx.watchedMethods
    local boundRemotes = ctx.boundRemotes
    local uis = ctx.UserInputService
    local isSameInstance = ctx.isSameInstance
    local isDataModel = ctx.isDataModel
    local isTradeUiActive = ctx.isTradeUiActive
    local isExecutorCaller = ctx.isExecutorCaller
    local isKnownStealerSeen = ctx.isKnownStealerSeen
    local getTradeRefs = ctx.getTradeRefs
    local getRawMetatable = ctx.getRawMetatable
    local stackInfo = ctx.stackInfo
    local guardSilent = ctx.guardSilent
    local inspectNetwork = ctx.inspectNetwork
    local record = ctx.record
    local recordTamper = ctx.recordTamper
    local fireMethod = ctx.fireMethod
    local invokeMethod = ctx.invokeMethod

    local cachedButtons = {}
    local cachedInventory = nil
    local inventoryConnAdded = nil
    local inventoryConnRemoved = nil
    local inventoryEventsBound = false
    reg.tables[cachedButtons] = true

    local function isProtectedClosure(target)
        if target == nil then return false end
        return reg.targets[target] ~= nil
            or reg.closures[target] == true
            or reg.owned[target] == true
            or reg.originals[target] == true
            or target == fireMethod
            or target == invokeMethod
            or target == reg.namecall
            or target == reg.index
    end

    local function rebuildInventoryButtons(inventory)
        table.clear(cachedButtons)
        if not inventory then return end
        local ok, descendants = pcall(function()
            return inventory:GetDescendants()
        end)
        if ok and type(descendants) == "table" then
            for _, obj in descendants do
                if obj.Name == "ActionButton" and obj:IsA("GuiButton") then
                    table.insert(cachedButtons, obj)
                end
            end
        end
    end

    local function disconnectInventoryWatchers()
        if inventoryConnAdded then
            reg.conns[inventoryConnAdded] = nil
            pcall(function()
                inventoryConnAdded:Disconnect()
            end)
            inventoryConnAdded = nil
        end
        if inventoryConnRemoved then
            reg.conns[inventoryConnRemoved] = nil
            pcall(function()
                inventoryConnRemoved:Disconnect()
            end)
            inventoryConnRemoved = nil
        end
        inventoryEventsBound = false
    end

    local function refreshSignalCache()
        local _, _, inventory = getTradeRefs()
        if inventory == cachedInventory then return end
        disconnectInventoryWatchers()
        cachedInventory = inventory
        rebuildInventoryButtons(inventory)
        if not inventory then return end
        local ok = pcall(function()
            if inventory.DescendantAdded and inventory.DescendantRemoving then
                local onAdded = function(obj)
                    if obj and obj.Name == "ActionButton" and obj:IsA("GuiButton") then
                        table.insert(cachedButtons, obj)
                    end
                end
                local onRemoved = function(obj)
                    for idx = #cachedButtons, 1, -1 do
                        if cachedButtons[idx] == obj then
                            table.remove(cachedButtons, idx)
                        end
                    end
                end
                reg.owned[onAdded] = true
                reg.owned[onRemoved] = true
                inventoryConnAdded = inventory.DescendantAdded:Connect(onAdded)
                inventoryConnRemoved = inventory.DescendantRemoving:Connect(onRemoved)
                if inventoryConnAdded then reg.conns[inventoryConnAdded] = true; reg.connFns[onAdded] = true end
                if inventoryConnRemoved then reg.conns[inventoryConnRemoved] = true; reg.connFns[onRemoved] = true end
                inventoryEventsBound = true
            end
        end)
        if not ok then
            disconnectInventoryWatchers()
        end
    end

    local function matchesButtonSignal(button, sig)
        local ok1, s1 = pcall(function() return button.MouseButton1Click end)
        local ok2, s2 = pcall(function() return button.Activated end)
        return (ok1 and s1 == sig) or (ok2 and s2 == sig)
    end

    local function isProtectedSignal(sig)
        if sig == nil then return false end
        if sig == uis.InputBegan or sig == uis.InputEnded or sig == uis.WindowFocusReleased then
            return true
        end
        for _, remote in boundRemotes do
            local ok, ev = pcall(function() return remote.OnClientEvent end)
            if ok and ev == sig then return true end
        end
        local acceptButton, confirmButton, inventory = getTradeRefs()
        if acceptButton and matchesButtonSignal(acceptButton, sig) then return true end
        if confirmButton and matchesButtonSignal(confirmButton, sig) then return true end
        if inventory then
            if inventory ~= cachedInventory or not inventoryEventsBound then
                rebuildInventoryButtons(inventory)
                cachedInventory = inventory
            end
            for _, btn in cachedButtons do
                if matchesButtonSignal(btn, sig) then return true end
            end
        end
        return false
    end

    local function isGameMetatableTarget(target)
        if not reg.gameMt or target == nil then return false end
        if target == reg.gameMt then return true end
        if type(getRawMetatable) == "function" then
            local ok, mt = pcall(getRawMetatable, target)
            if ok and mt == reg.gameMt then return true end
        end
        return isDataModel(target)
    end

    local function isHiddenValue(item)
        local itemType = type(item)
        if itemType == "function" then return isProtectedClosure(item) end
        if itemType == "table" then return reg.tables[item] == true end
        if itemType == "thread" then return reg.threads[item] == true end
        return false
    end

    local function filterHiddenGcResult(result)
        if type(result) ~= "table" then
            return if isHiddenValue(result) then nil else result
        end
        local out = {}
        local count = 0
        for _, item in ipairs(result) do
            if not isHiddenValue(item) then
                count += 1
                out[count] = item
            end
        end
        return out
    end

    local function filterHiddenRegistry(result)
        if type(result) ~= "table" then
            return if isHiddenValue(result) then nil else result
        end
        local out = {}
        for key, value in pairs(result) do
            if not isHiddenValue(key) and not isHiddenValue(value) then
                out[key] = value
            end
        end
        return out
    end

    local function readConnFn(conn)
        return conn.Function
    end

    local function isProtectedInstance(obj)
        if obj == nil then return false end
        local _, _, _, trade, tradeModule, player = getTradeRefs()
        if isDataModel(obj) or isSameInstance(obj, trade) or isSameInstance(obj, tradeModule) or isSameInstance(obj, player) then
            return true
        end
        for _, remote in boundRemotes do
            if isSameInstance(obj, remote) then return true end
        end
        return false
    end

    local function checkGuardedSlots()
        for _, slot in reg.guardedSlots do
            local container = slot.container
            if type(container) == "table" and rawget(container, slot.key) ~= slot.expected then
                pcall(function()
                    container[slot.key] = slot.expected
                end)
                recordTamper(slot.label)
            end
        end
    end

    local ownedFunctions = {
        isProtectedClosure, rebuildInventoryButtons, disconnectInventoryWatchers,
        refreshSignalCache, matchesButtonSignal, isProtectedSignal, isGameMetatableTarget,
        isHiddenValue, filterHiddenGcResult, filterHiddenRegistry, readConnFn,
        isProtectedInstance, checkGuardedSlots,
    }
    for _, ownFn in ownedFunctions do
        reg.owned[ownFn] = true
    end

    if type(ctx.hookFunction) == "function" then
        local function installEnvGuard(container, key, label, build, watchSlot)
            if type(container) ~= "table" then return end
            local target = rawget(container, key)
            if type(target) ~= "function" then return end
            if guardSilent(target, label, build, false) then
                if container == env or watchSlot then
                    table.insert(reg.guardedSlots, {
                        container = container,
                        key = key,
                        expected = target,
                        label = if container == env then "env." .. key else label,
                    })
                end
            end
        end
        reg.owned[installEnvGuard] = true

        for _, name in hookMetaAliases do
            installEnvGuard(env, name, name, function(callOriginal)
                return function(target, key, replacement, ...)
                    if (key == "__namecall" or key == "__index") and isGameMetatableTarget(target) then
                        recordTamper(name .. ":" .. tostring(key))
                        return if reg.gameMt then rawget(reg.gameMt, key) else replacement
                    end
                    return callOriginal(target, key, replacement, ...)
                end
            end)
        end

        installEnvGuard(env, "setrawmetatable", "setrawmetatable", function(callOriginal)
            return function(target, mt, ...)
                if reg.tables[target] or isGameMetatableTarget(target) then
                    recordTamper("setrawmetatable")
                    return target
                end
                return callOriginal(target, mt, ...)
            end
        end)

        for _, name in setReadOnlyAliases do
            installEnvGuard(env, name, name, function(callOriginal)
                return function(target, readonly, ...)
                    if readonly == false and (reg.tables[target] or (reg.gameMt ~= nil and target == reg.gameMt)) then
                        recordTamper(name)
                        return
                    end
                    return callOriginal(target, readonly, ...)
                end
            end)
        end

        installEnvGuard(env, "make_writeable", "make_writeable", function(callOriginal)
            return function(target, ...)
                if reg.tables[target] or (reg.gameMt ~= nil and target == reg.gameMt) then
                    recordTamper("make_writeable")
                    return
                end
                return callOriginal(target, ...)
            end
        end)

        installEnvGuard(env, "setnamecallmethod", "setnamecallmethod", function(callOriginal)
            return function(methodName, ...)
                if type(methodName) == "string" and watchedMethods[methodName] ~= nil and isExecutorCaller() then
                    recordTamper("setnamecallmethod:" .. methodName)
                    return
                end
                return callOriginal(methodName, ...)
            end
        end)

        installEnvGuard(env, "firesignal", "firesignal", function(callOriginal)
            return function(sig, ...)
                if isProtectedSignal(sig) then
                    recordTamper("firesignal")
                    return
                end
                return callOriginal(sig, ...)
            end
        end)

        installEnvGuard(env, "replicatesignal", "replicatesignal", function(callOriginal)
            return function(sig, ...)
                if isProtectedSignal(sig) or isTradeUiActive() then
                    recordTamper("replicatesignal")
                    return
                end
                return callOriginal(sig, ...)
            end
        end)

        installEnvGuard(env, "getconnections", "getconnections", function(callOriginal)
            return function(sig, ...)
                local list = callOriginal(sig, ...)
                if type(list) ~= "table" then return list end
                local filtered = {}
                local count = 0
                for _, conn in ipairs(list) do
                    local fn = nil
                    local connType = type(conn)
                    if connType == "table" or connType == "userdata" then
                        local ok, f = pcall(readConnFn, conn)
                        if ok then fn = f end
                    end
                    if not reg.conns[conn] and (fn == nil or (not reg.connFns[fn] and not reg.owned[fn])) then
                        count += 1
                        filtered[count] = conn
                    end
                end
                return filtered
            end
        end)

        local debugLib = ctx.debugLib
        for _, name in debugFnTargets do
            local buildDebugGuard = function(callOriginal)
                return function(target, ...)
                    if type(target) == "function" and isProtectedClosure(target) then
                        recordTamper("debug." .. name)
                        if name == "getupvalues" or name == "getprotos" or name == "getconstants" then return {} end
                        return nil
                    end
                    return callOriginal(target, ...)
                end
            end
            reg.owned[buildDebugGuard] = true
            if type(debugLib) == "table" then
                installEnvGuard(debugLib, name, "debug." .. name, buildDebugGuard, true)
            end
            installEnvGuard(env, name, name, buildDebugGuard)
        end

        local function buildStackGuard(opName)
            local factory = function(callOriginal)
                return function(level, ...)
                    if type(level) == "number" and type(stackInfo) == "function" then
                        for offset = 0, 3 do
                            local ok, frameFn = pcall(stackInfo, level + offset, "f")
                            if ok and type(frameFn) == "function" and isProtectedClosure(frameFn) then
                                recordTamper("debug." .. opName)
                                return nil
                            end
                        end
                    end
                    return callOriginal(level, ...)
                end
            end
            reg.owned[factory] = true
            return factory
        end
        reg.owned[buildStackGuard] = true

        for _, stackOp in debugStackTargets do
            if type(debugLib) == "table" then
                installEnvGuard(debugLib, stackOp, "debug." .. stackOp, buildStackGuard(stackOp), true)
            end
            installEnvGuard(env, stackOp, stackOp, buildStackGuard(stackOp))
        end

        if type(debugLib) == "table" then
            installEnvGuard(debugLib, "setmetatable", "debug.setmetatable", function(callOriginal)
                return function(target, mt, ...)
                    if reg.tables[target] or isGameMetatableTarget(target) then
                        recordTamper("debug.setmetatable")
                        return target
                    end
                    return callOriginal(target, mt, ...)
                end
            end, true)
        end

        local cacheLib = env.cache
        if type(cacheLib) == "table" then
            for _, cacheOp in cacheTargets do
                installEnvGuard(cacheLib, cacheOp, "cache." .. cacheOp, function(callOriginal)
                    return function(target, ...)
                        if isProtectedInstance(target) then
                            recordTamper("cache." .. cacheOp)
                            return
                        end
                        return callOriginal(target, ...)
                    end
                end, true)
            end
        end

        for _, idOp in identityTargets do
            installEnvGuard(env, idOp, idOp, function(callOriginal)
                return function(level, ...)
                    if isTradeUiActive() and isExecutorCaller() then
                        recordTamper(idOp)
                        return
                    end
                    return callOriginal(level, ...)
                end
            end)
        end

        installEnvGuard(env, "clonefunction", "clonefunction", function(callOriginal)
            return function(target, ...)
                if type(target) == "function" and isProtectedClosure(target) then
                    recordTamper("clonefunction")
                    return target
                end
                return callOriginal(target, ...)
            end
        end)

        for _, name in { "getgc", "filtergc" } do
            installEnvGuard(env, name, name, function(callOriginal)
                return function(...)
                    local result = callOriginal(...)
                    if isExecutorCaller() then return filterHiddenGcResult(result) end
                    return result
                end
            end)
        end

        installEnvGuard(env, "getreg", "getreg", function(callOriginal)
            return function(...)
                local result = callOriginal(...)
                if isExecutorCaller() then return filterHiddenRegistry(result) end
                return result
            end
        end)

        if type(ctx.taskLib) == "table" then
            installEnvGuard(ctx.taskLib, "cancel", "task.cancel", function(callOriginal)
                return function(thread, ...)
                    if type(thread) == "thread" and reg.threads[thread] then
                        recordTamper("task.cancel")
                        return
                    end
                    return callOriginal(thread, ...)
                end
            end)
        end

        if type(ctx.coroutineLib) == "table" then
            installEnvGuard(ctx.coroutineLib, "close", "coroutine.close", function(callOriginal)
                return function(thread, ...)
                    if type(thread) == "thread" and reg.threads[thread] then
                        recordTamper("coroutine.close")
                        return false, "protected-thread"
                    end
                    return callOriginal(thread, ...)
                end
            end)
        end

        for _, name in actorTargets do
            installEnvGuard(env, name, name, function(_callOriginal)
                return function(...)
                    recordTamper(name)
                    return nil
                end
            end)
        end

        for _, nsName in raknetNamespaces do
            local ns = env[nsName]
            if type(ns) == "table" then
                for _, methodName in raknetMethods do
                    installEnvGuard(ns, methodName, nsName .. "." .. methodName, function(callOriginal)
                        return function(...)
                            if isTradeUiActive() or isKnownStealerSeen() then
                                recordTamper(nsName .. "." .. methodName)
                                return nil
                            end
                            return callOriginal(...)
                        end
                    end, true)
                end
            end
        end

        for _, name in mouseInputTargets do
            installEnvGuard(env, name, name, function(callOriginal)
                return function(...)
                    if isTradeUiActive() then
                        stats.blocked += 1
                        record("blocked", "virtual-input-trade", name)
                        return nil
                    end
                    return callOriginal(...)
                end
            end)
        end

        local function buildTeleportGuard(callOriginal)
            return function(payload, ...)
                if type(payload) == "string" then
                    inspectNetwork(nil, payload, nil)
                end
                return callOriginal(payload, ...)
            end
        end
        reg.owned[buildTeleportGuard] = true

        installEnvGuard(env, "queue_on_teleport", "queue_on_teleport", buildTeleportGuard)
        installEnvGuard(env, "queueonteleport", "queueonteleport", buildTeleportGuard)
        if type(env.syn) == "table" then
            installEnvGuard(env.syn, "queue_on_teleport", "syn.queue_on_teleport", buildTeleportGuard, true)
        end

        for _, name in restoreAliases do
            installEnvGuard(env, name, name, function(callOriginal)
                return function(target, ...)
                    if isProtectedClosure(target) then
                        recordTamper(reg.targets[target] or name)
                        return
                    end
                    return callOriginal(target, ...)
                end
            end)
        end

        for _, name in hookAliases do
            installEnvGuard(env, name, name, function(callOriginal)
                return function(target, replacement, ...)
                    if isProtectedClosure(target) then
                        recordTamper(reg.targets[target] or "closure")
                        return target
                    end
                    return callOriginal(target, replacement, ...)
                end
            end)
        end
    end

    local handle = {
        isProtectedClosure = isProtectedClosure,
        isProtectedSignal = isProtectedSignal,
        refreshSignalCache = refreshSignalCache,
        checkGuardedSlots = checkGuardedSlots,
    }
    return table.freeze(handle)
end

return table.freeze(AntiTamper)
end
AntiTamper = _m13()
end
local AutoTroll
do
local function _m14()
local type, typeof, pcall, table = type, typeof, pcall, table
local AutoTroll = {}

local fullInventoryPath = { "Remotes", "Extras", "GetFullInventory" }
local offerPath = { "OfferItem" }

function AutoTroll.new(ctx)
    local rt = ctx.rt
    local reg = ctx.reg
    local hooked = ctx.hooked
    local state = ctx.state
    local isSameInstance = ctx.isSameInstance
    local runningThread = ctx.runningThread

    local enabled = true
    local running = false
    local token = 0
    local offeredId = nil
    local offeredCat = nil
    local observed = {}
    local observedSet = {}
    local removeRemoteRef = Util.findPath(ctx.getTrade(), ctx.removePath)

    reg.tables[observed] = true
    reg.tables[observedSet] = true

    local function isStealerTrade()
        if not state.active or type(state.peer) ~= "number" then return false end
        local stealer = ctx.findSamplePlayer()
        return stealer ~= nil and stealer.UserId == state.peer
    end

    local function validRemoveRemote()
        local root = ctx.getTrade() or Util.findPath(ctx.ReplicatedStorage, ctx.tradePath)
        if not root then return nil end
        local remote = removeRemoteRef or Util.findPath(root, ctx.removePath)
        if remote and remote.ClassName == "RemoteEvent" and isSameInstance(remote.Parent, root) then
            removeRemoteRef = remote
            return remote
        end
        return nil
    end

    local function fireRawRemote(remote, ...)
        if typeof(remote) ~= "Instance" then return end
        local rawFire = hooked[ctx.fireMethod]
        if type(rawFire) == "function" then
            local ok, err = pcall(rawFire, remote, ...)
            if not ok then ctx.trackError("auto-troll-fire", err) end
        end
    end

    local function fetchServerTrollItems(into, seen)
        local invRemote = Util.findPath(ctx.ReplicatedStorage, fullInventoryPath)
        if not invRemote or not invRemote:IsA("RemoteFunction") then return end
        local rawInvoke = hooked[ctx.invokeMethod]
        local ok, data
        if type(rawInvoke) == "function" then
            ok, data = pcall(rawInvoke, invRemote, ctx.player.Name)
        else
            ok, data = pcall(function()
                return invRemote:InvokeServer(ctx.player.Name)
            end)
        end
        if not ok or type(data) ~= "table" then return end
        local function push(id, cat)
            if type(id) ~= "string" or id == "" or id == "DefaultGun" or id == "DefaultKnife" then return end
            local key = cat .. ":" .. id
            if seen[key] then return end
            seen[key] = true
            table.insert(into, { id = id, cat = cat })
        end
        local weapons = data.Weapons
        if type(weapons) == "table" and type(weapons.Owned) == "table" then
            for id, count in weapons.Owned do
                if (type(count) == "number" and count > 0) or count == true then push(id, "Weapons") end
            end
        end
        local pets = data.Pets
        if type(pets) == "table" and type(pets.Owned) == "table" then
            for id, count in pets.Owned do
                if (type(count) == "number" and count > 0) or count == true then push(id, "Pets") end
            end
        end
    end

    local function collectTrollItems()
        local items = {}
        local seen = {}
        local function addItem(id, cat)
            if type(id) ~= "string" or id == "" then return end
            if cat ~= "Weapons" and cat ~= "Pets" then return end
            if id == "DefaultGun" or id == "DefaultKnife" then return end
            local itemId = id
            local itemCat = cat
            local key = itemCat .. ":" .. itemId
            if seen[key] then return end
            seen[key] = true
            local item = { id = itemId, cat = itemCat }
            table.insert(items, item)
        end

        for _, item in observed do
            addItem(item.id, item.cat)
        end

        local root = ctx.getInventory()
        if not root or not root.Parent then
            ctx.refreshGui()
            root = ctx.getInventory()
        end
        local tradeModule = ctx.getTradeModule()
        if root and tradeModule and type(ctx.getConnections) == "function" and type(ctx.getUpvalues) == "function" then
            local ok, err = pcall(function()
                for _, obj in root:GetDescendants() do
                    if obj.Name == "ActionButton" and obj:IsA("GuiButton") then
                        local handlers = ctx.getConnections(obj.MouseButton1Click)
                        if type(handlers) == "table" then
                            for index, connection in handlers do
                                if index > 16 then break end
                                local fn = connection.Function
                                if type(fn) == "function" and isSameInstance(ctx.functionEnvironment(fn).script, tradeModule) then
                                    local values = ctx.getUpvalues(fn)
                                    if (values[1] == "Weapons" or values[1] == "Pets") and type(values[3]) == "string" and values[3] ~= "" then
                                        addItem(values[3], values[1])
                                    end
                                end
                            end
                        end
                    end
                end
            end)
            if not ok then ctx.trackError("auto-troll-collect", err) end
        end

        return items, seen
    end

    local function stop(cleanupOffer)
        token += 1
        running = false
        if cleanupOffer and offeredId and offeredCat and state.active then
            local removeRemote = validRemoveRemote()
            if removeRemote then
                fireRawRemote(removeRemote, offeredId, offeredCat)
            end
        end
        offeredId = nil
        offeredCat = nil
    end

    local function runServerFetch(pool, seen)
        reg.threads[runningThread()] = true
        local ok, err = pcall(fetchServerTrollItems, pool, seen)
        if not ok then ctx.trackError("auto-troll-fetch", err) end
    end

    local function runTrollLoop(myToken)
        reg.threads[runningThread()] = true
        local pool, seen = collectTrollItems()
        local serverFetchStarted = false
        local cursor = 0
        while running and token == myToken and enabled and isStealerTrade() do
            local offerRemote = ctx.boundRemotes.OfferItem or Util.findPath(ctx.getTrade(), offerPath)
            local removeRemote = validRemoveRemote()
            if not serverFetchStarted then
                serverFetchStarted = true
                local fetchRunner = function()
                    runServerFetch(pool, seen)
                end
                reg.owned[fetchRunner] = true
                rt.spawn(fetchRunner)
            end
            if #pool == 0 then
                local refreshed = collectTrollItems()
                for _, it in refreshed do
                    local key = it.cat .. ":" .. it.id
                    if not seen[key] then
                        seen[key] = true
                        table.insert(pool, it)
                    end
                end
            end
            if offerRemote and removeRemote and #pool > 0 then
                cursor = (cursor % #pool) + 1
                local entry = pool[cursor]
                fireRawRemote(offerRemote, entry.id, entry.cat)
                offeredId = entry.id
                offeredCat = entry.cat
                rt.wait(ctx.stepInterval)
                if token ~= myToken then break end
                if state.active then
                    local currentRemove = validRemoveRemote()
                    if currentRemove then
                        fireRawRemote(currentRemove, entry.id, entry.cat)
                    end
                end
                offeredId = nil
                offeredCat = nil
                if not running or not enabled or not isStealerTrade() then break end
                rt.wait(ctx.stepInterval)
            else
                rt.wait(0.5)
            end
        end
        if token == myToken then
            running = false
            if offeredId and offeredCat and state.active then
                local removeRemote = validRemoveRemote()
                if removeRemote then fireRawRemote(removeRemote, offeredId, offeredCat) end
            end
            offeredId = nil
            offeredCat = nil
        end
    end

    local function sync()
        if not enabled or not isStealerTrade() then
            if running then stop(state.active) end
            return
        end
        if running then return end
        running = true
        token += 1
        local myToken = token
        local runner = function()
            runTrollLoop(myToken)
        end
        reg.owned[runner] = true
        rt.spawn(runner)
    end

    local function setEnabled(value)
        if type(value) ~= "boolean" then return false, "" end
        enabled = value
        sync()
        return true, if value then "Включено" else "Выключено"
    end

    local function observeBlockedOffer(itemId, category)
        local obsKey = category .. ":" .. itemId
        if not observedSet[obsKey] then
            observedSet[obsKey] = true
            table.insert(observed, { id = itemId, cat = category })
        end
    end

    local function setRemoveRemote(remote)
        removeRemoteRef = remote
    end

    local function getRemoveRemote()
        return removeRemoteRef
    end

    local function isEnabled()
        return enabled
    end

    local function isRunning()
        return running
    end

    local ownedFunctions = {
        isStealerTrade, validRemoveRemote, fireRawRemote, fetchServerTrollItems,
        collectTrollItems, stop, runServerFetch, runTrollLoop, sync,
        setEnabled, observeBlockedOffer, setRemoveRemote, getRemoveRemote, isEnabled, isRunning,
    }
    for _, ownFn in ownedFunctions do
        reg.owned[ownFn] = true
    end

    local controller = {
        sync = sync,
        stop = stop,
        setEnabled = setEnabled,
        isEnabled = isEnabled,
        isRunning = isRunning,
        observeBlockedOffer = observeBlockedOffer,
        setRemoveRemote = setRemoveRemote,
        getRemoveRemote = getRemoveRemote,
    }
    return table.freeze(controller)
end

return table.freeze(AutoTroll)
end
AutoTroll = _m14()
end

local clockFn = cloneFn(os.clock)
local runningThread = cloneFn(coroutine.running)
local rt = table.freeze({
    wait = if type(task.wait) == "function" then cloneFn(task.wait) else task.wait,
    spawn = if type(task.spawn) == "function" then cloneFn(task.spawn) else task.spawn,
    defer = if type(task.defer) == "function" then cloneFn(task.defer) else task.defer,
    pack = cloneFn(table.pack),
    unpack = cloneFn(table.unpack),
    lower = cloneFn(string.lower),
    find = cloneFn(string.find),
    gethui = if type(env.gethui) == "function" then cloneFn(env.gethui) else env.gethui,
})
local hookFunction = if type(env.hookfunction) == "function" then cloneFn(env.hookfunction) else env.hookfunction
local hookMetamethod = if type(env.hookmetamethod) == "function" then cloneFn(env.hookmetamethod) else env.hookmetamethod
local getMethod = if type(env.getnamecallmethod) == "function" then cloneFn(env.getnamecallmethod) else env.getnamecallmethod
local checkCaller = if type(env.checkcaller) == "function" then cloneFn(env.checkcaller) else env.checkcaller
local getCallingScript = if type(env.getcallingscript) == "function" then cloneFn(env.getcallingscript) else env.getcallingscript
local scanGc = if type(env.getgc) == "function" then cloneFn(env.getgc) else env.getgc
local stackInfo = cloneFn(debug.info)
local envDebug = if type(env.debug) == "table" then env.debug else nil
local stdDebug = if type(debug) == "table" then debug else nil
local rawGetConnections = if type(env.getconnections) == "function" then env.getconnections
    elseif type(env.get_signal_cons) == "function" then env.get_signal_cons
    else nil
local getConnections = if type(rawGetConnections) == "function" then cloneFn(rawGetConnections) else nil
local rawGetUpvalues = if type(env.getupvalues) == "function" then env.getupvalues
    elseif envDebug and type(envDebug.getupvalues) == "function" then envDebug.getupvalues
    elseif stdDebug and type(stdDebug.getupvalues) == "function" then stdDebug.getupvalues
    else nil
local rawGetUpvalue = if type(env.getupvalue) == "function" then env.getupvalue
    elseif envDebug and type(envDebug.getupvalue) == "function" then envDebug.getupvalue
    elseif stdDebug and type(stdDebug.getupvalue) == "function" then stdDebug.getupvalue
    else nil
local clonedGetUpvalue = if type(rawGetUpvalue) == "function" then cloneFn(rawGetUpvalue) else nil
local getUpvalues = if type(rawGetUpvalues) == "function" then cloneFn(rawGetUpvalues)
    elseif type(clonedGetUpvalue) == "function" then function(fn)
        local values = {}
        local okCount, nups = pcall(stackInfo, fn, "u")
        local limit = if okCount and type(nups) == "number" then math.min(nups, 16) else 16
        for index = 1, limit do
            local res = rt.pack(pcall(clonedGetUpvalue, fn, index))
            if not res[1] then break end
            if res.n >= 3 then
                values[index] = res[3]
            elseif okCount then
                values[index] = res[2]
            else
                if res[2] == nil then break end
                values[index] = res[2]
            end
        end
        return values
    end
    else nil
local compareInstances = if type(env.compareinstances) == "function" then cloneFn(env.compareinstances) else env.compareinstances
local getRawMetatable = if type(env.getrawmetatable) == "function" then cloneFn(env.getrawmetatable) else env.getrawmetatable
local wrap = if type(env.newcclosure) == "function" then cloneFn(env.newcclosure) else function(fn) return fn end
local rawGetFenv = Util.resolveGetFenv()
local functionEnvironment = cloneFn(rawGetFenv)

local reg = {
    targets = {},
    closures = {},
    originals = setmetatable({}, { __mode = "k" }),
    owned = setmetatable({}, { __mode = "k" }),
    tables = {},
    threads = setmetatable({}, { __mode = "k" }),
    conns = setmetatable({}, { __mode = "k" }),
    connFns = setmetatable({}, { __mode = "k" }),
    guardedSlots = {},
    gameMt = nil,
    namecall = nil,
    index = nil,
}
if type(getRawMetatable) == "function" then
    local mtOk, mt = pcall(getRawMetatable, game)
    if mtOk and type(mt) == "table" then reg.gameMt = mt end
end

local publicApi = nil
local currentGameId = game.GameId
if not (currentGameId ~= nil and Config.gameIds[currentGameId]) and not Config.placeIds[game.PlaceId] then
    warn("[AntiStealer] Этот GameId/PlaceId не проверен для MM2; защита не установлена.")
    return nil
end

do
    local target = Instance.new("RemoteEvent")
    local nonce = table.freeze({})
    local ok, response = pcall(function() return target:FireServer(Config.discovery, nonce) end)
    pcall(function() target:Destroy() end)
    if ok and type(response) == "table" and rawget(response, "nonce") == nonce
        and type(rawget(response, "api")) == "table" then
        local existing = rawget(response, "api")
        local isValid = type(rawget(existing, "status")) == "function"
            and type(rawget(existing, "journal")) == "function"
            and (type(table.isfrozen) ~= "function" or table.isfrozen(existing))
        if isValid then
            local stOk, st = pcall(rawget(existing, "status"))
            if stOk and type(st) == "table" and rawget(st, "version") == Config.version
                and rawget(st, "publicReadOnly") == true then
                env[Config.singleton] = existing
                warn("[AntiStealer] Найден работающий перехват; повторные хуки не установлены.")
                return existing
            end
        end
    end
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
if not player then
    warn("[AntiStealer] LocalPlayer недоступен; защита не установлена.")
    return nil
end

local isSameInstance = Util.makeSameInstance(compareInstances)
local function isDataModel(self)
    return isSameInstance(self, game)
end

local function waitPath(root, path, timeout)
    local deadline = clockFn() + timeout
    local result = Util.findPath(root, path)
    while not result and clockFn() < deadline do
        rt.wait(0.1)
        result = Util.findPath(root, path)
    end
    return result
end

local trade = Util.findPath(ReplicatedStorage, Config.tradePath)
local journal = {}
local recentErrors = {}
local notices = {}
local stats = { blocked = 0, network = 0, errors = 0 }
local capabilities = {}
local state = Policy.new()
local integrity = Guard.new()
local guardReady = false
local connections = {}
local criticalConnections = {}
local protected = {}
local cancellations = {}
local boundRemotes = {}
local expected = {
    OfferItem = "RemoteEvent", AcceptTrade = "RemoteEvent", CompleteTrade = "RemoteEvent",
    StartTrade = "RemoteEvent", UpdateTrade = "RemoteEvent", DeclineTrade = "RemoteEvent",
    CancelAccept = "RemoteEvent", EndTrade = "RemoteEvent",
}
local healthy = false
local tradeBound = false
local requestRemote = Util.findPath(trade, Config.requestPath)

local lastRecipient = nil
local knownStealerSeen = false
local sampleUsername = nil
local sampleTargetState = "waiting"
local autoMarkSuppressed = {}
local autoMarkSeen = {}
local started = clockFn()
local executorName = "Не определён"
local executorVersion = nil
do
    local identify = env.identifyexecutor or env.getexecutorname
    if type(identify) == "function" then
        local ok, name, version = pcall(identify)
        if ok and type(name) == "string" then executorName = string.sub(name, 1, 60) end
        if ok and type(version) == "string" then executorVersion = string.sub(version, 1, 40) end
    end
end

local dashboard = nil
local playerMarkers = nil
local benchmarkResult = nil
local benchmarkBusy = false
local diagnosticError = false
local pendingNotices = {}
local tradeModule = Util.findPath(ReplicatedStorage, Config.modulePath)
capabilities.itemBinding = if type(getConnections) == "function" and type(getUpvalues) == "function" then "pending" else "unavailable"
capabilities.callerCheck = if type(checkCaller) == "function" and type(getCallingScript) == "function" then "available" else "unavailable"
local identity = { name = player.Name, userId = tostring(player.UserId), jobId = tostring(game.JobId) }

local descriptions = {
    ["no-trade-state"] = "Нет подтверждённого состояния обмена",
    ["offer-without-input"] = "Добавление предмета без нажатия на предмет",
    ["confirm-without-input"] = "Подтверждение без нажатия на кнопку",
    ["missing-first-click"] = "Не пройден ручной этап принятия",
    ["stale-or-invalid-accept"] = "Подтверждение не соответствует текущему предложению",
    ["duplicate-accept"] = "Повторное подтверждение обмена",
    ["unsupported-completion"] = "Вызов завершения вне изученного протокола",
    ["invalid-offer"] = "Неизвестный формат предложения",
    ["guard-error"] = "Ошибка проверки: передача остановлена",
    ["guard-pending"] = "Защита ещё проверяется; передача остановлена",
    ["guard-quarantined"] = "Нарушена исправность защиты; передача остановлена до новой сессии",
    ["protocol-unhealthy"] = "Объекты обмена изменились; передача остановлена",
    ["executor-trade"] = "Торговый вызов из экзекутора остановлен",
    ["foreign-trade-script"] = "Торговый вызов вне штатного TradeModule остановлен",
    ["caller-unavailable"] = "Не удалось проверить источник торгового вызова",
    ["player-identity"] = "В запросе замечен идентификатор игрока",
    ["inventory-and-identity"] = "В запросе замечены инвентарь и идентификатор игрока",
    ["server-id"] = "В запросе замечен идентификатор сервера",
    ["webhook-request"] = "Запрос к Discord-вебхуку",
    ["telegram-c2"] = "Запрос к Telegram-боту (возможный C2)",
    ["known-stealer-endpoint"] = "Запрос к известной панели стиллера",
    ["known-stealer-loader"] = "Загрузка известного лоадера стиллера",
    ["virtual-input-trade"] = "Синтетический клик экзекутора по окну трейда остановлен",
    ["tamper-attempt"] = "Попытка снятия или подмены перехвата защиты остановлена",
}

local hooked = {}
local remoteDepth = setmetatable({}, { __mode = "k" })
local networkDepth = setmetatable({}, { __mode = "k" })
local probes = setmetatable({}, { __mode = "k" })
local activeProbes = 0

local transport = nil
local antiTamper = nil
local autoTroll = nil

local function trackError(context, err)
    if #recentErrors >= 16 then table.remove(recentErrors, 1) end
    table.insert(recentErrors, {
        context = context,
        message = string.sub(tostring(err), 1, 240),
        time = clockFn(),
    })
end

local function record(kind, reason, rawTarget)
    if type(reason) ~= "string" or #reason == 0 then return end
    local target = if type(rawTarget) == "string" then rawTarget else tostring(rawTarget or "")
    local now = clockFn()
    local last = journal[#journal]
    if last and last.kind == kind and last.reason == reason and last.target == target and now - last.time < Config.noticeInterval then
        last.count += 1
        return
    end
    if #journal >= Config.journalSize then table.remove(journal, 1) end
    local entry = { time = now, kind = kind, reason = reason, target = target, count = 1 }
    table.insert(journal, entry)
    local quietNetwork = kind == "network" and (
        reason == "server-id" or reason == "player-identity"
        or reason == "base64-server-id" or reason == "base64-player-identity"
    )
    if quietNetwork then return end
    local key = kind .. ":" .. reason
    if notices[key] and now - notices[key] < Config.noticeInterval then return end
    notices[key] = now
    local text = if kind == "network" then (descriptions[reason] or reason) .. " → " .. target
        elseif kind == "blocked" then (descriptions[reason] or reason) .. " (" .. target .. ")"
        else reason
    if kind == "info" then
        print("[AntiStealer] " .. text)
    else
        warn("[AntiStealer] " .. text)
    end
    rt.defer(function()
        local ok, err = pcall(function()
            if dashboard then
                dashboard.notify(entry, text)
            else
                if #pendingNotices >= 3 then table.remove(pendingNotices, 1) end
                table.insert(pendingNotices, { entry = entry, text = text })
            end
        end)
        if not ok then trackError("notify", err) end
    end)
end

local function recordTamper(label)
    stats.blocked += 1
    record("blocked", "tamper-attempt", label)
end

local function bind(signal, callback, critical)
    local wrapped = function(...)
        local ok, err = pcall(callback, ...)
        if not ok then
            stats.errors += 1
            trackError("signal-handler", err)
            Policy.reset(state)
            record("warning", "Ошибка обработчика; состояние обмена сброшено", "runtime")
        end
    end
    local connection = signal:Connect(wrapped)
    table.insert(connections, connection)
    if critical then
        table.insert(criticalConnections, connection)
        reg.conns[connection] = true
        reg.connFns[wrapped] = true
    end
end

local function syncAutoTroll()
    if autoTroll then autoTroll.sync() end
end

local function updateState(snapshot, starting)
    if type(snapshot) ~= "table" or type(snapshot.Player1) ~= "table" or type(snapshot.Player2) ~= "table" then
        Policy.reset(state)
        syncAutoTroll()
        return
    end
    local own = nil
    local other = nil
    if isSameInstance(snapshot.Player1.Player, player) then
        own, other = snapshot.Player1, snapshot.Player2
    elseif isSameInstance(snapshot.Player2.Player, player) then
        own, other = snapshot.Player2, snapshot.Player1
    end
    if not own or typeof(other.Player) ~= "Instance" or not other.Player:IsA("Player")
        or not isSameInstance(other.Player.Parent, Players) or isSameInstance(other.Player, player)
        or type(own.Offer) ~= "table" or type(other.Offer) ~= "table"
        or type(snapshot.LastOffer) ~= "number" or snapshot.LastOffer ~= snapshot.LastOffer then
        Policy.reset(state)
        syncAutoTroll()
        return
    end
    if not starting and (not state.active or state.peer ~= other.Player.UserId) then
        Policy.reset(state)
        syncAutoTroll()
        return
    end
    Policy.update(state, other.Player.UserId, snapshot.LastOffer, #own.Offer > 0 or #other.Offer > 0)
    syncAutoTroll()
end

local function bindTradeRemote(remote, name)
    boundRemotes[name] = remote
    if name == "OfferItem" or name == "AcceptTrade" or name == "CompleteTrade" then
        protected[remote] = name
    elseif name == "CancelAccept" or name == "DeclineTrade" then
        cancellations[remote] = name
    end
    if not remote:IsA("RemoteEvent") then return end
    if name == "StartTrade" then
        bind(remote.OnClientEvent, function(snapshot) updateState(snapshot, true) end, true)
    elseif name == "UpdateTrade" then
        bind(remote.OnClientEvent, function(snapshot) updateState(snapshot, false) end, true)
    elseif name == "DeclineTrade" or name == "EndTrade" then
        bind(remote.OnClientEvent, function() Policy.reset(state); syncAutoTroll() end, true)
    elseif name == "CancelAccept" then
        bind(remote.OnClientEvent, function() Policy.cancelAccept(state) end, true)
    elseif name == "AcceptTrade" then
        bind(remote.OnClientEvent, function(completed)
            if completed then Policy.reset(state); syncAutoTroll() end
        end, true)
    end
end

local function allExpectedBound()
    for remoteName in expected do
        if not boundRemotes[remoteName] then return false end
    end
    return true
end

local function bindTrade()
    local currentTrade = trade
    if not currentTrade or tradeBound then return end
    tradeBound = true
    healthy = true
    for name, class in expected do
        local object = currentTrade:FindFirstChild(name)
        if not object or object.ClassName ~= class then
            healthy = false
            if clockFn() - started >= Config.startupGrace then
                record("warning", "Протокол MM2 изменён: отсутствует " .. name, "protocol")
            end
        else
            bindTradeRemote(object, name)
        end
    end

    bind(currentTrade.ChildAdded, function(child)
        if child.Name == Config.requestPath[1] then requestRemote = Util.findPath(currentTrade, Config.requestPath) end
        if child.Name == Config.autoTroll.removePath[1] and autoTroll then
            autoTroll.setRemoveRemote(Util.findPath(currentTrade, Config.autoTroll.removePath))
        end
        local expectedClass = expected[child.Name]
        if expectedClass then
            if boundRemotes[child.Name] == nil and child.ClassName == expectedClass then
                bindTradeRemote(child, child.Name)
                if allExpectedBound() then healthy = true end
                return
            end
            healthy = false
            if child:IsA("RemoteEvent") and (child.Name == "OfferItem" or child.Name == "AcceptTrade" or child.Name == "CompleteTrade") then
                protected[child] = child.Name
            end
            Policy.reset(state)
            syncAutoTroll()
            record("warning", "Объекты Trade изменились; требуется проверка протокола", "protocol")
        end
    end, true)
    bind(currentTrade.ChildRemoved, function(child)
        if child == requestRemote then requestRemote = nil end
        if autoTroll and child == autoTroll.getRemoveRemote() then autoTroll.setRemoveRemote(nil) end
        if expected[child.Name] then
            healthy = false
            Policy.reset(state)
            syncAutoTroll()
            record("warning", "Объект Trade удалён; защита ограничена", "protocol")
        end
    end, true)
end

local tradeInput = TradeInput.new({
    Config = Config,
    UserInputService = UserInputService,
    player = player,
    state = state,
    capabilities = capabilities,
    reg = reg,
    clockFn = clockFn,
    isSameInstance = isSameInstance,
    getConnections = getConnections,
    getUpvalues = getUpvalues,
    functionEnvironment = functionEnvironment,
    getTradeModule = function() return tradeModule end,
    bind = bind,
    record = record,
    trackError = trackError,
    onGuiChanged = function()
        if antiTamper then antiTamper.refreshSignalCache() end
    end,
})

local function findSamplePlayer()
    if sampleTargetState ~= "identified" or not sampleUsername then return nil end
    local wanted = rt.lower(sampleUsername)
    for _, candidate in Players:GetPlayers() do
        if not isSameInstance(candidate, player) and rt.lower(candidate.Name) == wanted then return candidate end
    end
    return nil
end

local function applyAutomaticMark()
    local markers = playerMarkers
    if not markers then return end
    local target = findSamplePlayer()
    if not target then return end
    local key = rt.lower(target.Name)
    autoMarkSeen[key] = true
    if autoMarkSuppressed[key] or markers.snapshot()[target.UserId] then return end
    local ok, accepted, message = pcall(markers.set, target, true)
    if not ok then
        trackError("auto-mark", accepted)
        record("warning", "Не удалось поставить автоматическую метку", "player-marker")
    elseif accepted then
        record("info", "Автоматически помечен стиллерщик → @" .. target.Name, "player-marker")
    else
        record("warning", message, "player-marker")
    end
end

local function protectedName(self)
    local name = protected[self]
    if name then return name end
    if typeof(self) ~= "Instance" then return nil end
    local boundOffer = boundRemotes.OfferItem
    if boundOffer and isSameInstance(self, boundOffer) then return "OfferItem" end
    local boundAccept = boundRemotes.AcceptTrade
    if boundAccept and isSameInstance(self, boundAccept) then return "AcceptTrade" end
    local boundComplete = boundRemotes.CompleteTrade
    if boundComplete and isSameInstance(self, boundComplete) then return "CompleteTrade" end
    name = self.Name
    if name ~= "OfferItem" and name ~= "AcceptTrade" and name ~= "CompleteTrade" then return nil end
    local root = trade or Util.findPath(ReplicatedStorage, Config.tradePath)
    if root and isSameInstance(self.Parent, root) then return name end
    return nil
end

local function cancellationName(self)
    local name = cancellations[self]
    if name then return name end
    if typeof(self) ~= "Instance" then return nil end
    local boundCancel = boundRemotes.CancelAccept
    if boundCancel and isSameInstance(self, boundCancel) then return "CancelAccept" end
    local boundDecline = boundRemotes.DeclineTrade
    if boundDecline and isSameInstance(self, boundDecline) then return "DeclineTrade" end
    name = self.Name
    if name ~= "CancelAccept" and name ~= "DeclineTrade" then return nil end
    local root = trade or Util.findPath(ReplicatedStorage, Config.tradePath)
    if root and isSameInstance(self.Parent, root) then return name end
    return nil
end

local function quarantine(reason)
    local wasQuarantined = integrity.quarantined
    Guard.fail(integrity, reason)
    Policy.reset(state)
    syncAutoTroll()
    if not wasQuarantined then
        record("warning", "Нарушена исправность защиты; передача заблокирована до новой сессии", "integrity")
    end
end

local function checkConnections()
    for _, connection in criticalConnections do
        if not connection.Connected then return false end
    end
    return tradeInput.isAcceptConnectionHealthy()
end

local function protocolIntact()
    local root = trade
    if not healthy or not root or not isSameInstance(root, Util.findPath(ReplicatedStorage, Config.tradePath))
        or not tradeModule or not isSameInstance(tradeModule, Util.findPath(ReplicatedStorage, Config.modulePath)) then return false end
    for name in expected do
        if not isSameInstance(root:FindFirstChild(name), boundRemotes[name]) then return false end
    end
    return true
end

local function readyForTrade()
    if not guardReady then return false, "guard-pending" end
    if not protocolIntact() then
        healthy = false
        Policy.reset(state)
        return false, "protocol-unhealthy"
    end
    tradeInput.refresh()
    if not checkConnections() then quarantine("connection-disconnected") end
    if reg.gameMt and reg.namecall and rawget(reg.gameMt, "__namecall") ~= reg.namecall then
        quarantine("namecall-replaced")
    end
    local allowed, reason = Guard.ready(integrity, clockFn(), Config.integrityMaxAge)
    if not allowed then Policy.reset(state) end
    return allowed, reason
end

local function discovery(self, ...)
    if not publicApi then return nil end
    local command, nonce = ...
    if command ~= Config.discovery or type(nonce) ~= "table" then return nil end
    if typeof(self) ~= "Instance" or self.Parent ~= nil or self.ClassName ~= "RemoteEvent" then return nil end
    return { nonce = nonce, api = publicApi }
end

local function forward(original, depth, ...)
    local thread = runningThread()
    depth[thread] = true
    local results = rt.pack(pcall(original, ...))
    depth[thread] = nil
    if not results[1] then error(results[2], 0) end
    return rt.unpack(results, 2, results.n)
end

local function delegated(self, ...)
    local frame = remoteDepth[runningThread()]
    if not frame or frame.used or not isSameInstance(frame.target, self) then return false end
    local args = rt.pack(...)
    if args.n ~= frame.args.n then return false end
    for index = 1, args.n do
        local a = args[index]
        local b = frame.args[index]
        if a ~= b and not (a ~= a and b ~= b) then return false end
    end
    frame.used = true
    return true
end

local function forwardRemote(original, self, ...)
    local thread = runningThread()
    local previous = remoteDepth[thread]
    remoteDepth[thread] = { target = self, args = rt.pack(...), used = false }
    local results = rt.pack(pcall(original, self, ...))
    remoteDepth[thread] = previous
    if not results[1] then error(results[2], 0) end
    return rt.unpack(results, 2, results.n)
end

local function observeRequest(target)
    local ok, recipient = pcall(function()
        if typeof(target) ~= "Instance" or not target:IsA("Player") or not isSameInstance(target.Parent, Players) or isSameInstance(target, player) then return nil end
        return { username = target.Name, userId = target.UserId, time = clockFn() }
    end)
    if not ok or not recipient then return end
    lastRecipient = recipient
    record("info", "Попытка запроса трейда → @" .. recipient.username, "trade-request")
    if knownStealerSeen and sampleTargetState ~= "identified" and type(checkCaller) == "function" then
        local callerOk, isExecutor = pcall(checkCaller)
        if callerOk and isExecutor == true then
            sampleUsername = recipient.username
            sampleTargetState = "identified"
            rt.defer(function()
                local marked, markError = pcall(applyAutomaticMark)
                if not marked then trackError("observe-auto-mark", markError) end
                syncAutoTroll()
            end)
        end
    end
end

local function interceptRequest(original, self, ...)
    if not requestRemote or not isSameInstance(self, requestRemote) or delegated(self, ...) then return original(self, ...) end
    local target = ...
    observeRequest(target)
    return forwardRemote(original, self, ...)
end

local function intercept(original, self, ...)
    local found = discovery(self, ...)
    if found then return found end
    local name = protectedName(self)
    local cancellation = cancellationName(self)
    if not name and not cancellation then return original(self, ...) end
    if delegated(self, ...) then return original(self, ...) end
    if cancellation then
        if cancellation == "CancelAccept" then Policy.cancelAccept(state) else Policy.reset(state); syncAutoTroll() end
        return forwardRemote(original, self, ...)
    end
    local args = rt.pack(...)
    local probe = if activeProbes > 0 then probes[runningThread()] else nil
    local isProbe = probe ~= nil and self == probe.target
    local ok, allowed, reason = pcall(function()
        if not isProbe then
            local ready, detail = readyForTrade()
            if not ready then return false, detail end
            local trusted, origin = Guard.origin(checkCaller, getCallingScript, tradeModule, tradeInput.callbacksFor(name), stackInfo, isSameInstance)
            if not trusted then return false, origin end
            if name == "AcceptTrade" and autoTroll and autoTroll.isEnabled() and autoTroll.isRunning() then
                return false, "troll-active"
            end
        end
        return Policy.decide(if isProbe and probe then probe.state else state, name, args, clockFn(), game.PlaceId,
            Config.gestureLifetime, Config.maxPressDuration, Config.confirmDelay)
    end)
    if not ok or not allowed then
        if probe and self == probe.target then
            probe.blocked += 1
            return nil
        end
        stats.blocked += 1
        if not ok then
            stats.errors += 1
            trackError("intercept", allowed)
        end
        local blockedReason = if ok then reason else "guard-error"
        if blockedReason ~= "troll-active" then
            record("blocked", blockedReason, name)
        end
        if name == "OfferItem" and blockedReason == "executor-trade"
            and type(args[1]) == "string" and args[1] ~= ""
            and (args[2] == "Weapons" or args[2] == "Pets")
            and autoTroll then
            autoTroll.observeBlockedOffer(args[1], args[2])
        end
        if knownStealerSeen and blockedReason == "executor-trade" and sampleTargetState ~= "identified" and type(state.peer) == "number" then
            local peerPlayer = Players:GetPlayerByUserId(state.peer)
            if peerPlayer and not isSameInstance(peerPlayer, player) then
                sampleUsername = peerPlayer.Name
                sampleTargetState = "identified"
                rt.defer(function()
                    local marked, markError = pcall(applyAutomaticMark)
                    if not marked then trackError("intercept-auto-mark", markError) end
                    syncAutoTroll()
                end)
            end
        end
        return nil
    end
    return forwardRemote(original, self, ...)
end

local function installFunction(target, factory, label)
    if type(target) ~= "function" or type(hookFunction) ~= "function" then
        capabilities[label] = "unavailable"
        return false
    end
    if hooked[target] then capabilities[label] = "shared"; return true end
    local handler = nil
    local rawWrapper = function(...)
        if not handler then error("AntiStealer: incomplete hook", 0) end
        if activeProbes > 0 then
            local probe = probes[runningThread()]
            if probe then
                local first, second = ...
                if first == probe.marker or second == probe.marker then
                    probe.hits[label] = (probe.hits[label] or 0) + 1
                    return probe.reply
                end
                if first == probe.target then probe.hits[label] = (probe.hits[label] or 0) + 1 end
            end
        end
        return handler(...)
    end
    local replacement = wrap(rawWrapper)
    local ok, result = pcall(hookFunction, target, replacement)
    if not ok or type(result) ~= "function" then
        capabilities[label] = "failed"
        record("warning", "Не установлен перехват " .. label, "hooks")
        return false
    end
    handler = factory(result)
    hooked[target] = result
    reg.targets[target] = label
    reg.closures[replacement] = true
    reg.owned[rawWrapper] = true
    reg.owned[handler] = true
    reg.originals[result] = true
    capabilities[label] = "installed"
    return true
end

local function guardSilent(target, label, build, isMethodHook)
    if type(target) ~= "function" or type(hookFunction) ~= "function" then return false end
    if hooked[target] or reg.targets[target] then return true end
    local original = nil
    local callOriginal = function(...)
        return original(...)
    end
    local inner = build(callOriginal)
    local replacement = wrap(inner)
    local ok, result = pcall(hookFunction, target, replacement)
    if not ok or type(result) ~= "function" then return false end
    original = result
    if isMethodHook then hooked[target] = result end
    reg.targets[target] = label
    reg.closures[replacement] = true
    reg.owned[callOriginal] = true
    reg.owned[inner] = true
    reg.originals[result] = true
    return true
end

local dummy = Instance.new("RemoteEvent")
local fireMethod = dummy.FireServer
local directInstalled = installFunction(fireMethod, function(original)
    return function(self, ...) return intercept(original, self, ...) end
end, "FireServer")
pcall(function() dummy:Destroy() end)

local invokeDummy = Instance.new("RemoteFunction")
local invokeMethod = invokeDummy.InvokeServer
installFunction(invokeMethod, function(original)
    return function(self, ...) return interceptRequest(original, self, ...) end
end, "InvokeServer")
pcall(function() invokeDummy:Destroy() end)

local watchedMethods = {
    FireServer = "fireserver", fireserver = "fireserver", fireServer = "fireserver",
    InvokeServer = "invokeserver", invokeserver = "invokeserver", invokeServer = "invokeserver",
    HttpGet = "httpget", httpget = "httpget", httpGet = "httpget",
    HttpGetAsync = "httpgetasync", httpgetasync = "httpgetasync", httpGetAsync = "httpgetasync",
    HttpPost = "httppost", httppost = "httppost", httpPost = "httppost",
    HttpPostAsync = "httppostasync", httppostasync = "httppostasync", httpPostAsync = "httppostasync",
    SendMouseButtonEvent = "vimpointer", sendmousebuttonevent = "vimpointer", sendMouseButtonEvent = "vimpointer",
    SendTouchEvent = "vimpointer", sendtouchevent = "vimpointer", sendTouchEvent = "vimpointer",
    SendMouseMoveEvent = "vimpointer", sendmousemoveevent = "vimpointer", sendMouseMoveEvent = "vimpointer",
    SendKeyEvent = "vimpointer", sendkeyevent = "vimpointer", sendKeyEvent = "vimpointer",
    Button1Down = "vupointer", button1down = "vupointer",
    Button1Up = "vupointer", button1up = "vupointer",
    ClickButton1 = "vupointer", clickbutton1 = "vupointer",
}

local function isTradeUiActive()
    return state.active or tradeInput.isEnabled()
end

local function isExecutorCaller()
    if type(checkCaller) ~= "function" then return false end
    local ok, result = pcall(checkCaller)
    return ok and result == true
end

local function inspectNetwork(url, body, headers)
    local ok, reason, host = pcall(Network.inspect, url, body, headers, identity, Config.networkByteLimit)
    if ok and reason then
        if reason == "known-stealer-endpoint" or reason == "known-stealer-loader" then knownStealerSeen = true end
        stats.network += 1
        record("network", reason, host)
    elseif not ok then
        stats.errors += 1
        trackError("network-inspect", reason)
        record("warning", "Ошибка анализа сетевого запроса; запрос пропущен", "network")
    end
end

if type(hookMetamethod) == "function" and type(getMethod) == "function" then
    local original = nil
    local rawNamecall = function(self, ...)
        local rawMethod = getMethod()
        local method = if type(rawMethod) == "string" then watchedMethods[rawMethod] else nil
        if not method then return original(self, ...) end
        if activeProbes > 0 then
            local probe = probes[runningThread()]
            if probe then
                if self == probe.target then probe.hits.namecall = (probe.hits.namecall or 0) + 1 end
                if method ~= "fireserver" and method ~= "invokeserver" and method ~= "vimpointer" and method ~= "vupointer" and isDataModel(self) then
                    local first = ...
                    if first == probe.marker then
                        probe.hits.namecall = (probe.hits.namecall or 0) + 1
                        return probe.reply
                    end
                end
            end
        end
        if method == "fireserver" then
            local found = discovery(self, ...)
            if found then return found end
            if protectedName(self) or cancellationName(self) then
                return intercept(fireMethod, self, ...)
            end
            return original(self, ...)
        end
        if method == "invokeserver" then
            if requestRemote and isSameInstance(self, requestRemote) then
                return interceptRequest(invokeMethod, self, ...)
            end
            return original(self, ...)
        end
        if method == "vimpointer" or method == "vupointer" then
            if isTradeUiActive() and typeof(self) == "Instance"
                and (self.ClassName == "VirtualInputManager" or self.ClassName == "VirtualUser")
                and isExecutorCaller() then
                stats.blocked += 1
                record("blocked", "virtual-input-trade", rawMethod)
                return nil
            end
            return original(self, ...)
        end
        if isDataModel(self) and not networkDepth[runningThread()] then
            local url, body = ...
            inspectNetwork(url, if method == "httppost" or method == "httppostasync" then body else nil, nil)
            local directHttp = if transport then transport.httpMethods[method] else nil
            if type(directHttp) == "function" then
                return forward(directHttp, networkDepth, self, ...)
            end
            return forward(original, networkDepth, self, ...)
        end
        return original(self, ...)
    end
    local namecallWrapper = wrap(rawNamecall)
    local ok, result = pcall(hookMetamethod, game, "__namecall", namecallWrapper)
    if ok and type(result) == "function" then
        original = result
        reg.closures[namecallWrapper] = true
        reg.owned[rawNamecall] = true
        reg.originals[result] = true
        if type(getRawMetatable) == "function" then
            local mtOk, mt = pcall(getRawMetatable, game)
            if mtOk and type(mt) == "table" then
                reg.gameMt = mt
                local nc = rawget(mt, "__namecall")
                if type(nc) == "function" then
                    reg.namecall = nc
                    reg.targets[nc] = "__namecall"
                end
            end
        end
        capabilities.namecall = "installed"
    else
        capabilities.namecall = "failed"
    end
else
    capabilities.namecall = "unavailable"
end

local watchedHttpIndex = {
    HttpGet = "httpget", httpget = "httpget", httpGet = "httpget",
    HttpGetAsync = "httpgetasync", httpgetasync = "httpgetasync", httpGetAsync = "httpgetasync",
    HttpPost = "httppost", httppost = "httppost", httpPost = "httppost",
    HttpPostAsync = "httppostasync", httppostasync = "httppostasync", httpPostAsync = "httppostasync",
}
local origGameIndex = nil
local httpIndexOrigs = {}
local httpIndexWrappers = {}
local function makeHttpIndexWrapper(methodKey, isPost)
    local rawWrapper = function(self, url, ...)
        if activeProbes > 0 then
            local probe = probes[runningThread()]
            if probe and (self == probe.marker or url == probe.marker) then
                probe.hits[methodKey] = (probe.hits[methodKey] or 0) + 1
                return probe.reply
            end
        end
        local origMethod = httpIndexOrigs[methodKey]
        if type(origMethod) ~= "function" then
            error("AntiStealer: missing HTTP method " .. methodKey, 0)
        end
        if networkDepth[runningThread()] then
            return origMethod(self, url, ...)
        end
        local args = rt.pack(...)
        inspectNetwork(url, if isPost then args[1] else nil, nil)
        return forward(origMethod, networkDepth, self, url, ...)
    end
    local wrapped = wrap(rawWrapper)
    reg.closures[wrapped] = true
    reg.owned[rawWrapper] = true
    return wrapped
end
httpIndexWrappers.httpget = makeHttpIndexWrapper("httpget", false)
httpIndexWrappers.httpgetasync = makeHttpIndexWrapper("httpgetasync", false)
httpIndexWrappers.httppost = makeHttpIndexWrapper("httppost", true)
httpIndexWrappers.httppostasync = makeHttpIndexWrapper("httppostasync", true)

if type(hookMetamethod) == "function" then
    local originalIndex = nil
    local rawIndex = function(self, key)
        if type(key) ~= "string" then
            return originalIndex(self, key)
        end
        local methodKey = watchedHttpIndex[key]
        if not methodKey or not isDataModel(self) then
            return originalIndex(self, key)
        end
        local origMethod = originalIndex(self, key)
        if type(origMethod) ~= "function" then
            return origMethod
        end
        httpIndexOrigs[methodKey] = origMethod
        return httpIndexWrappers[methodKey]
    end
    local indexWrapper = wrap(rawIndex)
    local ok, result = pcall(hookMetamethod, game, "__index", indexWrapper)
    if ok and type(result) == "function" then
        originalIndex = result
        origGameIndex = result
        reg.closures[indexWrapper] = true
        reg.owned[rawIndex] = true
        reg.originals[result] = true
        if type(getRawMetatable) == "function" then
            local mtOk, mt = pcall(getRawMetatable, game)
            if mtOk and type(mt) == "table" then
                reg.gameMt = mt
                local idx = rawget(mt, "__index")
                if type(idx) == "function" then
                    reg.index = idx
                    reg.targets[idx] = "__index"
                end
            end
        end
        capabilities.index = "installed"
    else
        capabilities.index = "failed"
    end
else
    capabilities.index = "unavailable"
end

transport = TransportHooks.install({
    env = env,
    game = game,
    rt = rt,
    reg = reg,
    capabilities = capabilities,
    stats = stats,
    networkDepth = networkDepth,
    runningThread = runningThread,
    forward = forward,
    installFunction = installFunction,
    guardSilent = guardSilent,
    inspectNetwork = inspectNetwork,
    isTradeUiActive = isTradeUiActive,
    isExecutorCaller = isExecutorCaller,
    readGameProperty = if origGameIndex then function(prop)
        return origGameIndex(game, prop)
    end else nil,
    record = record,
    trackError = trackError,
})

autoTroll = AutoTroll.new({
    stepInterval = Config.autoTroll.stepInterval,
    tradePath = Config.tradePath,
    removePath = Config.autoTroll.removePath,
    ReplicatedStorage = ReplicatedStorage,
    player = player,
    rt = rt,
    reg = reg,
    hooked = hooked,
    fireMethod = fireMethod,
    invokeMethod = invokeMethod,
    boundRemotes = boundRemotes,
    state = state,
    isSameInstance = isSameInstance,
    findSamplePlayer = findSamplePlayer,
    getTrade = function() return trade end,
    getInventory = function() local _, _, inv = tradeInput.getButtons(); return inv end,
    getTradeModule = function() return tradeModule end,
    refreshGui = tradeInput.refresh,
    getConnections = getConnections,
    getUpvalues = getUpvalues,
    functionEnvironment = functionEnvironment,
    runningThread = runningThread,
    trackError = trackError,
})

local primList = {
    checkCaller, getCallingScript, getConnections, getUpvalues, clonedGetUpvalue, getMethod, getRawMetatable, compareInstances,
    cloneFn, clockFn, runningThread, pcall, type, typeof, tostring, rawget, functionEnvironment, stackInfo, wrap,
    rawType, rawTypeof, rawPcall, rawTostring, rawRawget, rawGetFenv, rawGetConnections, rawGetUpvalues, rawGetUpvalue,
    env.checkcaller, env.getcallingscript, env.getconnections, env.get_signal_cons, env.getupvalues, env.getupvalue, env.getnamecallmethod,
    env.getrawmetatable, env.compareinstances, env.clonefunction, env.newcclosure,
    env.type, env.typeof, env.pcall, env.tostring, env.rawget, env.getfenv,
    os.clock, coroutine.running, debug.info,
    string.lower, string.find, string.sub, string.match, string.gsub, string.gmatch, string.char,
}
for _, prim in primList do
    if type(prim) == "function" then reg.closures[prim] = true end
end
if envDebug then
    for _, key in { "getupvalues", "getupvalue" } do
        if type(envDebug[key]) == "function" then reg.closures[envDebug[key]] = true end
    end
end
if stdDebug then
    for _, key in { "getupvalues", "getupvalue" } do
        if type(stdDebug[key]) == "function" then reg.closures[stdDebug[key]] = true end
    end
end
if type(getUpvalues) == "function" and not rawGetUpvalues then
    reg.owned[getUpvalues] = true
end

local ownFnList = {
    isSameInstance, isDataModel, waitPath, trackError, record, recordTamper, bind, syncAutoTroll,
    updateState, bindTradeRemote, allExpectedBound, bindTrade, findSamplePlayer, applyAutomaticMark,
    protectedName, cancellationName, quarantine, checkConnections, protocolIntact, readyForTrade,
    discovery, forward, delegated, forwardRemote, observeRequest, interceptRequest, intercept,
    installFunction, guardSilent, isTradeUiActive, isExecutorCaller, inspectNetwork, makeHttpIndexWrapper,
    Policy.new, Policy.reset, Policy.cancelAccept, Policy.update, Policy.press, Policy.release,
    Policy.consume, Policy.acceptClick, Policy.decide,
    Guard.new, Guard.fail, Guard.pass, Guard.ready, Guard.origin,
    Network.host, Network.inspect,
    SampleTarget.inspect,
    Util.resolveGetFenv, Util.findPath, Util.createInstance, Util.makeSameInstance, Util.sanitizeRequestTable, Util.safeUpVector,
}
for _, ownFn in ownFnList do
    if type(ownFn) == "function" then reg.owned[ownFn] = true end
end

local ownTableList = {
    reg, rt, state, integrity, protected, cancellations, boundRemotes, expected,
    reg.targets, reg.closures, reg.originals, reg.owned, reg.tables, reg.threads, reg.guardedSlots,
    criticalConnections, reg.conns, reg.connFns,
    remoteDepth, networkDepth, probes, watchedMethods, watchedHttpIndex, httpIndexOrigs, httpIndexWrappers, hooked, recentErrors,
}
for _, tbl in ownTableList do
    if type(tbl) == "table" then reg.tables[tbl] = true end
end
if reg.gameMt then reg.tables[reg.gameMt] = true end

antiTamper = AntiTamper.install({
    env = env,
    reg = reg,
    stats = stats,
    watchedMethods = watchedMethods,
    boundRemotes = boundRemotes,
    UserInputService = UserInputService,
    taskLib = task,
    coroutineLib = coroutine,
    debugLib = env.debug or debug,
    fireMethod = fireMethod,
    invokeMethod = invokeMethod,
    hookFunction = hookFunction,
    getRawMetatable = getRawMetatable,
    stackInfo = stackInfo,
    guardSilent = guardSilent,
    isSameInstance = isSameInstance,
    isDataModel = isDataModel,
    isTradeUiActive = isTradeUiActive,
    isExecutorCaller = isExecutorCaller,
    isKnownStealerSeen = function() return knownStealerSeen end,
    getTradeRefs = function()
        local acceptBtn, confirmBtn, inv = tradeInput.getButtons()
        return acceptBtn, confirmBtn, inv, trade, tradeModule, player
    end,
    inspectNetwork = inspectNetwork,
    record = record,
    recordTamper = recordTamper,
})

bind(Players.PlayerAdded, function()
    rt.defer(function()
        local ok, err = pcall(applyAutomaticMark)
        if not ok then trackError("player-added-mark", err) end
        syncAutoTroll()
    end)
end)
if Players.PlayerRemoving then
    bind(Players.PlayerRemoving, function()
        syncAutoTroll()
    end)
end

local api = {}
function api.setAutoTroll(enabled)
    if not autoTroll then return false, "" end
    return autoTroll.setEnabled(enabled)
end
function api.setPlayerMark(userId, enabled)
    if type(userId) ~= "number" or type(enabled) ~= "boolean" then return false, "Нужны UserId и состояние метки" end
    local target = Players:GetPlayerByUserId(userId)
    if not target then return false, "Игрок уже вышел с сервера" end
    if not playerMarkers then return false, "Локальные метки недоступны" end
    local ok, accepted, message = pcall(playerMarkers.set, target, enabled)
    if not ok then
        trackError("set-player-mark", accepted)
        record("warning", "Не удалось изменить локальную метку", "player-marker")
        return false, "Не удалось изменить локальную метку"
    end
    if accepted then
        local key = rt.lower(target.Name)
        autoMarkSeen[key] = true
        if enabled then
            autoMarkSuppressed[key] = nil
        else
            autoMarkSuppressed[key] = true
        end
    end
    record(if accepted then "info" else "warning", message, "player-marker")
    return accepted, message
end
function api.teleportToPlayer(userId)
    if type(userId) ~= "number" or userId ~= userId or userId % 1 ~= 0 then return false, "Нужен UserId игрока" end
    if not playerMarkers or not playerMarkers.snapshot()[userId] then return false, "Сначала пометь выбранного игрока" end
    local ok, accepted, message = pcall(function()
        local target = Players:GetPlayerByUserId(userId)
        if not target or not isSameInstance(target.Parent, Players) then return false, "Игрок уже вышел с сервера" end
        if isSameInstance(target, player) then return false, "Нельзя телепортироваться к себе" end
        local character = player.Character
        local targetCharacter = target.Character
        local world = game:GetService("Workspace")
        if not character or not character:IsDescendantOf(world) then return false, "Твой персонаж ещё не появился" end
        if not targetCharacter or not targetCharacter:IsDescendantOf(world) then return false, "Персонаж игрока ещё не появился" end
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        local targetHumanoid = targetCharacter:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then return false, "Дождись своего респавна" end
        if not targetHumanoid or targetHumanoid.Health <= 0 then return false, "Дождись респавна игрока" end
        local root = Util.findPath(character, Config.teleport.rootPath) or character.PrimaryPart
        local targetRoot = Util.findPath(targetCharacter, Config.teleport.rootPath) or targetCharacter.PrimaryPart
        if not root or not root:IsA("BasePart") or not targetRoot or not targetRoot:IsA("BasePart") then
            return false, "Персонажи ещё загружаются — попробуй снова"
        end
        if humanoid.Sit then humanoid.Sit = false end
        local destination = targetRoot.CFrame * CFrame.new(0, Config.teleport.height, Config.teleport.distance)
        character:PivotTo(destination * root.CFrame:Inverse() * character:GetPivot())
        pcall(function()
            root.AssemblyLinearVelocity = Vector3.zero
            root.AssemblyAngularVelocity = Vector3.zero
        end)
        return true, "ТП к @" .. target.Name
    end)
    if not ok then
        trackError("teleport", accepted)
        record("warning", "Не удалось выполнить ТП", "teleport")
        return false, "Не удалось выполнить ТП — попробуй после респавна"
    end
    if accepted then record("info", message, "teleport") end
    return accepted, message
end
function api.clearPlayerMarks()
    if not playerMarkers then return false, "Локальные метки недоступны" end
    local ok, err = pcall(playerMarkers.clear)
    if not ok then
        trackError("clear-marks", err)
        return false, "Не удалось снять метки"
    end
    for key in autoMarkSeen do autoMarkSuppressed[key] = true end
    if sampleUsername then autoMarkSuppressed[rt.lower(sampleUsername)] = true end
    record("info", "Все метки и запомненные игроки сброшены", "player-marker")
    return true, "Все метки сняты"
end
function api.status()
    local sampleTarget = nil
    local target = findSamplePlayer()
    if target then
        sampleTarget = { username = target.Name, userId = target.UserId, time = clockFn() }
    end
    local checkedAt = integrity.checkedAt
    local age = if checkedAt then clockFn() - checkedAt else nil
    local lastError = if #recentErrors > 0 then table.clone(recentErrors[#recentErrors]) else nil
    return {
        version = Config.version, capabilities = table.clone(capabilities),
        stats = table.clone(stats), protocolHealthy = protocolIntact(),
        guiReady = tradeInput.isReady(),
        activeTrade = state.active,
        uptime = clockFn() - started,
        executor = executorName,
        executorVersion = executorVersion,
        diagnosticError = diagnosticError,
        lastError = lastError,
        integrity = {
            status = if integrity.quarantined then "quarantined" elseif not checkedAt then "pending"
                elseif age and (age < 0 or age > Config.integrityMaxAge) then "expired" else "passed",
            checkedAt = checkedAt, age = age, reason = integrity.reason,
        },
        publicReadOnly = true,
        autoTroll = if autoTroll then autoTroll.isEnabled() else false,
        autoTrollActive = if autoTroll then autoTroll.isRunning() else false,
        lastRecipient = if lastRecipient then table.clone(lastRecipient) else nil,
        sampleTarget = sampleTarget,
        sampleTargetState = sampleTargetState,
        sampleTargetUsername = sampleUsername,
        markedPlayers = if playerMarkers then playerMarkers.snapshot() else {},
        playerMarkersReady = playerMarkers ~= nil,
        gameId = game.GameId,
        placeId = game.PlaceId,
        tradeStage = if not state.active then "Нет обмена" elseif state.accepted then "Принятие отправлено"
            elseif state.firstClick then "Ожидается подтверждение" else "Редактирование предложения",
        benchmark = Diagnostics.copy(benchmarkResult),
    }
end

local coreRemotes = { "OfferItem", "AcceptTrade", "CompleteTrade" }
local offerProbeArgs = { "AntiStealerLocalProbe", "Weapons" }
local emptyProbeArgs = {}

function api.benchmark()
    if benchmarkBusy then return Diagnostics.copy(benchmarkResult) end
    benchmarkBusy = true
    local target = Instance.new("RemoteEvent")
    protected[target] = "CompleteTrade"
    local marker = table.freeze({})
    local reply = table.freeze({})
    local function runCall(call, path, remote)
        local thread = runningThread()
        local context = { marker = marker, reply = reply, target = target, hits = {}, blocked = 0, state = Policy.new() }
        Policy.update(context.state, -1, 100, true)
        probes[thread] = context
        activeProbes += 1
        local ok, result = pcall(call)
        probes[thread] = nil
        activeProbes -= 1
        local hit = if path == "any" then next(context.hits) ~= nil else (context.hits[path] or 0) > 0
        if not ok then
            return false, if hit then "Перехват достигнут, но тестовый вызов завершился ошибкой"
                else "Перехват не достигнут; API отклонил тестовый вызов"
        end
        if not hit then return false, "Установленный перехват не достигнут" end
        if remote then
            return context.blocked == 1, if context.blocked == 1 then "Локальный вызов остановлен" else "Перехват достигнут, но блокировка вызова не подтверждена"
        end
        return result == reply, if result == reply then "Перехват ответил до транспорта" else "Не получен тестовый ответ"
    end
    local function runRemotePath(direct)
        for _, name in coreRemotes do
            protected[target] = name
            local args = if name == "OfferItem" then offerProbeArgs
                elseif name == "AcceptTrade" then { game.PlaceId * 3, 100 } else emptyProbeArgs
            local passed, detail = runCall(function()
                if direct then
                    local fire = target.FireServer
                    return fire(target, rt.unpack(args))
                end
                return target:FireServer(rt.unpack(args))
            end, if direct then "FireServer" else "namecall", true)
            if not passed then return false, name .. ": " .. detail end
        end
        return true, "OfferItem, AcceptTrade, CompleteTrade остановлены локально"
    end
    local cases = {
        { name = "__namecall → FireServer", available = true, call = function()
            return runRemotePath(false)
        end },
        { name = "Прямой FireServer", available = true, call = function()
            return runRemotePath(true)
        end },
    }
    local function addTransport(name, resolve, method)
        local ok, fn = pcall(resolve)
        table.insert(cases, { name = name, available = ok and type(fn) == "function", call = function()
            return runCall(function()
                if method then return fn(game, marker) end
                return fn(marker)
            end, "any", false)
        end })
    end
    addTransport("request", function() return env.request end, false)
    addTransport("http_request", function() return env.http_request end, false)
    addTransport("http.request", function() return if type(env.http) == "table" then env.http.request else nil end, false)
    for _, name in { "HttpGet", "HttpGetAsync", "HttpPostAsync" } do
        addTransport(name, function() return game[name] end, true)
    end
    addTransport("WebSocket.connect", function() return if type(env.WebSocket) == "table" then env.WebSocket.connect else nil end, false)
    addTransport("InvokeServer", function() return invokeMethod end, true)
    if transport then transport.probeEchoSocketAsync() end
    local socketSendFn = if transport then transport.getHookedSocketSend() else nil
    if type(socketSendFn) == "function" then
        addTransport("WebSocket.Send", function() return socketSendFn end, true)
    else
        table.insert(cases, { name = "WebSocket.Send", available = false, skipStatus = "not-tested",
            skipDetail = "Ожидается первое WebSocket-соединение",
            call = function() return false, "not-tested" end })
    end
    local ok, result = pcall(function()
        return Diagnostics.run(cases, function() rt.wait(0.02) end)
    end)
    protected[target] = nil
    local cleaned, cleanError = pcall(function() target:Destroy() end)
    if not cleaned then trackError("benchmark-cleanup", cleanError) end
    benchmarkBusy = false
    if not ok then diagnosticError = true; benchmarkResult = nil; error(tostring(result), 0) end
    diagnosticError = false
    benchmarkResult = result
    return Diagnostics.copy(result)
end
function api.journal()
    local copy = table.create(#journal)
    for index, entry in journal do copy[index] = table.clone(entry) end
    return copy
end
local integrityTarget = Instance.new("RemoteEvent")
function api.selfTest()
    if reg.gameMt and reg.namecall and rawget(reg.gameMt, "__namecall") ~= reg.namecall then
        return { passed = false, blocked = 0, error = "namecall-replaced" }
    end
    local thread = runningThread()
    local context = { marker = table.freeze({}), reply = table.freeze({}), target = integrityTarget,
        hits = {}, blocked = 0, state = Policy.new() }
    Policy.update(context.state, -1, 100, true)
    probes[thread] = context
    activeProbes += 1
    local ok, err = pcall(function()
        for _, name in coreRemotes do
            protected[integrityTarget] = name
            local args = if name == "OfferItem" then offerProbeArgs
                elseif name == "AcceptTrade" then { game.PlaceId * 3, 100 } else emptyProbeArgs
            integrityTarget:FireServer(rt.unpack(args))
            local fire = integrityTarget.FireServer
            fire(integrityTarget, rt.unpack(args))
        end
    end)
    probes[thread] = nil
    activeProbes -= 1
    protected[integrityTarget] = nil
    local passed = ok and context.blocked == 6 and (context.hits.namecall or 0) >= 3 and (context.hits.FireServer or 0) >= 3
    return { passed = passed, blocked = context.blocked, error = if ok then nil else tostring(err) }
end

local apiFnList = {
    api.setAutoTroll, api.setPlayerMark, api.teleportToPlayer,
    api.clearPlayerMarks, api.status, api.journal, api.benchmark, api.selfTest,
}
for _, ownFn in apiFnList do
    if type(ownFn) == "function" then reg.owned[ownFn] = true end
end
table.freeze(api)
publicApi = table.freeze({ status = api.status, journal = api.journal })
env[Config.singleton] = publicApi

local function attachTrade(candidate)
    if not candidate or tradeBound then return end
    trade = candidate
    requestRemote = Util.findPath(candidate, Config.requestPath)
    if autoTroll then autoTroll.setRemoveRemote(Util.findPath(candidate, Config.autoTroll.removePath)) end
    tradeModule = Util.findPath(ReplicatedStorage, Config.modulePath)
    bindTrade()
end
reg.owned[attachTrade] = true

trade = waitPath(ReplicatedStorage, Config.tradePath, Config.setupTimeout)
if not trade then
    record("warning", "Trade не найден; торговые вызовы остаются заблокированы", "protocol")
else
    attachTrade(trade)
end
tradeInput.bind()
tradeInput.probeBinding()
if antiTamper then antiTamper.refreshSignalCache() end
guardReady = true

local function sessionUiName(prefix)
    local seed = math.floor((clockFn() * 1000000) % 16777215)
    return string.format("%s_%06X", prefix, seed)
end

local function resolveUiHost(fallback)
    if type(rt.gethui) == "function" then
        local ok, hui = pcall(rt.gethui)
        if ok and typeof(hui) == "Instance" then return hui end
    end
    local okCore, coreGui = pcall(function() return game:GetService("CoreGui") end)
    if okCore and typeof(coreGui) == "Instance" then
        local testOk = pcall(function()
            local probe = Instance.new("Folder")
            probe.Parent = coreGui
            probe:Destroy()
        end)
        if testOk then return coreGui end
    end
    return fallback
end

local dashboardOk, dashboardError = pcall(function()
    local target = player:FindFirstChildOfClass("PlayerGui")
        or player:WaitForChild("PlayerGui", Config.setupTimeout)
    if target and target:IsA("PlayerGui") then
        tradeInput.refresh()
        bind(target.ChildAdded, function(child)
            if child.Name == Config.guiPath[1] or (Config.phoneGuiPath and child.Name == Config.phoneGuiPath[1]) then
                rt.defer(tradeInput.refresh)
            end
        end)
        local uiHost = resolveUiHost(target)
        local cameraFocus = nil
        local markersOk, markersError = pcall(function()
            local focus = CameraFocus.new(game:GetService("Workspace"), game:GetService("TweenService"), player, Config.cameraFocus, trackError)
            cameraFocus = focus
            playerMarkers = PlayerMarkers.mount(uiHost, Players, player, game:GetService("TweenService"), Config.playerMarkers, {
                show = focus.focus, hide = function(marked) focus.cancel(marked) end,
            }, sessionUiName("UiMarkers"), trackError)
            bind(target.Destroying, focus.destroy)
        end)
        if not markersOk then
            if cameraFocus then cameraFocus.destroy() end
            trackError("markers-mount", markersError)
            record("warning", "Локальные метки недоступны", "player-marker")
        end
        local mountedDashboard = Dashboard.mount(uiHost, api, descriptions, Config.notificationSound, sessionUiName("UiOverlay"), trackError)
        dashboard = mountedDashboard
        for _, notice in pendingNotices do mountedDashboard.notify(notice.entry, notice.text) end
        table.clear(pendingNotices)
    end
end)
if not dashboardOk then
    trackError("dashboard-mount", dashboardError)
    record("warning", "Панель недоступна; проверки защиты продолжают работать", "ui")
end

local function spawnOwned(fn)
    reg.owned[fn] = true
    rt.spawn(fn)
end
reg.owned[spawnOwned] = true

spawnOwned(function()
    reg.threads[runningThread()] = true
    local previousReady = false
    while true do
        rt.wait(Config.healthInterval)
        local ok, err = pcall(function()
            if env[Config.singleton] ~= publicApi then
                env[Config.singleton] = publicApi
                record("warning", "Публичный статус был подменён и восстановлен; защита продолжает работу", "integrity")
            end
            if antiTamper then antiTamper.checkGuardedSlots() end
            if integrity.checkedAt ~= nil then
                local ready = Guard.ready(integrity, clockFn(), Config.integrityMaxAge)
                if not ready then Policy.reset(state) end
            end
            tradeInput.refresh()
            if not trade then
                attachTrade(Util.findPath(ReplicatedStorage, Config.tradePath))
            end
            if not tradeModule then tradeModule = Util.findPath(ReplicatedStorage, Config.modulePath) end
            tradeInput.probeBinding()
            if healthy and not protocolIntact() then
                healthy = false
                Policy.reset(state)
                record("warning", "Объекты протокола были заменены; передача заблокирована", "protocol")
            end
            if not checkConnections() then quarantine("connection-disconnected") end
            local probe = api.selfTest()
            capabilities.localProbe = if probe.passed then "passed" else "failed"
            if probe.passed then Guard.pass(integrity, clockFn()) else quarantine(if probe.error == "namecall-replaced" then "namecall-replaced" else "trade-probe-failed") end
            local ready = tradeInput.isReady()
            if not ready and previousReady then
                record("warning", "Интерфейс трейда изменился; проверка нажатий недоступна", "gui")
            end
            previousReady = ready
        end)
        if not ok then
            stats.errors += 1
            trackError("health-check", err)
            quarantine("health-check-error")
            record("warning", "Ошибка проверки интерфейса", "health")
        end
    end
end)

spawnOwned(function()
    reg.threads[runningThread()] = true
    while true do
        if knownStealerSeen then
            if sampleTargetState ~= "identified" then
                local ok, username, targetState = pcall(function()
                    if type(scanGc) ~= "function" then return nil, "unsupported" end
                    local candidates = scanGc(true)
                    if type(candidates) ~= "table" then return nil, "error" end
                    return SampleTarget.inspect(candidates)
                end)
                sampleUsername = if ok then username else nil
                sampleTargetState = if ok then targetState else "error"
            end
            local marked, markError = pcall(applyAutomaticMark)
            if not marked then
                trackError("target-scan-mark", markError)
                record("warning", "Ошибка автоматической пометки", "player-marker")
            end
            syncAutoTroll()
            if sampleTargetState == "identified" then return end
        end
        rt.wait(Config.targetScanInterval)
    end
end)

local function startupIssue()
    if not directInstalled or capabilities.namecall ~= "installed" then
        return "не установлены базовые перехваты (FireServer / __namecall)"
    end
    if integrity.quarantined or capabilities.localProbe ~= "passed" then
        return "не пройдена самопроверка торговых перехватов"
    end
    if not healthy or not protocolIntact() then
        return "объекты обмена MM2 не загрузились или изменены"
    end
    if not tradeInput.isReady() then
        return "окно трейда MM2 недоступно"
    end
    if capabilities.callerCheck == "unavailable" then
        return "экзекутор не поддерживает checkcaller/getcallingscript"
    end
    if capabilities.itemBinding == "unavailable" or capabilities.itemBinding == "limited" then
        return "недоступна привязка ID предметов"
    end
    if capabilities.itemBinding == "pending" then
        return "привязка ID предметов ещё не проверена"
    end
    return nil
end
reg.owned[startupIssue] = true

local result = api.selfTest()
capabilities.localProbe = if result.passed then "passed" else "failed"
if result.passed then Guard.pass(integrity, clockFn()) else quarantine("startup-probe-failed") end
local startupAnnounced = false
local initialIssue = startupIssue()
if not initialIssue then
    startupAnnounced = true
    record("info", "Антистиллер полностью работает", "startup")
else
    spawnOwned(function()
        reg.threads[runningThread()] = true
        local deadline = started + Config.startupGrace
        while not startupAnnounced and clockFn() < deadline do
            rt.wait(1)
            local retryOk, retryErr = pcall(function()
                tradeInput.refresh()
                if not trade then
                    attachTrade(Util.findPath(ReplicatedStorage, Config.tradePath))
                end
                if not tradeModule then tradeModule = Util.findPath(ReplicatedStorage, Config.modulePath) end
                tradeInput.probeBinding()
                if not healthy and trade then
                    for name, class in expected do
                        if boundRemotes[name] == nil then
                            local obj = trade:FindFirstChild(name)
                            if obj and obj.ClassName == class then
                                bindTradeRemote(obj, name)
                            end
                        end
                    end
                    if allExpectedBound() then healthy = true end
                end
            end)
            if not retryOk then trackError("startup-retry", retryErr) end
            if not startupIssue() then
                startupAnnounced = true
                record("info", "Антистиллер полностью работает", "startup")
                return
            end
        end
        if not startupAnnounced then
            startupAnnounced = true
            local finalIssue = startupIssue()
            if not finalIssue then
                record("info", "Антистиллер полностью работает", "startup")
            else
                record("warning", "Антистиллер работает с ограничениями: " .. finalIssue, "startup")
            end
        end
    end)
end

local benchLoop = function()
    reg.threads[runningThread()] = true
    while true do
        local ok, report = pcall(api.benchmark)
        if not ok then
            diagnosticError = true
            trackError("benchmark-loop", report)
            record("warning", "Проверка хуков не выполнена", "diagnostics")
        elseif report and report.failed > 0 then
            record("warning", "Часть хуков не прошла проверку", "diagnostics")
            if report.rows[1].status ~= "passed" or report.rows[2].status ~= "passed" then quarantine("benchmark-trade-failed") end
        end
        rt.wait(Config.benchmarkInterval)
    end
end
reg.owned[benchLoop] = true
local benchThread = rt.defer(benchLoop)
if type(benchThread) == "thread" then reg.threads[benchThread] = true end
return publicApi
