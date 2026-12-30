local Latte = (function()
local rawCloneRef = (type(cloneref) == "function") and cloneref or nil
local function safeRef(inst)
if rawCloneRef then
local okRef, ref = pcall(rawCloneRef, inst)
if okRef and ref ~= nil then return ref end
end
return inst
end
local function safeIsFile(path)
if type(isfile) ~= "function" then return false end
local okF, exists = pcall(isfile, path)
return okF and exists == true
end
local ok, services = pcall(function()
return {
Players    = safeRef(game:GetService("Players")),
RunService = safeRef(game:GetService("RunService")),
UserInput  = safeRef(game:GetService("UserInputService")),
TextSvc    = safeRef(game:GetService("TextService")),
TweenSvc   = safeRef(game:GetService("TweenService")),
GuiSvc     = safeRef(game:GetService("GuiService")),
Workspace  = safeRef(game:GetService("Workspace")),
}
end)
if not ok then
error("[latte.cc] game services unreachable: " .. tostring(services))
end
local Players     = services.Players
local RunService  = services.RunService
local UserInput   = services.UserInput
local TextService = services.TextSvc
local TweenSvc    = services.TweenSvc
local GuiSvc      = services.GuiSvc
local Workspace   = services.Workspace
local RENDER_SIGNAL = RunService.PreRender or RunService.RenderStepped
local POST_SIM_SIGNAL = RunService.PostSimulation or RunService.Heartbeat
local Lighting
do
local okL, svc = pcall(function() return safeRef(game:GetService("Lighting")) end)
if okL then Lighting = svc end
end
local SoundService
do
local okSnd, svc = pcall(function() return safeRef(game:GetService("SoundService")) end)
if okSnd then SoundService = svc end
end
local soundsEnabled = true
local soundMasterVol = 0.85
local soundPool = {}
local soundFolder = nil
local SOUND_PRESETS = {
click      = { id = "rbxassetid://17779566040",     vol = 0.28, p0 = 0.94, p1 = 1.08, cd = 0.035 },
toggle_on  = { id = "rbxassetid://17779566040",     vol = 0.30, p0 = 1.12, p1 = 1.22, cd = 0.035 },
toggle_off = { id = "rbxassetid://17779566040",     vol = 0.24, p0 = 0.80, p1 = 0.90, cd = 0.035 },
tab        = { id = "rbxassetid://17779566040",     vol = 0.26, p0 = 1.02, p1 = 1.12, cd = 0.04  },
hover      = { id = "rbxassetid://408524543",       vol = 0.055, p0 = 1.20, p1 = 1.38, cd = 0.055 },
slider     = { id = "rbxassetid://17779566040",     vol = 0.16, p0 = 1.30, p1 = 1.52, cd = 0.065 },
open       = { id = "rbxassetid://17779566040",     vol = 0.28, p0 = 0.92, p1 = 0.98, cd = 0.08  },
close      = { id = "rbxassetid://17779566040",     vol = 0.24, p0 = 0.74, p1 = 0.82, cd = 0.08  },
intro      = { id = "rbxassetid://9117866003",      vol = 2.20, p0 = 0.98, p1 = 1.03, cd = 0.25  },
meow       = { id = "rbxassetid://123712022212755", vol = 0.36, p0 = 0.97, p1 = 1.03, cd = 0.35  },
}
local playSfx
do
local soundLastAt = {}
local soundPoolIdx = 0
local SOUND_POOL_SIZE = 6
local function ensureSoundPool()
if not SoundService then return false end
if soundFolder and soundFolder.Parent then return true end
local okF, folder = pcall(function()
local existing = SoundService:FindFirstChild("LatteUISounds")
if existing then existing:Destroy() end
local f = Instance.new("Folder")
f.Name = "LatteUISounds"
f.Parent = SoundService
return f
end)
if not okF or not folder then return false end
soundFolder = folder
soundPool = {}
for i = 1, SOUND_POOL_SIZE do
local s = Instance.new("Sound")
s.Name = "Sfx" .. tostring(i)
s.RollOffMaxDistance = 0
s.Parent = folder
soundPool[i] = s
end
return true
end
playSfx = function(kind)
if not soundsEnabled or soundMasterVol <= 0 then return end
local preset = SOUND_PRESETS[kind]
if not preset then return end
local now = os.clock()
if (soundLastAt[kind] or 0) + (preset.cd or 0.04) > now then return end
soundLastAt[kind] = now
if not ensureSoundPool() then return end
soundPoolIdx = (soundPoolIdx % SOUND_POOL_SIZE) + 1
local s = soundPool[soundPoolIdx]
if not (s and s.Parent) then return end
pcall(function()
s:Stop()
s.SoundId = preset.id
s.Volume = preset.vol * soundMasterVol
s.PlaybackSpeed = preset.p0 + math.random() * (preset.p1 - preset.p0)
s:Play()
end)
end
end
local LocalPlayer = Players.LocalPlayer
local cachedGuiInset = Vector2.new(0, 0)
local function refreshGuiInset()
local okInset, inset = pcall(GuiSvc.GetGuiInset, GuiSvc)
if okInset and inset then
cachedGuiInset = inset
end
end
refreshGuiInset()
local function getMouseGuiPos()
local pos = UserInput:GetMouseLocation()
return Vector2.new(pos.X - cachedGuiInset.X, pos.Y - cachedGuiInset.Y)
end
local CURRENT_LANG = "ru"
local keybindListeningCount = 0
local activeUnbindFn = nil
local activeHintFrame = nil
local function isPointInFrame(frame, pos)
if not (frame and frame.Parent and frame.Visible) then return false end
local ap, as = frame.AbsolutePosition, frame.AbsoluteSize
return pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y
end
local hintStateListeners = {}
local function notifyHintState()
for i = 1, #hintStateListeners do
pcall(hintStateListeners[i])
end
end
local function isTouchEnabled()
return UserInput.TouchEnabled == true
end
local function isTouchPreferred()
local okPref, pref = pcall(function() return UserInput.PreferredInput end)
if okPref and pref ~= nil and Enum.PreferredInput then
return pref == Enum.PreferredInput.Touch
end
return UserInput.TouchEnabled == true
end
local function isMobileOnly()
local okPref, pref = pcall(function() return UserInput.PreferredInput end)
if okPref and pref ~= nil and Enum.PreferredInput then
return pref == Enum.PreferredInput.Touch and not UserInput.KeyboardEnabled and not UserInput.MouseEnabled
end
return UserInput.TouchEnabled == true and not UserInput.KeyboardEnabled and not UserInput.MouseEnabled
end
local function localizedNone()
if CURRENT_LANG == "ua" then return "Немає" end
if CURRENT_LANG == "en" then return "None" end
return "Нет"
end
local function findAncestorScroller(inst)
local p = inst and inst.Parent
while p do
if p:IsA("ScrollingFrame") then return p end
p = p.Parent
end
return nil
end
local function viewportSize()
local cam = Workspace.CurrentCamera
if cam then return cam.ViewportSize end
return Vector2.new(1280, 720)
end
local SCALE = 1
local function computeScale()
local vp = viewportSize()
local s = math.min(vp.X / 1600, vp.Y / 1000)
s = math.min(s, 0.875)
s = math.max(s, 0.5625)
s = math.floor(s * 32 + 0.5) / 32
return s
end
SCALE = computeScale()
local function S(n)
if n == nil then return nil end
if n == 0 then return 0 end
return math.floor(n * SCALE + 0.5)
end
local function computeViewportFitScale(refW, refH, marginX, marginY)
local vp = viewportSize()
local mx = marginX or 14
local my = marginY or 18
local topSafe = math.max(my, cachedGuiInset.Y + 8)
local availW = math.max(160, vp.X - mx * 2)
local availH = math.max(140, vp.Y - topSafe - my)
local baseW = math.max(1, S(refW))
local baseH = math.max(1, S(refH))
local fit = math.min(availW / baseW, availH / baseH, 1)
if fit < 0.42 then fit = 0.42 end
return fit
end
local function SF(n)
if n == nil then return nil end
return n * SCALE
end
local function off(x, y)
return UDim2.new(0, S(x), 0, S(y))
end
local function size2(w, h)
return UDim2.new(0, S(w), 0, S(h))
end
local DEFAULT_ACCENT = Color3.fromRGB(216, 176, 136)
local C = {
stage       = Color3.fromRGB(233, 226, 217),
accent      = DEFAULT_ACCENT,
bodyTop     = Color3.fromRGB(241, 235, 227),
body        = Color3.fromRGB(233, 226, 217),
panel       = Color3.fromRGB(255, 255, 255),
head        = Color3.fromRGB(255, 254, 252),
panelHead   = Color3.fromRGB(252, 250, 247),
subBg       = Color3.fromRGB(248, 244, 239),
field       = Color3.fromRGB(244, 239, 233),
fieldHot    = Color3.fromRGB(236, 229, 220),
pill        = Color3.fromRGB(238, 231, 223),
pillHot     = Color3.fromRGB(229, 220, 209),
switchOff   = Color3.fromRGB(224, 215, 204),
tag         = Color3.fromRGB(255, 252, 248),
grid        = Color3.fromRGB(180, 166, 150),
cream       = Color3.fromRGB(34, 25, 18),
icon        = Color3.fromRGB(98, 82, 68),
border      = Color3.fromRGB(218, 207, 194),
tick        = Color3.fromRGB(255, 255, 255),
white       = Color3.fromRGB(255, 255, 255),
black       = Color3.fromRGB(48, 36, 26),
green       = Color3.fromRGB(68, 168, 102),
red         = Color3.fromRGB(210, 86, 80),
popupBg     = Color3.fromRGB(255, 255, 255),
popupRow    = Color3.fromRGB(244, 239, 233),
}
local A = {
textOn    = 0.02,
text      = 0.24,
textHot   = 0.06,
title     = 0.04,
dim       = 0.44,
iconOff   = 0.44,
iconHot   = 0.14,
chevPill  = 0.24,
pillText  = 0.06,
headText  = 0.06,
mainTitle = 0.04,
dot       = 0.02,
grid      = 0.85,
radarRing = 0.83,
radarRingIn = 0.90,
radarCross= 0.84,
radarFov  = 0.65,
radar100  = 0.44,
radar50   = 0.67,
}
local L = {
menuW = 784, menuH = 478, menuRound = 14, menuHead = 50,
waterW = 220, waterH = 30,
radarW = 219.67, radarH = 250.67, radarHeadW = 219,
keysW = 116, keysHead = 29, keysEmpty = 38, keysRow = 22,
keysTitleSize = 16.5, keysTitleX = 29.5, keysTitleY = 7,
playersW = 168, playersH = 110,
smallRound = 6, smallHead = 30,
panelLeftMin  = { 16, 64 },
panelLeftMax  = { 386, 448 },
panelRightMin = { 398, 64 },
panelRightMax = { 768, 448 },
panelRound = 10, panelHeadH = 36,
panelTitleX = 14, panelTitleY = 7,
clipL = 14, clipR = 14, clipT = 40,
firstY = 50,
rowCheck = 28, rowKeybind = 28,
rowComboBox = 20, rowComboNext = 38,
rowSliderTrack = 20, rowSliderNext = 22,
rowBoxNext = 10,
checkSize = 20, checkRound = 5, checkFillRound = 4, checkLabelDx = 0,
checkTickClip = 12,
comboH = 28, comboRound = 6,
comboTextMulti = 9, comboTextSingle = 9, comboTextDy = 3,
comboChevDx = 15, comboChevDy = 15, comboChevH = 4.9,
comboRowH = 26, comboPopupGap = 4, comboPopupRound = 8,
sliderH = 6, sliderRound = 3, sliderValueDy = 0, sliderHit = 7,
curveRound = 5, curveH = 168,
curveGridX0 = 14, curveGridX1 = 359,
curveGridY0 = 30.5, curveGridY1 = 154.5,
curveCells = 4,
curveLabelX = 12, curveLabelY = 7,
curvePillDx = 284, curvePillDy = 4, curvePillW = 80, curvePillH = 22,
curvePillRound = 4, curvePillTextSize = 15,
curvePillTextX = 8, curvePillTextY = 4,
curveDotR = 4.45, curveTagSize = 13, curveTagRound = 5, curveTagPad = 4,
curveTagH = 17, curveXMax = 300, curveVMin = 1, curveVMax = 25,
curveThick = 2, curveGlowThick = 5, curveGlow = 0.274,
tabIconX    = { 600, 638, 676, 718, 759, 798 },
tabMidX     = { 544, 590, 636, 682, 728, 774 },
tabIconY    = 12,
tabLineW    = 34, tabLineH = 2, tabLineY = 43,
tabLineRound = 1.5, tabLineGlowRound = 3,
tabHitW     = 40, tabHitY0 = 4, tabHitY1 = 45,
fontText = 13.5, fontTitle = 15.5,
motionColour = 12, motionCheck = 18, motionFill = 22,
motionTab = 18, motionPage = 16,
}
local SHADOW_MENU  = { 0.14, 0.08, 0.03 }
local SHADOW_SMALL = { 0.10, 0.055, 0.02 }
local SHADOW_PANEL = { 0.065, 0.028 }
local SHADOW_FIELD = { 0.045, 0.015 }
local GLOW_ACCENT  = { 0.15, 0.065 }
local GLOW_SLIDER  = { 0.14, 0.055 }
local GLOW_LINE    = { 0.22, 0.08 }
local HEAD_SHADOW_ALPHA = 0.055
local HEAD_SHADOW_ROWS  = 8
local HEAD_GLOW = {
0.145, 0.141, 0.135, 0.126, 0.115, 0.100, 0.083,
0.069, 0.056, 0.046, 0.040, 0.033, 0.025, 0.018,
0.013, 0.009, 0.007, 0.005, 0.003, 0.001, 0,
}
local HEAD_GLOW_STEP = 4
local HEAD_GLOW_ASPECT = 1.4
local HEAD_GLOW_CX, HEAD_GLOW_CY = 56, 15
local HEAD_GLOW_SMALL_SCALE = 1.2
local FONT_NAMES = {
"Roboto",
"Gotham",
"Ubuntu",
"Montserrat",
"Nunito",
"Source Sans",
"Roboto Mono",
"Code",
"Michroma",
"Titillium Web",
}
local FONT_PRESETS = {
["Roboto"]        = { family = "rbxasset://fonts/families/Roboto.json",        enumName = "Roboto",       weight = Enum.FontWeight.Regular, titleWeight = Enum.FontWeight.Medium },
["Gotham"]        = { family = "rbxasset://fonts/families/GothamSSm.json",     enumName = "Gotham",       weight = Enum.FontWeight.Regular, titleWeight = Enum.FontWeight.SemiBold },
["Ubuntu"]        = { family = "rbxasset://fonts/families/Ubuntu.json",        enumName = "Ubuntu",       weight = Enum.FontWeight.Regular, titleWeight = Enum.FontWeight.Medium },
["Montserrat"]    = { family = "rbxasset://fonts/families/Montserrat.json",    enumName = "Gotham",       weight = Enum.FontWeight.Regular, titleWeight = Enum.FontWeight.Medium },
["Nunito"]        = { family = "rbxasset://fonts/families/Nunito.json",        enumName = "Nunito",       weight = Enum.FontWeight.Regular, titleWeight = Enum.FontWeight.SemiBold },
["Source Sans"]   = { family = "rbxasset://fonts/families/SourceSansPro.json", enumName = "SourceSans",   weight = Enum.FontWeight.Regular, titleWeight = Enum.FontWeight.SemiBold },
["Roboto Mono"]   = { family = "rbxasset://fonts/families/RobotoMono.json",    enumName = "RobotoMono",   weight = Enum.FontWeight.Regular, titleWeight = Enum.FontWeight.Medium },
["Code"]          = { family = "rbxasset://fonts/families/Inconsolata.json",   enumName = "Code",         weight = Enum.FontWeight.Regular, titleWeight = Enum.FontWeight.Medium },
["Michroma"]      = { family = "rbxasset://fonts/families/Michroma.json",      enumName = "Michroma",     weight = Enum.FontWeight.Regular, titleWeight = Enum.FontWeight.Regular },
["Titillium Web"] = { family = "rbxasset://fonts/families/TitilliumWeb.json",  enumName = "TitilliumWeb", weight = Enum.FontWeight.Regular, titleWeight = Enum.FontWeight.SemiBold },
}
local function resolveFontEnum(enumName)
if enumName then
local okEnum, f = pcall(function() return Enum.Font[enumName] end)
if okEnum and f then return f end
end
return Enum.Font.Gotham
end
local function makeFontAsset(family, weight)
if not family then return nil end
local okFace, f = pcall(function()
return Font.new(family, weight or Enum.FontWeight.Regular)
end)
if okFace and f then return f end
return nil
end
local CURRENT_FONT_NAME = "Gotham"
local FACE_TEXT  = makeFontAsset(FONT_PRESETS["Gotham"].family, FONT_PRESETS["Gotham"].weight)
local FACE_TITLE = makeFontAsset(FONT_PRESETS["Gotham"].family, FONT_PRESETS["Gotham"].titleWeight)
local FONT_ENUM       = resolveFontEnum(FONT_PRESETS["Gotham"].enumName)
local FONT_ENUM_TITLE = FONT_ENUM
local trackedText = {}
local fontListeners = {}
local function registerFontListener(ownerInst, fn)
if not ownerInst or type(fn) ~= "function" then return end
fontListeners[ownerInst] = fn
end
local function applyFont(textObj, face, sizeEnum, sizePx, isTitle)
if face then
local okF = pcall(function() textObj.FontFace = face end)
if not okF and sizeEnum then
textObj.Font = sizeEnum
end
elseif sizeEnum then
textObj.Font = sizeEnum
end
if sizePx then
textObj.TextSize = sizePx
end
trackedText[textObj] = { isTitle = isTitle and true or false }
end
local widthCache = {}
local function setActiveFont(spec)
local chosenName = CURRENT_FONT_NAME
local newFaceText, newFaceTitle, newEnum
if typeof(spec) == "EnumItem" and spec.EnumType == Enum.Font then
chosenName = spec.Name
newEnum = spec
local okFrom, ff = pcall(function() return Font.fromEnum(spec) end)
newFaceText = okFrom and ff or nil
newFaceTitle = newFaceText
elseif typeof(spec) == "Font" then
chosenName = "Custom"
newFaceText = spec
newFaceTitle = spec
newEnum = FONT_ENUM
else
local query = tostring(spec or "Roboto")
local preset = FONT_PRESETS[query]
if not preset then
local lowerQ = string.lower(query)
for k, v in pairs(FONT_PRESETS) do
if string.lower(k) == lowerQ then
chosenName = k
preset = v
break
end
end
else
chosenName = query
end
if not preset then
local okRaw, rawEnum = pcall(function() return Enum.Font[query] end)
if okRaw and rawEnum then
chosenName = rawEnum.Name
newEnum = rawEnum
local okFrom, ff = pcall(function() return Font.fromEnum(rawEnum) end)
newFaceText = okFrom and ff or nil
newFaceTitle = newFaceText
else
warn("[latte.cc] unknown font: " .. query)
return false
end
else
newEnum = resolveFontEnum(preset.enumName)
newFaceText = makeFontAsset(preset.family, preset.weight)
newFaceTitle = makeFontAsset(preset.family, preset.titleWeight) or newFaceText
end
end
CURRENT_FONT_NAME = chosenName
FACE_TEXT = newFaceText
FACE_TITLE = newFaceTitle
FONT_ENUM = newEnum or Enum.Font.Gotham
FONT_ENUM_TITLE = FONT_ENUM
widthCache = {}
for obj, info in pairs(trackedText) do
if not obj or not obj.Parent then
trackedText[obj] = nil
else
local face = info.isTitle and FACE_TITLE or FACE_TEXT
local fEnum = info.isTitle and FONT_ENUM_TITLE or FONT_ENUM
if face then
local okF = pcall(function() obj.FontFace = face end)
if not okF then obj.Font = fEnum end
else
obj.Font = fEnum
end
end
end
for ownerInst, fn in pairs(fontListeners) do
if not ownerInst or not ownerInst.Parent then
fontListeners[ownerInst] = nil
else
pcall(fn)
end
end
return true
end
local function fontPx(referencePx)
local n = math.floor(referencePx * SCALE + 0.5)
if n < 9 then n = 9 end
return n
end
local function clamp(v, lo, hi)
if v < lo then return lo end
if v > hi then return hi end
return v
end
local function mix(a, b, t)
return a + (b - a) * t
end
local function mixCol(a, b, t)
return Color3.new(mix(a.R, b.R, t), mix(a.G, b.G, t), mix(a.B, b.B, t))
end
local ACCENT_LOW_F = 0.87
local function mk(class, props, parent)
local o = Instance.new(class)
for k, v in pairs(props) do
if k ~= "Parent" then o[k] = v end
end
if parent then o.Parent = parent end
return o
end
local function corner(inst, r)
local c = Instance.new("UICorner")
c.CornerRadius = UDim.new(0, SF(r))
c.Parent = inst
return c
end
local function cornerFull(inst)
local c = Instance.new("UICorner")
c.CornerRadius = UDim.new(0.5, 0)
c.Parent = inst
return c
end
local function stroke(inst, col, th, tr)
local s = Instance.new("UIStroke")
s.Color = col
s.Thickness = SF(th or 1)
s.Transparency = tr or 0
s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
s.Parent = inst
return s
end
local function gradient(inst, c0, c1, rot)
local g = Instance.new("UIGradient")
g.Color = ColorSequence.new(c0, c1)
g.Rotation = rot or 90
g.Parent = inst
return g
end
local liveTweens = setmetatable({}, { __mode = "k" })
local animationsEnabled = true
local tween, tweenTimed
do
local tweenInfoCache = {}
local function getTweenInfo(dur, style, dir)
local s = style or Enum.EasingStyle.Quad
local d = dir or Enum.EasingDirection.Out
local q = math.floor(dur * 200 + 0.5)
local key = tostring(q) .. "|" .. s.Name .. "|" .. d.Name
local ti = tweenInfoCache[key]
if not ti then
ti = TweenInfo.new(dur, s, d)
tweenInfoCache[key] = ti
end
return ti
end
local function speedToDuration(speed)
local d = 3 / math.max(speed, 1)
return clamp(d, 0.05, 0.45)
end
local function cancelPrevTween(prev)
if not prev then return end
local ps = prev.PlaybackState
if ps == Enum.PlaybackState.Playing or ps == Enum.PlaybackState.Delayed then
pcall(prev.Cancel, prev)
end
pcall(prev.Destroy, prev)
end
local function runTween(inst, props, dur, style, dir)
if not inst or not inst.Parent then return nil end
local bucket = liveTweens[inst]
if bucket then
for prop in pairs(props) do
local prev = bucket[prop]
if prev then
cancelPrevTween(prev)
bucket[prop] = nil
end
end
end
if not animationsEnabled or (dur or 0) <= 0 then
for prop, val in pairs(props) do
inst[prop] = val
end
return nil
end
local t = TweenSvc:Create(inst, getTweenInfo(dur, style, dir), props)
if not bucket then
bucket = {}
liveTweens[inst] = bucket
end
for prop in pairs(props) do
bucket[prop] = t
end
local function onDone()
local curBucket = liveTweens[inst]
if curBucket then
for prop in pairs(props) do
if curBucket[prop] == t then
curBucket[prop] = nil
end
end
end
pcall(t.Destroy, t)
end
if t.Completed.Once then
t.Completed:Once(onDone)
else
local c
c = t.Completed:Connect(function()
if c then pcall(c.Disconnect, c) end
onDone()
end)
end
t:Play()
return t
end
tween = function(inst, props, speed, style, dir)
return runTween(inst, props, speedToDuration(speed or L.motionColour), style, dir)
end
tweenTimed = function(inst, props, dur, style, dir)
return runTween(inst, props, dur, style or Enum.EasingStyle.Quint, dir)
end
end
local function fadeOutSubtree(container, dur)
if not (container and container.Parent) or not animationsEnabled or (dur or 0) <= 0 then
return
end
local list = container:GetDescendants()
for i = 1, #list do
local d = list[i]
if d:IsA("UIStroke") then
if d.Transparency < 1 then
tweenTimed(d, { Transparency = 1 }, dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end
elseif d:IsA("GuiObject") then
local props = nil
if d.BackgroundTransparency < 1 then
props = props or {}
props.BackgroundTransparency = 1
end
if (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and d.TextTransparency < 1 then
props = props or {}
props.TextTransparency = 1
end
if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.ImageTransparency < 1 then
props = props or {}
props.ImageTransparency = 1
end
if props then
tweenTimed(d, props, dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end
end
end
end
local activeSprings = {}
local activeSpringCount = 0
local sharedSpringConn = nil
local function stopSharedSpringLoop()
if sharedSpringConn then
pcall(sharedSpringConn.Disconnect, sharedSpringConn)
sharedSpringConn = nil
end
end
local function ensureSharedSpringLoop()
if sharedSpringConn then return end
sharedSpringConn = RENDER_SIGNAL:Connect( function(dt)
local clampedDt = (dt > 0.05) and 0.05 or dt
for sp in pairs(activeSprings) do
if sp.guard and not sp.guard.Parent then
activeSprings[sp] = nil
activeSpringCount = activeSpringCount - 1
else
local k = 1 - math.exp(-(sp.speed or 20) * clampedDt)
sp.cur = sp.cur + (sp.target - sp.cur) * k
if math.abs(sp.target - sp.cur) < 0.15 then
sp.cur = sp.target
activeSprings[sp] = nil
activeSpringCount = activeSpringCount - 1
sp.onStep(sp.cur)
else
sp.onStep(sp.cur)
end
end
end
if activeSpringCount <= 0 then
activeSpringCount = 0
stopSharedSpringLoop()
end
end)
end
local function createFloatSpring(initial, speed, onStep, guardInst)
local sp = {
cur = initial,
target = initial,
speed = speed or 20,
onStep = onStep,
guard = guardInst,
}
local function stop()
if activeSprings[sp] then
activeSprings[sp] = nil
activeSpringCount = activeSpringCount - 1
if activeSpringCount <= 0 then
activeSpringCount = 0
stopSharedSpringLoop()
end
end
end
local function setTarget(v, animate)
sp.target = v
if not animate or not animationsEnabled then
stop()
sp.cur = v
sp.onStep(sp.cur)
return
end
if math.abs(sp.target - sp.cur) < 0.15 then
stop()
sp.cur = sp.target
sp.onStep(sp.cur)
return
end
if not activeSprings[sp] then
activeSprings[sp] = true
activeSpringCount = activeSpringCount + 1
ensureSharedSpringLoop()
end
end
return {
set = setTarget,
stop = stop,
get = function() return sp.cur end,
}
end
local meta = setmetatable({}, { __mode = "k" })
local function metaOf(inst)
local m = meta[inst]
if not m then
m = {}
meta[inst] = m
end
return m
end
local function iconFrames(inst)
local m = meta[inst]
return m and m.frames
end
local function ringBase(ring)
local m = metaOf(ring)
if not m.base then m.base = 1 - ring.BackgroundTransparency end
return m.base
end
local function parkRing(ring)
local m = metaOf(ring)
m.base = 1 - ring.BackgroundTransparency
ring.BackgroundTransparency = 1
end
local function showRing(ring, on)
local base = ringBase(ring)
ring.BackgroundTransparency = on and (1 - base) or 1
end
local ICON_ATLAS = {}
do
local raw = {}
raw.bolt15 = { 11, 15, [[
            00000000020001abec1400000000020006aaffed1200000003000ebcfffe94000400030016c9fff9fe320003040020d5fff8ffc80305
            02002ae1fffbfcff5300000039e4fff8fefff556464723f8fffffffffffefffffff275a5a5a6f5fffffcfaff8c00000027fafdfdfcff
            75000307019ffff9feff680004010014effcfefb5800050004006bfffff64a000500000106cfffe83b0004000000001dfee732000400
            000000
        ]] }
raw.bolt23 = { 17, 22, [[
            00000000000000000103006bf5b60902010000000000000002010081ffffff1f00020000000000000300039ffffafec2020200000000
            0000040010b9fffbfcff5800040000000000040021d0fffbfdffe109010100000000040035e4fffbfffbff7f00040000000004004df3
            fffcfffefef51d0002000001030068fffffdfffffbffa80005020201010084fffdfdfffffffdfc300000000000069dfffcfefffffffd
            ffd82f302f2f2b01b3fff8fbfbfbfefffffffcfffffffffeaff7fffffffffffffffffffffffffffcfff842a0a5a5a6a2e1fffeffffff
            fffbfff04b000000000000e0fffdfffffffbffe3320003040307036bfffcfffffffbffce1f00040000000103d1fffcfffffbffb70f00
            03000000030045fffdfffefcff9c020002000000000300b2fffcfdfdff8100020200000000020027fafefcfffd650003010000000000
            04008efff9fff34b0004000000000000010012ecfeffde3200040000000000000002001bf1fed42100040000000000000000
        ]] }
raw.check15 = { 13, 10, [[
            0000000000000000010203b6d901000000000000010300a1ffe600000100000001040098ffe127010000010000040089ffea2d00d6b5
            06010204007cfff0390004e1ffad0205006efff64400040020d9ffa10060fffb50000400000026e7ffb5f7ff5c0004000000040030e8
            ffff670004000000000004003de17a00040000000000
        ]] }
raw.check23 = { 20, 14, [[
            000000000000000000000000000001030080eb9a0000000000000000000000000001030084ffffff0000000000000000000000000103
            008cfff9ff89020401000000000000000001030090fff7ff80000000000200000000000001030096fff7ff7d00042059110003000000
            000102009bfff8ff76000401e7ffd41d00030000010200a0fff8ff7000040000ecffffdb200003010201a5fff8ff6a000400000031e5
            ffffde22000302aafff9ff640004000000000029e4ffffe02200b0fff9ff5e00050000000000040026e0ffffdab8fffafd5800050000
            0000000000040022ddfffffffdfd53000500000000000000000003001dd3fffef54b0005000000000000000000000003001ccbe64a00
            05000000000000000000
        ]] }
raw.chevron15 = { 13, 8, [[
            dab6030201000000010203b6dae5ffa200030100010300a2ffe526dfff98000302030098ffdf26002ce9ff8a0006008affe92c000400
            37efff7e007effef37000400040041f7ffb1fff741000400000004004bf6fff64b0004000000000005005be35b0005000000
        ]] }
raw.chevron23 = { 20, 12, [[
            93ea78000400000000000000000000040078ea93ffffff6e0004000000000000000004006effffffacfff9ff67000500000000000005
            0067fff9ffac06b1fff8ff5e00050000000005005efff8ffb1060107bbfff8ff5500050000050055fff8ffbb070102000ac2fff9fc4c
            000404004cfcf9ffc20a00020002000ec9fffaf944000044f9faffc90e0002000000020012cffffbf53333f5fbffcf12000200000000
            00030017d5fffeeeeefeffd51700030000000000000003001cdcffffffffdc1c0003000000000000000000030020ddffffdc20000300
            00000000000000000000040029d9d9290004000000000000
        ]] }
raw.cross15 = { 15, 15, [[
            00000003000052f433000003000000000003001c73d4ffc76b16000300000003005cedfffffbffffe652000300030055ffff8aa3ff8d
            96ffff4d00030215ecff630039bf20006cffe812030069ff910006000000060096ff65001cbefd600d03072b02030c61fdbd1cfdfffa
            ffa50071ff4f00a5fffafffc92ebfcbe5a013cab27015abefceb920091ff530006000000060056ff9000033bffe01b0019610e0020e3
            ff38030300a4ffd33176ff553bdaff9e000301020bb6ffffeefcedffffac080201000100026cd0fcfdfac76100000100000001000001
            84fe67000001010000
        ]] }
raw.cross23 = { 23, 22, [[
            000000000000010403009df8810004040100000000000000000000000300000027f4ffe1170000000200000000000000000003000b6c
            c4f2fefefdefbd6206000300000000000000030043d8ffffffffffffffffffd03b0003000000000003005cfeffffffd3f5fef0d6ffff
            fffa53000300000003003ffefbffcd400cf3ffdc044cd4fffcfb3700030001010addfeffb409000399ec7f00000ebbffffd608020105
            0168fffed7090004000013000105000ddbfeff6201050200c5fefe43000500000100020000050046fffec200020031f2ffe528060001
            00001e000001000628e5fff23100b3f8fefffaf8c9120204a5f38c000212c9f8fafffef9b3fffffeffffffff2e000df6ffdd01002dff
            fffffffeffff5ebafcffeeb27502030057ab4300030275b2effffcba5e0000e5ffed0900010000000000000001000aeeffe500000701
            a4ffff8900060000000000000006008effffa20107030038fffbfa480006033881290404004ffcfbff3500030003009dfffaf65c0000
            e3ffc7000066faf9ff970003000001030bc7fffbffb565effbe063c0fffbffc0080301000000020010b6fffffffffeffffffffffffaa
            0c000100000000000200006bddffffffffffffffd45f000001000000000000000101000a498ef9fef181410400010100000000000000
            00000004000000dbffc100000003000000000000
        ]] }
raw.cube15 = { 15, 15, [[
            030000000e55b4eeb658100000000300023e90e1fffffbffffe29240030049d1ffffffb3582058b3ffffffd34af0ffe0661000000000
            001066defff0fffcf0aa5c1b0000001959a8f7fffffeffffffffefa665a4f2ffffe4f3fefffffffcfcfffffffff3a54d0bd5ffffffff
            fffffef9fb9a18000000d9fffffffffffffffbff6800080301d8fffffffffffffffbff7201050204d9fffefffffffffffbff71030800
            00d5fefffefbfefffffbff6d00001a66eeff98fffffffdfdfbff7a48abf7ffff9800439ce4fffffffff8ffffe79842000100001461bf
            fafdfcbd5d13000001
        ]] }
raw.cube23 = { 23, 22, [[
            00000103030000001a66bee8c26a1d000000030301000001030000001255a8e8ffffffffffebac5914000000030100000d4ea2e8ffff
            ffffffebffffffffffeaa6520f00000582e2ffffffffffe19843124398e1ffffffffffe5850699fffffdffe9a54f0d00000000000d4f
            a5e9fffdffff9afdfbfcf47a090000000704010407000000097af4fcfcfdfffffffde8b5691f000000020000002069b5e6f9feffffff
            fffffffffffff1b05b1500155bb0f0fffffffffffffffffffffffefcfcffffffebbcebffffffffffdb8fe4fffefffffffffffffffefc
            fcffffffffffe39a460800d5fffdfffffffffffffffffffffdfbf7a6500e00000004d9fffdfffffffffffffffffffffdffe300000003
            040100d8fffdfffffffffffffffffffffdffe30c030200010000d8fffdfffffffffffffffffffffdffe309000100010000d8fffdffff
            fffffffffffffffffdffe309000100010002d9fffdfefffffffffffffffffffdffe309000102050000d5fffcfffeffffffffffffffff
            fdffe30b040200000034e6fdffdffffafdfefffffffffffdffe30200002c7bccfefcffdf40ebfffffffbfdfffffffdffe22a6fc3faff
            ffffffeb40001c75c6fefffffffcfefffffaf8fffffffffcc5751c00020000002d7acafdfffffffffffffffac97a2d00000002000204
            010000003a90e3fefefee2903a00000001040200
        ]] }
raw.eye15 = { 15, 13, [[
            000003000869bee6f3e3b55b00000300030040cfffffffffffffffc12d0004005ffeffffc5714f73d4fffff24d004bfffcff87000018
            0800a1fffffd1aeafdfebb000a049cf35200d8fefda6fff9ff57000000c2fff70c70fffafbfdfdff312d81bbfffaff3149fffba6fff9
            ff4a2cfffffafffc0e6ffffa1aeafdfebe007afbfff76100d7fefd004bfffcff880016380f00a1fffffd030060feffffc7684972d3ff
            fff24d00030040cfffffffffffffffc12d00000003000869bee7f3e3b65b000003
        ]] }
raw.eye23 = { 23, 20, [[
            00000000000300002274b6ddefeedab06a1900000300000000000003001d94eefffffffefeffffffe7851100030000000103005eecff
            fff9fffffffffffdfaffffdf4a00040001030088fffffbfdfff7c4a2a6cafdfffcfbffff6e000004008ffffbfdfeff96230000000031
            a8fffdfdfdff7d030075fffafefcff6200000210340900007cfffdfefeff0039fffbfefcff89000604002cfedc630000a8fffcfffd06
            d0fffcfeffea0d030303031df9ffff660025f7fefeff6ffffcfffbffa400000000006efff8fdeb1000c4fffcffe7fefefffbff7d0110
            181566f5fefefdff3e019ffffbffe9fefefffbff80015cf2edfffffffffdff3f019ffffbff74fffcfffbffa40029fffffafefffcfdec
            1100c2fffcff08d4fffcfeffe80e008bfffffdfdffff6d0022f6fefeff003dfffbfefcff84000585efffffe9720000a3fffcfffd0300
            7cfffafefcfd5c00001a474514000075fffdfefdff00040095fffbfdfeff8e21000000002aa1fffdfdfdff83000103008ffffffbfdff
            f3be9c9fc4f9fffcfbffff7400000001020065f0fffff9fffffffffffef9ffffe5510004000000000300219bf3fffffffdfdffffffec
            8c160003000000000000030000287cbee4f6f4e0b7721e0000030000
        ]] }
raw.folder15 = { 15, 13, [[
            57dbecedecebad0700000000000003f2ffffffffffffa1201e1c1c1c1000fffefefefefefdfffaf7f8f8f7eb72fefffffffffffffdff
            fffffffffffefffffffffffffffffefefefefefefeffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
            fffffffffffffffffffffffffffffffffffffffffffffffffffffffefffffffffffffffffffffffffffefffeffffffffffffffffffff
            fffefff6fffffffffffffffffffffffffff665e9f9f9fafafafafafafaf9f9e965
        ]] }
raw.folder23 = { 23, 20, [[
            068ee5eff0f0f0efedca4000050202020202020201000098fffffffffffffffffff02b0000000000000000000201fcfdfefefefefefe
            fffbffd93620202020201f20170000fffffffffffffffffffffefffff8f9f9f9f9f8f8f1aa14fffffffffffffffffffffffdffffffff
            ffffffffffffb4fffffffffffffffffffffffffffefefefefefefefefcfeffffffffffffffffffffffffffffffffffffffffffffffff
            ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
            ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
            ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
            ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
            fffffffffffffffffffffffffffdfdfefffffffffffffffffffffffffffffffffffefdfd9effffffffffffffffffffffffffffffffff
            ffffffff9d0a98ecf6f6f7f7f7f7f7f7f7f7f7f7f7f7f7f6f6ec9809
        ]] }
raw.gear15 = { 14, 15, [[
            00030304029cf9fa9d02040303000100000000e6ffffe6000000000100484c137cfdfdfdfd7c134c480032feffecfffdfbfbfdffecff
            ff35c4fdfbfffcfffffffffcfffbfdc4dbfffdfcffd45d5dd4fffcfdffdb1ed0fefeec1a00001aecfefed01e0074ffffb300070700b3
            ffff730000a0ffffd300000000d3ffffa20096fffefdff890f0f89fffdfeff97eefcfafbfcffe9e9fffcfbfafced67fffffffffcffff
            fcffffffff66019fa963cafffcfcffca63a99e01000000000fefffffef0f000000000002030500c8ffffc80005030200
        ]] }
raw.gear23 = { 22, 22, [[
            000000000000030076e8fafae97800030000000000000000020200010207e1fffdfdffe10702010002020000000200000106001bfbfe
            fefefefb1b000601000002000200322a00001496fffdfffffdff961400002a320002004cfffac68ce2fffefffffffffeffe28cc6faff
            4e0015e7fffefffffffcfffefcfcfefffcfffffffeffeb1790fffcfffcfbfdfffcfffffffffcfffdfbfcfffcff90fbfdfefffffffffd
            fff3c3c3f3fffdfffffffffefdfa84fffffefffffdffb220000020b2fffdfffffeffff840064f4fdfefdffd6050003030005d6fffdfe
            fdf464000500b3fffcfbff7500060000060075fffbfcffb300050500aefffcfbff5f03040000040360fffbfcffae0005000dcdfefcfb
            ffa3000603030600a3fffbfdfed0100022cafffdfffffdfb4d000000004dfbfdfffffdffce23e2fffdfffffffefffc924c4c92fcfffe
            fffffffdffe3d4fcfdfffffefffffffffffffffffffffefffffdfcd24afffafbfdfffcfefefbfcfcfbfefefcfffdfbfaff4900a1ffff
            fff2fffffffffffffffffffff2ffffff9d00010ca59c4c1a74e4fdfefffffefde4741a4c9ca50b01000000000000003dfffdfffffdff
            3d000000000000000001030303030310eefffefeffee10030303030301000000000000000200c0fffcfcffc00002000000000000
        ]] }
raw.kb_head = { 16, 11, [[
            55d4e1e2e1e1e1e1e1e1e1e1e1d78800e8f9e0f9e0e2f7e0e8f3e8f2e0ede400ffd514ce0d2dbb0c48a150950a74ed00ffdd3dd63651
            c73568b16da8348ded00fff4b9f1b9c1edbacae4cce1b8d6ef00fed312cb0829b80745a04f920672ed00ffe250dc4b60c54a74b47eb3
            4a98ed00ffefa4ee9e9999989899bcd69ec9ef00f9df58da4d4949494a4982b34e9beb00b8f8eafdece6e6e6e6e7f0f8ecf0ca00398d
            9696959595959696959595905a00
        ]] }
raw.kb_row = { 16, 11, [[
            48d1dfdfdfdfdfdfdfdfdfdfdfdfc736e7fffbfffdfbfffdfdfffbfffdfdffc5ffe102e90e06e90e0ae904e90e0afbdfffe306e91208
            eb100eeb06e9100efbdfffffe7ffebe9ffebe9ffe9ffebe9ffdfffdd00e70800e90806e900e70806f9dfffe306e91408eb120eed08e9
            120efbdfffffe5ffe9dfdfdfdfdfe5ffe9e9ffdfffdb00e504000000000000e70602f9dfefffdbffe1d7d7d7d7d7dbffe3e1ffcd62ef
            ffffffffffffffffffffffffe948
        ]] }
raw.keyboard15 = { 15, 11, [[
            58dcf4f2eef6f0eff6eff1f6eef3f5f2ffe5f2ffe5fafde5fff6e5ffefe7ffdc0044c500849500ae6600d32a00feec538ade51b3bf51
            cfa052e67954fffbb9d3f9b6e6ebb6f2ddb7fbccbaffd90031be00758800a25500cd1500fff9a5c5f4a3e3eba3f6d7a4f8bca6fef06e
            9de36d62606c5f636fea8f6fffdb003abe00000000000000cc2000f8ffd1e3fbd1d0d0d0d0d0d2fdded36cf0ffffffffffffffffffff
            ffffff
        ]] }
raw.keyboard23 = { 23, 17, [[
            078fe5eeeeeff0efeeeff0f0eeeef0f0efeeeff0efeeef99fffffffffffffffffffffffffffffffffffffffffffffcfdffe5d9f0fef1
            d9e6fffadadcfcffe3d9f3feedd9e6fdffe215054dff53061afa990607aeee100667ff3a0514fcffd4000027ff2e0000f57b000094e3
            000044ff130000feffef564383ff88435bfdbb4345cbf6524397ff754356fffffffffffffffffffffffffffffffffffffffffffffffe
            ffeb402c71ff762c45fcb02e2fc2f43b2c87ff612c3ffdffd3000024ff2b0000f579000092e3000041ff100000feffe82f1d64ff691d
            35f8a61e1fb9ef2b1d7bff531d2ffffffffffffffffffffffffffffffffffffffffffffffffefff26a5693ff96575855555757555558
            57a4ff87566afcffd5000028ff2e0000000000000000000044ff140000fdffe00b0044ff49000100000000000001005eff30000afefd
            fed8cbe7ffe7cbcccbcbcbcbcbcbcccbebffe3cbd8a6ffffffffffffffffffffffffffffffffffffffffffff0ea3f5fbfcfefffefcfc
            fcfcfcfcfcfcfcfcfefffdfcfd
        ]] }
raw.lock15 = { 13, 15, [[
            0000020062c8eac862000200000002008afffff5ffff8900020003003cffe2461646e2ff3c0003040291fe5b0004005bfe9102040500
            a9ff2500000025ffa90005001fbaff542d312d54ffba1f0080f6fefffffffffffffffef680fffffffffffffffffffffffffffefeffff
            fffffffffffffffefeffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
            ffffffffffffffffffffffffffffffffffffffffb6fffdfffffffffffffffdffb6
        ]] }
raw.lock23 = { 20, 23, [[
            0000000002000568bee6e6be6805000200000000000000020023c6ffffffffffffc62300020000000000020215dffffffff4f4ffffff
            df1502020000000003009cfffce65e1c1c5ee6fcff9c0003000000010019f5fdf42d000000002df4fdf5180001000003004fffffa000
            0701010700a0ffff4e0003000004026bfeff7103060202060371fffe6b02040001060069ffff6800000000000068ffff690006010000
            1b81ffff8123272323272381ffff811b000015aef5fcfffffdfcfcfcfcfcfcfdfffffcf5ae15b2ffffffffffffffffffffffffffffff
            ffffffb2fcfcfefffffffffefefefefefefffffffffefcfcffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
            ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
            ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
            fffffefffffffffffffffffffffffffffffffffffffeffffffffffffffffffffffffffffffffffffffffdefffeffffffffffffffffff
            fffffffffffeffde52f6fdfefffffffffffffffffffffffffefdf652
        ]] }
raw.logo_acc = { 23, 21, [[
            00000000000000000101235000020000000000000000000000000000000000030087e602020100000000000000000000000000000001
            0107d9ff69000300000000000000000000000000000004005efffcee1201010000000000000000000000000000040231f8fbff850003
            0000000000000000000000000000000000a0fffaf9250002000000000000000000000002012f400119ebfbffa9000300000000000000
            000000000300afd0000080fffdff44000300000000000000000003003efcff4c0116daeceeb003020000000000000000000303c1fffe
            4b0000091110140200000000000000000003005effffc00002010000000000000000000000000001020fdbfdf8330002000101010100
            0000000000000000040080ffffa100030000000000000000000000000000020122f0fdf0240202000000000000000000000000000003
            00abffff800004000000000000000000000000000003003ffffddc0f020100000000000000000000000000000306cdfeff5e00030000
            00000000000000000000000000005cfffecc07030100000000000000000000000000000018eaffff3f00030000000000000000000000
            00000000007ceeeaae000200000000000000000000000000000000001411120300000000000000000000000000000000000000
        ]] }
raw.logo_bar = { 23, 21, [[
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000010101010101010101010100000000000000000000000000000000000000000000000000000000000000000001001010
            111111111111111119060000000000000000030077edeaedededededededede31300010000000000010116f3ffffffffffffffffffff
            f51000010000000000030075ece6eae9e9e9e9e9e9e9e9df130001000000000000001311111212121212121212121b07000000
        ]] }
raw.logo_bare = { 23, 21, [[
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000303020000000000000000000000000000000000000000000000010000000000000000000000
            00000000000000043c412d0001000000000000000000000000000000010012f7ffee1302000000000000000000000000000000010011
            ebfbff7b00000000000000000000000000000000010011f4fffff01d0000000000000000000000000000000000054146454817
        ]] }
raw.logo_dot = { 23, 21, [[
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            00010100000000000000000000000000000000000000000000000000000000000000000000000000000000000002011e150101000000
            00000000000000000000000000000300af93000300000000000000000000000000000000020033ffff31000200000000000000000000
            000000000001003044422100010000000000000000000000000000000000000000000000000000000000000000000000000000000002
            030301000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
        ]] }
raw.logo_low = { 23, 21, [[
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000010303030200000000000000000000000000000000000000000000000100000000000000
            0000000000000000010021423f412100010000000000000000000000000000020032ffffffd904020100000000000000000000000000
            0003009dfff6ff6b00030000000000000000000000000000020118ebfcfdee1102010000000000000000000000000000040080fff8ff
            940003000000000000000000000000000001020fdcfbf6f62e0002000000000000000000000000000003005effffffd4070200000000
            0000000000000000000001010987807e7f15000100000000000000000000000000000000000000000000000000000000000000000000
            000000000004040404010000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
            000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
        ]] }
raw.mouse15 = { 12, 15, [[
            020058c7f86868f8c7580002007fffffff6868ffffff7f004efffdf8ff6868fff8fdff4ebefbf9f8fc6767fcf8f9fbbef7ffffffff70
            70fffffffff7a7b4b4b1b44242b4b1b4b4a732363636363c3c3636363632f7fffffffffffffffffffff7eafdfcfdfdfdfdfdfdfcfdea
            ecfffefffffffffffffeffececfffefffffffffffffeffecd8fdfdfffffffffffffdfdd885fffbfffffffffffffbff840ecbfffdffff
            fffffdffcb0e0019bffdfdfffffdfdbf1900
        ]] }
raw.mouse23 = { 17, 22, [[
            0003001581cff6cf00ccf7d08216000300030046dfffffffcf00ccffffffe04800030041fdfffbfcffcf00ccfffbfbfffe430010e0ff
            fbfffdffcf00ccfffcfffbffe31173fffcfffffdffcf00ccfffcfffffcff76c4fefdfffffdffcf00ccfffcfffffdfec7e3fbfafbfbf9
            fbcc00c9fbf8fbfbfafbe5ffffffffffffffe002ddffffffffffffff5f66656666656651005066646666656660121414141414141726
            1714141414141412f0fffffffffffffffdfffffffffffffff2effffffffffffffffffffffffffffffff1edfefdfefefefefefefefefe
            fefefdfeefeefffefffffffffffffffffffffffefff0eefffefffffffffffffffffffffffefff0edfffefffffffffffffffffffffffe
            ffefdbfffefffffffffffffffffffffffeffdea5fefcfffffffffffffffffffffffcfea93ffffcfffffffffffffffffffffffbff4200
            9ffffafffffffffffffffffffaffa2000209b7ffffffffffffffffffffffb90a020100058cf4fdfffffffffffdf58e050001
        ]] }
raw.palette15 = { 15, 15, [[
            0002000162c0eeffeec06201000200020022bdffffffedffffffbd220002011ee3fffbfdac02acfdfbffe31e0102beffdef4ffc336c3
            fff4deffbe0255ffda0061ffffffffff6100daff54bbfee94c9cfffbfefbff9c4eecfebbedffffffffffffffffffffffffffecfdffc7
            dffdfefffffffcf9f8fbfbfffde80041fffcfffffeffffffffffd4d6f979adfffdfffeffc69d9d9c831983fffffffffffdffca000000
            00000018ebfafafffffcffba0006040404010056fffefdfffefef928000200000003006af8fffffffbff5d00040000000003003dc4fc
            fdfef32a0002000000
        ]] }
raw.palette23 = { 23, 22, [[
            0000000102000653a4d9f3fbf3d9a45306000201000000000001000057d0ffffffffffffffffffcf5700000100000001000aa4fffffe
            fcfefbd1fbfefcfeffffa40a00010001020bc0fff7fbfffdfd560256fdfdfffbf7ffc00a02010300acfffbfffffefffb1b001bfbfffe
            fffffbffac0003005cfffbf9a9d0fffcffc26ac2fffcffcfa9f9fbff5c000bdefdff71000bdffffdfffffffdffdf0b0071fffdde0b5d
            fffaff690004dcfffdfdfbfdfdffdc040069fffaff5db1fefbfff49cc5fffefffffffffffeffc59cf4fffbfeb1e2fffefcffffffffff
            fffffffffffffffffffffffeffe2f9fffffffffffcfffffffffffffffffffcfbfefffffff7fdfefe8a4bc7fffdfffffffffffffffefe
            fefefefefcffedffde00003dfffcfffffffffffefdffffffffffffffb6ccfff44a1395fffcfffffffffffffff7f6f6f6f4ea9d108bff
            feffebfffffffffffffefeeb541e1c1b1a1a1000002dfafdfffffdfffffffffffbff6f00000000000000030100a4fffbfeffffffffff
            fffcff52040502020202010000011ceffefdfffffffffffffbffa400030000000000000003004cfffffcfffffffffffefff71e000200
            000000000000030056f8fffcfefffffffffcff5a00040000000000000000040033c4fffffffffffffdff460003000000000000000000
            03000365d0fdfefffdffc1050200000000000000
        ]] }
raw.pin15 = { 11, 15, [[
            02001183cfe7d2891700020025d5ffffffffffdc2e000dd5fffafcfffdfaffe01476fffaffffe5fffffaff88ccfefcfb5f0a49f4fdfe
            dbebffffc6000500a9fffdf7deffffd8020000c0fffeec9ffffaffa74993fffbffb139fdfefefffffffffdff4800b1fffcfcfcfcfcff
            c001002dfcfcfefffffcff390003008efffbfffbff9f000301020bddfffbffe71202020003003efbfbfe4c0003000000040087ff9600
            040000
        ]] }
raw.pin23 = { 17, 23, [[
            00000300065eb0ddecdeb26109000300000003003eceffffffffffffffd144000300030057fdfffdfdfefefefdfcffff5e00030034fb
            fefcfffffefefefffffcfdfe3a0004cafffcfffffdfffffffdfffffcffd1064efffdfffffeffffe5fcfffefffffcff57a6fefcfffdff
            d0360e2bbcfffdfffcfeafd8fffefefef6240001000fe8fefefeffe0eefffefcffc30004010600a6fffbfffff4e5fffefdffcf000503
            0600b3fffcfeffecb9fefcfffdfd490000002ff6fdfefdfec26cfffdfffefef0703a63e4fffefffcff7517edfefefffffffffffffffe
            fffefef11c008ffffbfffffefcfefcfefffffbff9700011bf4fdfefffffffffffffffefdf72001040082fffbfffffffffffffffbff8b
            000301020ce0fefdfffffffffffdfee610020100030050fffbfffffffffffbff5800030000000300a8fffcfffffffcffb00003000000
            00020215e8fefdfffdfded1a01020000000000030050fffcfefbff58000300000000000000040095fff9ff9d00040000000000000000
            010309cffed40c020100000000
        ]] }
raw.plus15 = { 13, 13, [[
            58dcecedededededededecdb55f2ffffffffffffffffffffffeefffefefefefffffffefefefefefefffffdfde769e9fdfdfffffbffff
            ffffffcf00d4fffffffffcfffeffe9d3a804abd4eafffffcfffcff5700000000005afffcfcfffeffdec19a039dc0dffffefcffffffff
            ffd100d6fffffffffcfefffffcfce256e5fcfcfffffbfffefffffffffffffffffffefdf7fffffffffffdfffffffffff369edfcfbfcfc
            fcfcfcfbfcec65
        ]] }
raw.plus23 = { 20, 20, [[
            0790e6eff0f0f0f0f0f0f0f0f0f0f0f0efe58d0698ffffffffffffffffffffffffffffffffffff94fcfdfefefefefefefefefefefefe
            fefefefdfdf9fffffffffffffffffffffffffffffffffffffffcfffffffffffffffffffffffffffffffffffffffcfffffffffffffefe
            f74245f8fefffffffffffffcfffffffffffefbfee00000e3fefcfefffffffffcffffffffffffffffe80709ebfffffffffffffffcffff
            fffefffee4e7cc0406cfe6e4fefffefffffcfffffefef93f0a0c090000090c0a42fbfefefffcfffffefef933000100000000010036fa
            fefefffcfffffffefff8dadcc20406c5dcdaf8fffefffffcffffffffffffffffea0709edfffffffffffffffcfffffffffffefbfddf00
            00e2fdfbfefffffffffcfffffffffffffefef63639f7fefefffffffffffcfffffffffffffffffffcfcfffffffffffffffffcffffffff
            fffffffffffffffffffffffffffffffcfdfdfefffffffffffffefefffffffffffffefdfaa2ffffffffffffffffffffffffffffffffff
            ff9e0ca1f3fbfcfcfcfcfcfcfcfcfcfcfcfcfcf29e0b
        ]] }
raw.search15 = { 15, 15, [[
            0100026bccfbffd57e0d00020000000111b9ffffeae7ffffcf250002000004baffc6410d0b34afffda1002010063ffc70a0000000000
            a8ff83000400cbfe3a0006010105001af6e1050001fae70601010000000200c7ff200002ffda0100010000000201b7ff280002e8f717
            03020000010303e3f81200019aff820004040405005cffba00020025f2fc630000000049ecfa390104000056ffffc07d78b3ffffff86
            000301030049d0ffffffffe07ce7ff870004000300033c686d460d0037eeff800000000300000000000006003bedff88000000010304
            04030100040046f4fb
        ]] }
raw.search23 = { 23, 22, [[
            00000200003b98d5f2fbebc57c1e00010100000000000000020019a5faffffffffffffffea76000001000000000002002de1fffffff5
            d6cbdfffffffffad06020100000000011ae5ffffeb7320020008349cfffaffa600030000000000b0fffed3220000000100000055f9f9
            ff5f000300000040fffdec1f00050101000102060064fffdde0801010000a4ffff760005000000000000010400c7ffff4500030000de
            fff82001020000000000000004016bfffe8100040000f7ffdd0500010000000000000003003fffffa200040000faffd9030001000000
            0000000003003bffffa600030000e7fff11501010000000000000004015bfffe8e00040000b7feff590004000000000000000400aeff
            ff59000400005cfffed50601040000000001060039fbfff1140001000007d1ffffa6020001040403000025e1feff8200030000000039
            fdfbffc03900000000095fe8fffbf41b000400000003005bfeffffffca9d91a8ddfffffffffdc8130003000000030046dcffffffffff
            ffffffffbae9ffffcf17000300000003000e72c8f2fffffee9b2510035eefdffd41b0003000000030000001c384030120000030034ec
            feffd91e00000000000104000000000000020300040032ecffffda250000000000000002030302010000000004002fe5feffdf000000
            0000000000000000000000000000040030e8fcec
        ]] }
raw.shield15 = { 14, 15, [[
            02030000116ddee474160000030200002282dfffffffffe7882800001fa0f6fffffdf34f9cfbffffaa2bc9fffffbfdfff810002380e3
            ffdff1fcfdfffefff71e0300000edcffdffffefffefff71b00040404e6f8befffdfffefff71b00030022fed687fffcfffefff71b0005
            0151fe9c3dfffefffefff71b000500abff5104cefefcfefff71b000127f9e00b0058fffbfefff71d0200b4ff6b000201befffafff81a
            0080ffcf060202011ee8fffdf51d88fff12d00020002002ddbfff6e0ffe43c0002000000030018b0feffbb2300030000
        ]] }
raw.shield23 = { 22, 22, [[
            00000002040000002383e6ec8d2b000000040200000000020300000245a4f0fffffffff3ad4d0600000303000200001b72d0fffffffc
            fcfeffffffffd77b2200000200349feffffffdfcfdfff54183dffffffffff2a93e0054fbfffffbfdfffffefff814000d58b9fbffffff
            ff69defffafefffffffffefff71e040000002f8ce2fafef3eefefefffffffffffefff71c00030302000015e7fefee3fffeffffffffff
            fefff71c0002000003040debfff4c9fffdfffffffffffefff71c00020000020028fcffdf9efffcfffffffffffefff71c000200000300
            4fffffb764fffdfffffffffffefff71c0002000004008affff7d25f7fffefffffffffefff71c000200000102d3fffd3a00c3fefcffff
            fffffefff71c000200030140fffed6060063fffcfffffffffefff71c0002000300baffff7b00010be3fefdfffffffefff71c00020400
            4ffffdf0160103005efffbfffffffefff71c00050014e4fcff760003000300b8fffbfffffefff71c030007bfffffcc0503010002011a
            e8fffcfffefff71f0015bdfffbf4280002000000030039f4fffbfefff60f45defffcfd4c0003000000000003003be8fffcfef6baffff
            fff24c00040000000000000003001fb5ffffffffffffc12b000300000000000000000003000067e5fdfaeb750200030000000000
        ]] }
raw.skull15 = { 15, 15, [[
            000300035baedbe9dcb05e0500030003003acaffffffffffffffcd3e00030046fafffdfdfefefefdfdfffc4b001bebfffbfdfeffffff
            fefdfbffef2094fffbfefffffefffefffffffbff9ce4feffffdaf5fffeffefd4fffffeeafcfefc610229dcfed721005dfcfefff3ffd1
            00070077ff6e000800d1fff8c9fee5100000a2ff9c000012e7fdd160ffffc76196fffdff9160c7ffff6802b2ffffffffffffffffffff
            ffb803010dbafcf9fafcfffcfaf9fcbf100104002efffefffffffffffcff340004030138ffffcbbaffb3cbfeff3e010302001deeff7d
            58ff467dfff1210002
        ]] }
raw.skull23 = { 23, 23, [[
            000000020000064c95c8e4ede4c7944a05000102000000000002000063d1ffffffffffffffffffcf61000002000000030021c0fffffe
            fcfdfefefefdfcfeffffbd1f00020002002ae4fffbfdfffffffffffffffffffdfbffe22800020212dffffbffffffffffffffffffffff
            fffffaffdc1002009efffafffffffffffffffffffffffffffffffaff990032fcfdfffffffefdfffffffffffffffdfefffffefdfb2e97
            fffcfffffcfffffefefffffffefffffffdfffffcff91d8fffdffffffede2fffffffffeffffd9e5fffffffdffd4f6fffffdff81140a4b
            e8fefcfee23e040d76fffdfefff2fdfffcffa6000001004dfffafe4700030000a6fffbfffaeefffbff54030502030ceaffe70a030105
            0353fffbffebc6fef9ff660008050215f2fef1140305080069fff9fec276fffaffd10b00000087fff9ff870000000cd6fefaff7317ed
            fdfcffcf5f4da1fffefefeff9d4d5fcdfffcfdeb15006cfffafdfffffffffefffffffefffffffffdfaff68000300aafffcfdfcfcfcff
            fffffffffcfcfcfdfcffa60003010205aafffdfffffffffffffffffffffffdffa704020100010100c0fffdfffefcfffffffcfefffcff
            bd0001010000000400aafffcfffffffffffffffffffbffa60104000000000300b0fffbffe6aefdfffcace9fffaffac00030000000004
            00a9fff7ff9800eaffe400a1fff7ffa5000400000000030056fdf9ff9903e7ffe103a1fff9fc5200030000
        ]] }
raw.sliders15 = { 15, 14, [[
            00000003a4fbc8210000000000000061837faff98dded07f838181808161ffffffffba0074ffffffffffffffff32504d85ffcbfeb04e
            463e4a4e4d320000000064b98508001b370000000000010100000000006bffffe4270200bbdad9daddddded8fd982de6ebd9bbd8f5f4
            f8f8f8f6f1ff8511defdf3d801100e0000000c107affffea37110300000058b4880a00001d3b02000000344e7bffcefabc4d51433e49
            4e4e32ffffffc90061ffffffffffffffffff6381a7fd8ed6d87f8281818180816100000099fbd02b0000000000000000
        ]] }
raw.sliders23 = { 23, 22, [[
            0303030304003fbee4d064000503030303030303030303000000000037f5ffffffff6d00000000000000000000005fb4b6b9b8e5ffc2
            509afff8b8b8b8b8b8b8b8b8b6b45ffffffffffffffe320001eaffffffffffffffffffffffffc1fffffffffffc750241f4ffffffffff
            ffffffffffffc106303336338bfffed0f1ffbe33363737373633333330060000000000029fffffffc51b000000000000000000000003
            060606070400375b4605000503619a8e3a000806060300000000000000000000000000b1fffffffd6100000000206063646464646667
            67666395fff7a5c2fff46b636120e5fffffffffffffffffffffffffd820006d5ffffffffe5f6fffffffffffffffffffffffffd730000
            cdfefffffff6358083848485878886848684aeffee86a8fffb8a83813500000000000000000000000002bcffffffff6e000000000307
            060800114f5b2a0006080306649a8f3f00080707030000000037dbfffff87d000000000000000000000000000631343ae1ffe6d3ffff
            67333534373737363333333006c1ffffffffe121059efdffffffffffffffffffffffffc1fffffffffdc4000062fdffffffffffffffff
            ffffffffff5fb4b6bdfff97b55daffd6b8b9b8b8b8b8b8b8b8b6b45f0000000098ffffffffe017000000000000000000000000030304
            040280d9e4ad2500040303030303030303030303
        ]] }
raw.users15 = { 15, 15, [[
            020034cce580000200000002005cd90109d7ffffff51000402020024f8ff0024fffaf6fb93030100050258fff70108d8ffffff4f000e
            1d000022fbff030124acc46e0063e1f4c125004bb800001623270032fffffeffc8030a250ea5f8ffff866efcf9fefcfe20c3ffa0fffb
            f8fc9e56fff8fafcf416ddfcfffffffffff92dd2ffffff7a4effff94a8a8a8a7ad470072904a0083aaa7000000000000325b5252535c
            1d00000403050511b1fffffffffffffc8a0300000300a3fffbfbfbfbfbfbfeff7400020022fdfcfefffffffffffdfdeb0003003efffd
            fffffffffffffffffe
        ]] }
raw.users23 = { 23, 23, [[
            0000020056cce8c74c00020000000000000001000e9ae200030054fffffffffb4700030000000000010206bdffff010107defffbfffa
            ffd10202000000000004005bfffafe020025fdfffefffefef519000201020100040096fcfbff010016f5fcfefffdfceb0d0204000000
            03040081fffaff000300a1fffafbfbff910000000f1b0300030127fbfffb00010212bbffffffb00b001aa1e8f3d76f00040057f0ff00
            00040000365635000016daffffffffff8f000400154c010000071f161209020197fff8fefefdfbff3b00051513000681dcf8fefdf384
            00e5fdfdfffffffbfe8d00b4f7fe06b3fffffffffcffa501f1fffefffffffbfe9f00ddfffe79fff9fdfefefbfebc00d7fdfcfffffffa
            ff7400ebfefdddfafafcfcfcfbfcf00563fffafbfcfafff5113bfdfafcffffffffffffffffff92009ffffffffff55009d6ffffff8ebb
            babbbbbbbbbababc280053a5b88d2b0060c3b9bbbb00000000000000000000000000000000000000000000000302020202020400055c
            a4c3cbcbcacbcac099490001030000000000020020c6ffffffffffffffffffffffa80a0100000000010212dafffafcfcfcfcfcfcfcfc
            fbfbffb00200000000030093fff9fffffffffffffffffffffffaff6600000001000fedfefefffffffffffffffffffffffdfdd3000000
            030037fffefffffffffffffffffffffffffffffc000000030037fefefffffffffffffffffffffffffffffa
        ]] }
raw.xmark15 = { 9, 9, [[
            f0c20900040009c2f0c3ffb2090009b2ffc309b3ffb71db7ffb3090008b4ffeaffb4080004000ee7ffe70e00040008b4ffeaffb40800
            09b3ffb71db7ffb309c3ffb2090009b2ffc3f0c20900040009c2f0
        ]] }
raw.xmark23 = { 14, 14, [[
            a9f783000401000001040083f7a9fffdff7e0004000004007efffdff83fff9ff7e000404007efff9ff83007efff8ff7c00007cfff8ff
            7e0004007ffff8ff7171fff8ff7e00040104007cfffcfffffcff7c0004010000050071fdfbfbfd71000500000000040071fdfbfbfd71
            000400000104007cfffcfffffcff7c00040104007ffff8ff7171fff8ff7f0004007efff8ff7c00007cfff8ff7e0084fff9ff7e000404
            007ffff9ff83fffdff7e0004000004007efffdffa9f783000401000001040083f7a9
        ]] }
setmetatable(ICON_ATLAS, {
__index = function(tbl, name)
local entry = raw[name]
if not entry then return nil end
local w, h, body = entry[1], entry[2], entry[3]
body = body:gsub("%s+", "")
local bytes = body:gsub("%x%x", function(pair)
return string.char(tonumber(pair, 16))
end)
local decoded = { w = w, h = h, data = bytes }
rawset(tbl, name, decoded)
return decoded
end,
})
end
local AssetService, HttpService
do
local ok, svc = pcall(function() return safeRef(game:GetService("AssetService")) end)
if ok then AssetService = svc end
local okH, hsvc = pcall(function() return safeRef(game:GetService("HttpService")) end)
if okH then HttpService = hsvc end
end
local function httpGetRaw(url)
local ok1, r1 = pcall(function() return game:HttpGet(url) end)
if ok1 and type(r1) == "string" and #r1 > 0 then return r1 end
local ok2, r2 = pcall(function() return game:HttpGet(url, true) end)
if ok2 and type(r2) == "string" and #r2 > 0 then return r2 end
local ok3, r3 = pcall(function() return game:HttpGetAsync(url) end)
if ok3 and type(r3) == "string" and #r3 > 0 then return r3 end
local reqFn = request or http_request or (type(http) == "table" and http.request) or (type(syn) == "table" and syn.request)
if type(reqFn) == "function" then
local ok4, res = pcall(reqFn, { Url = url, Method = "GET" })
if ok4 and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0 then
return res.Body
end
end
return nil
end
local LUCIDE_SHEET_BASE = "https://raw.githubusercontent.com/notpoiu/lucide-roblox-direct/d64d9e669ba2b9aad9491dbbf6a8443b3ffd173d/spritesheets/"
local LUCIDE_SHEETS = {
[1] = "rbxassetid://136111683851629",
[2] = "rbxassetid://135883070486325",
}
do
pcall(function()
if not (isfile and writefile and getcustomasset) then return end
for idx = 1, 2 do
local filePath = "latte_lucide_sheet_" .. tostring(idx) .. ".png"
if isfile(filePath) then
local okAsset, assetUrl = pcall(getcustomasset, filePath)
if okAsset and type(assetUrl) == "string" and assetUrl ~= "" then
LUCIDE_SHEETS[idx] = assetUrl
end
else
task.spawn(function()
pcall(function()
local raw = httpGetRaw(LUCIDE_SHEET_BASE .. tostring(idx) .. ".png")
if raw and raw:sub(1, 8) == "\137PNG\r\n\26\n" then
writefile(filePath, raw)
end
end)
end)
end
end
end)
end
local LUCIDE_ICONS = {
["coffee"]             = { 1, 24, 24, 300, 450 },
["crosshair"]          = { 1, 24, 24, 725, 75  },
["zap"]                = { 2, 24, 24, 400, 150 },
["eye"]                = { 1, 24, 24, 175, 675 },
["folder"]             = { 1, 24, 24, 800, 150 },
["settings"]           = { 1, 24, 24, 825, 675 },
["mouse"]              = { 1, 24, 24, 400, 800 },
["x"]                  = { 2, 24, 24, 450, 100 },
["keyboard"]           = { 1, 24, 24, 700, 350 },
["plus"]               = { 1, 24, 24, 500, 825 },
["check"]              = { 1, 24, 24, 175, 450 },
["shield"]             = { 1, 24, 24, 750, 775 },
["skull"]              = { 1, 24, 24, 875, 700 },
["sliders-horizontal"] = { 1, 24, 24, 800, 775 },
["users"]              = { 2, 24, 24, 325, 125 },
["lock"]               = { 1, 24, 24, 300, 800 },
["palette"]            = { 1, 24, 24, 425, 825 },
["pin"]                = { 1, 24, 24, 875, 450 },
["search"]             = { 1, 24, 24, 650, 825 },
["box"]                = { 1, 24, 24, 0,   500 },
["chevron-right"]      = { 1, 24, 24, 525, 125 },
["chevron-down"]       = { 1, 24, 24, 625, 25  },
["cat"]                = { 1, 24, 24, 225, 375 },
["info"]               = { 1, 24, 24, 150, 875 },
["biohazard"]          = { 1, 24, 24, 350, 100 },
["bomb"]               = { 1, 24, 24, 0,   450 },
["target"]             = { 2, 24, 24, 225, 0   },
["user"]               = { 2, 24, 24, 375, 75  },
["user-round"]         = { 2, 24, 24, 25,  400 },
["flame"]              = { 1, 24, 24, 850, 75  },
["swords"]             = { 2, 24, 24, 125, 25  },
}
local LUCIDE_MAP = {
cross23    = { "crosshair", 20 }, cross15    = { "crosshair", 14 },
bolt23     = { "zap", 20 },       bolt15     = { "zap", 14 },
eye23      = { "eye", 20 },       eye15      = { "eye", 14 },
folder23   = { "folder", 20 },    folder15   = { "folder", 14 },
gear23     = { "settings", 20 },  gear15     = { "settings", 14 },
mouse23    = { "mouse", 20 },     mouse15    = { "mouse", 14 },
xmark15    = { "x", 15 },         xmark23    = { "x", 20 },
kb_row     = { "keyboard", 16 },  kb_head    = { "keyboard", 16 },
keyboard15 = { "keyboard", 16 },  keyboard23 = { "keyboard", 20 },
plus15     = { "plus", 14 },      plus23     = { "plus", 20 },
check15    = { "check", 14 },     check23    = { "check", 20 },
chevron15  = { "chevron-right", 14 }, chevron23 = { "chevron-right", 18 },
shield23   = { "shield", 20 },    shield15   = { "shield", 14 },
skull23    = { "skull", 20 },     skull15    = { "skull", 14 },
sliders23  = { "sliders-horizontal", 20 }, sliders15 = { "sliders-horizontal", 14 },
users23    = { "users", 20 },     users15    = { "users", 14 },
lock23     = { "lock", 20 },      lock15     = { "lock", 14 },
palette23  = { "palette", 20 },   palette15  = { "palette", 14 },
pin23      = { "pin", 20 },       pin15      = { "pin", 14 },
search23   = { "search", 20 },    search15   = { "search", 14 },
cube23     = { "box", 20 },       cube15     = { "box", 14 },
info15     = { "info", 15 },      info20     = { "info", 20 },
}
local ICON_MODE = "runs"
local ICON_CONTENT_CACHE = {}
local buildIcon
do
local function maskToBuffer(mask)
local n = #mask
local b = buffer.create(n * 4)
local sbyte = string.byte
local wu32 = buffer.writeu32
local lshift = bit32.lshift
local bor = bit32.bor
for i = 1, n do
local a = sbyte(mask, i)
if a ~= 0 then
wu32(b, (i - 1) * 4, bor(0x00FFFFFF, lshift(a, 24)))
end
end
return b
end
local function probeEditableImage()
if not AssetService then return false, "AssetService missing" end
if not (buffer and buffer.create and buffer.fromstring) then
return false, "buffer library missing"
end
local ok, img = pcall(function()
return AssetService:CreateEditableImage({ Size = Vector2.new(4, 4) })
end)
if not ok or not img then return false, "CreateEditableImage missing" end
local testBuf = buffer.fromstring(string.rep("\255\255\255\255", 16))
local wrote = pcall(function()
img:WritePixelsBuffer(Vector2.zero, Vector2.new(4, 4), testBuf)
end)
if not wrote then
pcall(function() img:Destroy() end)
return false, "WritePixelsBuffer missing"
end
local contentOk = pcall(function()
if typeof(Content) ~= "table" and typeof(Content) ~= "userdata" then
error("no Content")
end
local c = Content.fromObject(img)
if not c then error("nil content") end
end)
pcall(function() img:Destroy() end)
if not contentOk then return false, "Content.fromObject missing" end
return true, "ok"
end
do
local ok = probeEditableImage()
if ok then
ICON_MODE = "image"
else
ICON_MODE = "runs"
end
end
local function runFrames(obj)
if obj and obj:IsA("Frame") then return iconFrames(obj) end
return nil
end
local function getCachedIconContent(name, entry)
local cached = ICON_CONTENT_CACHE[name]
if cached then return cached.content end
local w, h = entry.w, entry.h
local ok, img = pcall(function()
return AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
end)
if not ok or not img then return nil end
local wrote = pcall(function()
img:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), maskToBuffer(entry.data))
end)
if not wrote then
pcall(function() img:Destroy() end)
return nil
end
local content
local cok = pcall(function() content = Content.fromObject(img) end)
if not cok or not content then
pcall(function() img:Destroy() end)
return nil
end
ICON_CONTENT_CACHE[name] = { img = img, content = content }
return content
end
local function buildImageIcon(name, entry)
local content = getCachedIconContent(name, entry)
if not content then return nil end
local label = Instance.new("ImageLabel")
label.BackgroundTransparency = 1
label.BorderSizePixel = 0
label.Size = size2(entry.w, entry.h)
label.ImageContent = content
label.ImageColor3 = C.white
label.ResampleMode = Enum.ResamplerMode.Pixelated
label.ScaleType = Enum.ScaleType.Stretch
return label
end
local function buildRunIcon(entry, iconScale)
local s = iconScale or 1
local w, h = entry.w, entry.h
local holder = Instance.new("Frame")
holder.BackgroundTransparency = 1
holder.BorderSizePixel = 0
holder.Size = size2(w * s, h * s)
holder.ClipsDescendants = false
local parts = {}
for y = 0, h - 1 do
local x = 0
while x < w do
local byte = string.byte(entry.data, y * w + x + 1)
local q = math.floor(byte / 16 + 0.5)
if q <= 0 then
x = x + 1
else
local run = 1
while x + run < w do
local b2 = string.byte(entry.data, y * w + x + run + 1)
local q2 = math.floor(b2 / 16 + 0.5)
if q2 ~= q then break end
run = run + 1
end
parts[#parts + 1] = { x, y, run, q / 16 }
x = x + run
end
end
end
local frames = {}
for _, p in ipairs(parts) do
local f = Instance.new("Frame")
f.BorderSizePixel = 0
f.BackgroundColor3 = C.white
f.BackgroundTransparency = 1 - p[4]
f.Position = off(p[1] * s, p[2] * s)
f.Size = UDim2.new(0, math.max(1, S(p[3] * s)), 0, math.max(1, S(s)))
f.ZIndex = 1
f.Parent = holder
local m = metaOf(f)
m.rx = (p[1] + p[3] * 0.5) / math.max(w, 1)
m.ry = (p[2] + 0.5) / math.max(h, 1)
frames[#frames + 1] = f
end
metaOf(holder).frames = frames
return holder
end
buildIcon = function(name, parent, tint, alpha, sizeOverride)
local mapped = LUCIDE_MAP[name]
local lucideKey = mapped and mapped[1] or name
local lucideEntry = LUCIDE_ICONS[lucideKey]
if lucideEntry then
local pxSize = sizeOverride or (mapped and mapped[2]) or 20
local img = Instance.new("ImageLabel")
img.BackgroundTransparency = 1
img.BorderSizePixel = 0
img.Size = size2(pxSize, pxSize)
img.Image = LUCIDE_SHEETS[lucideEntry[1]] or LUCIDE_SHEETS[1]
img.ImageRectSize = Vector2.new(lucideEntry[2], lucideEntry[3])
img.ImageRectOffset = Vector2.new(lucideEntry[4], lucideEntry[5])
img.ImageColor3 = tint or C.icon
img.ImageTransparency = alpha or 0
img.ResampleMode = Enum.ResamplerMode.Default
img.ScaleType = Enum.ScaleType.Fit
img.Parent = parent
img.ZIndex = parent and (parent.ZIndex + 1) or 1
local handle = {
frame = img,
w = pxSize,
h = pxSize,
tint = tint or C.icon,
alpha = alpha or 0,
}
function handle.setTint(col, tr, animate)
handle.tint = col or handle.tint
if tr ~= nil then handle.alpha = tr end
if animate then
tween(img, { ImageColor3 = handle.tint, ImageTransparency = handle.alpha }, L.motionTab)
else
img.ImageColor3 = handle.tint
img.ImageTransparency = handle.alpha
end
end
function handle.setPosition(x, y)
img.Position = off(x, y)
end
function handle.setVisible(v)
img.Visible = v
end
function handle.destroy()
img:Destroy()
end
return handle
end
local entry = ICON_ATLAS[name]
if not entry then
warn("[latte.cc] no such icon: " .. tostring(name))
return nil
end
local obj = (ICON_MODE == "image" and buildImageIcon(name, entry)) or buildRunIcon(entry)
obj.Parent = parent
obj.BackgroundTransparency = 1
obj.BorderSizePixel = 0
obj.ZIndex = parent and (parent.ZIndex + 1) or 1
local handle = {
frame = obj,
w = entry.w,
h = entry.h,
tint = tint or C.white,
alpha = alpha or 0,
}
function handle.setTint(col, tr, animate)
handle.tint = col or handle.tint
if tr ~= nil then handle.alpha = tr end
if obj:IsA("ImageLabel") then
if animate then
tween(obj, { ImageColor3 = handle.tint, ImageTransparency = handle.alpha }, L.motionTab)
else
obj.ImageColor3 = handle.tint
obj.ImageTransparency = handle.alpha
end
else
local list = runFrames(obj)
if list then
local opacityMul = 1 - handle.alpha
for i = 1, #list do
local f = list[i]
f.BackgroundColor3 = handle.tint
local covAlpha = 1 - (metaOf(f).cov or 0)
f.BackgroundTransparency = clamp(1 - covAlpha * opacityMul, 0, 1)
end
end
end
end
function handle.setPosition(x, y)
obj.Position = off(x, y)
end
function handle.setVisible(v)
obj.Visible = v
end
function handle.destroy()
obj:Destroy()
end
local runs = runFrames(obj)
if runs then
for i = 1, #runs do
local f = runs[i]
metaOf(f).cov = f.BackgroundTransparency
end
end
handle.setTint(tint, alpha)
return handle
end
end
local function icon(name, parent, x, y, tint, alpha, sizeOverride)
local h = buildIcon(name, parent, tint or C.icon, alpha or 0, sizeOverride)
if h then h.setPosition(x, y) end
return h
end
local function paintLogo(holder)
local logoIcon = holder and metaOf(holder).logoIcon
if logoIcon then
logoIcon.setTint(C.accent, 0, true)
end
end
local function buildLogo(parent, x, y, scale)
local s = scale or 1
local pxSize = math.max(12, math.floor(21 * s + 0.5))
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(pxSize, pxSize),
ZIndex = (parent.ZIndex or 1) + 2,
}, parent)
local logoIcon = buildIcon("coffee", holder, C.accent, 0, pxSize)
if logoIcon then
logoIcon.setPosition(0, 0)
logoIcon.frame.ZIndex = holder.ZIndex + 1
end
metaOf(holder).logoIcon = logoIcon
return holder
end
local function shadow(parent, x, y, w, h, radius, profile, colour, strength, z)
strength = strength or 1
if strength <= 0.001 then return nil end
local col = colour or C.black
local n = #profile
local alphas = {}
local cumNext = 0
for i = n, 1, -1 do
local target = profile[i] * strength
local a = 1 - (1 - target) / math.max(1 - cumNext, 1e-6)
alphas[i] = clamp(a, 0, 1)
cumNext = target
end
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(w, h),
ZIndex = z or 1,
ClipsDescendants = false,
}, nil)
local rings = {}
for i = n, 1, -1 do
if alphas[i] > 0.001 then
local d = i
local ring = mk("Frame", {
BackgroundColor3 = col,
BackgroundTransparency = 1 - alphas[i],
BorderSizePixel = 0,
Position = off(-d, -d),
Size = UDim2.new(1, S(d) * 2, 1, S(d) * 2),
ZIndex = (z or 1),
}, nil)
corner(ring, radius + d - 0.5)
ring.Parent = holder
local m = metaOf(ring)
m.d = d
m.base = alphas[i]
rings[#rings + 1] = ring
end
end
metaOf(holder).rings = rings
if parent then holder.Parent = parent end
return holder
end
local function shadowRecolor(holder, col)
if not holder then return end
local m = meta[holder]
local rings = m and m.rings
if rings then
for i = 1, #rings do
rings[i].BackgroundColor3 = col
end
return
end
for _, ring in ipairs(holder:GetChildren()) do
if ring:IsA("Frame") then
ring.BackgroundColor3 = col
end
end
end
local function shadowResize(holder, w, h)
if not holder then return end
holder.Size = size2(w, h)
end
local ACCENT_GRAD_LOW = Color3.new(ACCENT_LOW_F, ACCENT_LOW_F, ACCENT_LOW_F)
local function accentFill(parent, x, y, w, h, radius, alpha, z)
local f = mk("Frame", {
BackgroundColor3 = C.accent,
BackgroundTransparency = 1 - (alpha or 1),
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(w, h),
ZIndex = z or 2,
}, parent)
corner(f, radius)
gradient(f, C.white, ACCENT_GRAD_LOW, 90)
return f
end
local function headShade(parent, x, y, w, z)
local f = mk("Frame", {
BackgroundColor3 = C.black,
BackgroundTransparency = 0,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(w, HEAD_SHADOW_ROWS),
ZIndex = z or 2,
}, parent)
local g = Instance.new("UIGradient")
g.Rotation = 90
g.Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0, 1 - HEAD_SHADOW_ALPHA),
NumberSequenceKeypoint.new(1, 1),
})
g.Parent = f
return f
end
local function fillRadialBuffer(bw, bh, maxAlpha)
local b = buffer.create(bw * bh * 4)
local cx, cy = bw * 0.5, bh * 0.5
local wu32 = buffer.writeu32
local lshift = bit32.lshift
local bor = bit32.bor
local mfloor = math.floor
for py_ = 0, bh - 1 do
local dy = (py_ + 0.5 - cy) / cy
local dy2 = dy * dy
local rowOff = py_ * bw
for px_ = 0, bw - 1 do
local dx = (px_ + 0.5 - cx) / cx
local r2 = dx * dx + dy2
if r2 < 1 then
local f = 1 - r2
local a = mfloor(f * f * f * maxAlpha + 0.5)
if a > 0 then
wu32(b, (rowOff + px_) * 4, bor(0x00FFFFFF, lshift(a, 24)))
end
end
end
end
return b
end
local function getHeadGlowContent()
local cached = ICON_CONTENT_CACHE["__head_radial_glow"]
if cached then return cached.content end
if not (ICON_MODE == "image" and AssetService and buffer and buffer.create) then
return nil
end
local bw, bh = 16, 12
local okImg, img = pcall(function()
return AssetService:CreateEditableImage({ Size = Vector2.new(bw, bh) })
end)
if not okImg or not img then return nil end
local b = fillRadialBuffer(bw, bh, 48)
local okW = pcall(function() img:WritePixelsBuffer(Vector2.zero, Vector2.new(bw, bh), b) end)
local okC, cObj = pcall(function() return Content.fromObject(img) end)
if okW and okC and cObj then
ICON_CONTENT_CACHE["__head_radial_glow"] = { img = img, content = cObj }
return cObj
end
pcall(function() img:Destroy() end)
return nil
end
local function headGlow(parent, w, h, radius, scale, z)
scale = scale or 1
local cx = HEAD_GLOW_CX * SCALE
local cy = HEAD_GLOW_CY * SCALE
local maxR = (#HEAD_GLOW * HEAD_GLOW_STEP) * SCALE * scale
local aspect = HEAD_GLOW_ASPECT
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = UDim2.new(0, 0, 0, 0),
Size = size2(w, h),
ZIndex = z or 6,
ClipsDescendants = false,
}, nil)
local clip = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ClipsDescendants = true,
ZIndex = z or 6,
}, nil)
corner(clip, radius)
local glowContent = getHeadGlowContent()
if glowContent then
local img = mk("ImageLabel", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.new(0, math.floor(cx), 0, math.floor(cy)),
Size = UDim2.new(0, math.floor(maxR * 2.2), 0, math.floor((maxR / aspect) * 2.2)),
ImageContent = glowContent,
ImageColor3 = C.accent,
ImageTransparency = 0,
ResampleMode = Enum.ResamplerMode.Default,
ScaleType = Enum.ScaleType.Stretch,
ZIndex = z or 6,
}, clip)
clip.Parent = holder
if parent then holder.Parent = parent end
metaOf(holder).glowImg = img
return holder
end
local rings = {}
local stops = { { 1.0, 0.03 }, { 0.72, 0.04 }, { 0.46, 0.045 }, { 0.24, 0.05 } }
for _, st in ipairs(stops) do
local rx = maxR * st[1]
local ry = (maxR / aspect) * st[1]
local f = mk("Frame", {
BackgroundColor3 = C.accent,
BackgroundTransparency = 1 - st[2],
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.new(0, math.floor(cx), 0, math.floor(cy)),
Size = UDim2.new(0, math.floor(rx * 2), 0, math.floor(ry * 2)),
ZIndex = z or 6,
}, nil)
cornerFull(f)
f.Parent = clip
rings[#rings + 1] = f
end
clip.Parent = holder
if parent then holder.Parent = parent end
metaOf(holder).glowRings = rings
return holder
end
local function headGlowRecolor(holder, col)
local m = holder and metaOf(holder)
if not m then return end
if m.glowImg then m.glowImg.ImageColor3 = col end
if m.glowRings then
for i = 1, #m.glowRings do
m.glowRings[i].BackgroundColor3 = col
end
end
end
local function label(parent, text, x, y, w, h, opts)
opts = opts or {}
local l = mk("TextLabel", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(w, h),
Text = text or "",
TextColor3 = opts.colour or opts.color or C.cream,
TextTransparency = opts.alpha or A.text,
TextXAlignment = opts.xAlign or Enum.TextXAlignment.Left,
TextYAlignment = opts.yAlign or Enum.TextYAlignment.Top,
TextTruncate = opts.truncate or Enum.TextTruncate.None,
RichText = false,
ZIndex = opts.z or 3,
}, parent)
local face = opts.title and FACE_TITLE or FACE_TEXT
local sizeRef = opts.size or (opts.title and L.fontTitle or L.fontText)
applyFont(l, face, opts.title and FONT_ENUM_TITLE or FONT_ENUM, fontPx(sizeRef), opts.title)
if opts.wrap then
l.TextWrapped = true
l.TextYAlignment = Enum.TextYAlignment.Top
end
return l
end
local function measure(text, sizeRef, isTitle)
text = tostring(text or "")
local sizePx_ = fontPx(sizeRef or L.fontText)
local key = tostring(sizePx_) .. "|" .. tostring(isTitle and 1 or 0) .. "|" .. text
local hit = widthCache[key]
if hit then return hit end
local width
local ok, w2 = pcall(function()
return TextService:GetTextSize(text, sizePx_, isTitle and FONT_ENUM_TITLE or FONT_ENUM, Vector2.new(4000, 400))
end)
if ok and w2 then width = w2.X end
width = width or (#text * sizePx_ * 0.52)
widthCache[key] = width
return width
end
local function updateLineSeg(f, x0, y0, x1, y1, thickness)
local dx, dy = x1 - x0, y1 - y0
local len = math.sqrt(dx * dx + dy * dy)
if len < 0.001 then
f.Visible = false
return
end
f.Visible = true
f.Position = off(x0 + dx * 0.5, y0 + dy * 0.5)
f.Size = UDim2.new(0, math.max(1, math.floor(len * SCALE + 0.5)), 0, math.max(1, math.floor((thickness or 1) * SCALE + 0.5)))
f.Rotation = math.deg(math.atan2(dy, dx))
end
local function lineSeg(parent, x0, y0, x1, y1, thickness, colour, opacity, z)
local dx, dy = x1 - x0, y1 - y0
local len = math.sqrt(dx * dx + dy * dy)
if len < 0.001 then return nil end
local ang = math.deg(math.atan2(dy, dx))
local f = mk("Frame", {
BackgroundColor3 = colour or C.white,
BackgroundTransparency = 1 - (opacity or 1),
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = off(x0 + dx * 0.5, y0 + dy * 0.5),
Size = UDim2.new(0, math.max(1, math.floor(len * SCALE + 0.5)), 0, math.max(1, math.floor((thickness or 1) * SCALE + 0.5))),
Rotation = ang,
ZIndex = z or 3,
}, parent)
return f
end
local function chevron(parent, tipX, tipY, halfH, colour, transparency, z)
local sz = math.max(12, math.floor((halfH or L.comboChevH) * 2.8 + 0.5))
local ch = buildIcon("chevron-right", parent, colour or C.cream, transparency ~= nil and transparency or A.iconOff, sz)
if ch then
ch.setPosition(tipX - sz * 0.65, tipY - sz * 0.5)
ch.frame.ZIndex = z or 4
return ch
end
local h = halfH or L.comboChevH
local c = colour or C.white
local op = 1 - (transparency ~= nil and transparency or A.iconOff)
local zz = z or 4
lineSeg(parent, tipX - h, tipY - h, tipX, tipY, 1, c, op, zz)
lineSeg(parent, tipX - h, tipY + h, tipX, tipY, 1, c, op, zz)
return nil
end
local function keyboardIcon(parent, x, y, colour, transparency, head, z)
local h = buildIcon(head and "kb_head" or "kb_row", parent, colour or C.cream, transparency or 0, 16)
if not h then return nil end
h.setPosition(x, y - 2.5)
h.frame.ZIndex = z or 4
return h.frame
end
local Widgets = {}
local function hitArea(parent, x, y, w, h, z)
return mk("TextButton", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AutoButtonColor = false,
Active = true,
Text = "",
Position = off(x, y),
Size = size2(w, h),
ZIndex = z or 20,
}, parent)
end
local function hoverBind(hit, enter, leave)
if isMobileOnly() then return end
hit.MouseEnter:Connect(enter)
hit.MouseLeave:Connect(leave)
end
local function menuRenderScale(menu)
if menu and menu.AbsoluteSize and menu.AbsoluteSize.X > 1 then
return menu.AbsoluteSize.X / L.menuW
end
return SCALE
end
local sharedKittenAssetCache = nil
local function resolveSharedKittenAsset(fileName)
if sharedKittenAssetCache ~= nil then
return sharedKittenAssetCache ~= "" and sharedKittenAssetCache or nil
end
if not (getcustomasset and isfile and writefile and readfile) then
sharedKittenAssetCache = ""
return nil
end
local dstPath = "latte_kitten.png"
if not safeIsFile(dstPath) then
local f = fileName or "kitten.png"
local png = nil
for _, p in ipairs({
"latte.cc/Core/assets/" .. f,
"Core/assets/" .. f,
"assets/" .. f,
f,
}) do
if safeIsFile(p) then
local okRd, data = pcall(readfile, p)
if okRd and type(data) == "string" and #data > 8 then
png = data
break
end
end
end
if not png then
local dl = httpGetRaw("https://raw.githubusercontent.com/kompozitors/lattecc/main/assets/" .. f)
if dl and dl:sub(1, 8) == "\137PNG\r\n\26\n" then
png = dl
end
end
if png then pcall(writefile, dstPath, png) end
end
if safeIsFile(dstPath) then
local okId, id = pcall(getcustomasset, dstPath)
if okId and type(id) == "string" and id ~= "" then
sharedKittenAssetCache = id
return id
end
end
sharedKittenAssetCache = ""
return nil
end
local function descHeight(text, widthRef, sizeRef)
if not text or text == "" then return 0 end
sizeRef = sizeRef or 11
local ok, bounds = pcall(function()
return TextService:GetTextSize(
tostring(text),
fontPx(sizeRef),
FONT_ENUM,
Vector2.new(math.max(1, S(widthRef)), 10000)
)
end)
if ok and bounds and bounds.Y > 0 then
return math.ceil(bounds.Y / SCALE) + 6
end
local charsPerLine = math.max(8, math.floor(widthRef / (sizeRef * 0.52)))
local lines = 1
local run = 0
for word in string.gmatch(text, "%S+") do
local wlen = #word + (run > 0 and 1 or 0)
if run + wlen > charsPerLine then
lines = lines + 1
run = #word
else
run = run + wlen
end
end
return lines * math.ceil(sizeRef * 1.30) + 2
end
local KEY_ABBREV = {
MouseButton1 = "M1", MouseButton2 = "M2", MouseButton3 = "M3",
RightControl = "RCTRL", LeftControl = "LCTRL",
RightShift   = "RSHIFT", LeftShift  = "LSHIFT",
RightAlt     = "RALT", LeftAlt     = "LALT",
RightSuper   = "RWIN", LeftSuper   = "LWIN",
Backspace    = "BACK", CapsLock    = "CAPS", Escape = "ESC",
Delete       = "DEL", Insert       = "INS",
PageUp       = "PGUP", PageDown     = "PGDN",
Return       = "ENTER", Space        = "SPACE", Tab = "TAB",
Unknown      = "–",
KeypadMultiply = "NUM*", KeypadDivide = "NUM/",
KeypadPlus   = "NUM+",  KeypadMinus  = "NUM-",
KeypadEnter  = "NENT",  KeypadPeriod = "NUM.",
KeypadOne = "N1", KeypadTwo = "N2", KeypadThree = "N3",
KeypadFour = "N4", KeypadFive = "N5", KeypadSix = "N6",
KeypadSeven = "N7", KeypadEight = "N8", KeypadNine = "N9",
KeypadZero = "N0",
}
local function prettyKeyName(v)
if v == nil or v == false or v == "" then return "–" end
local n = (typeof(v) == "EnumItem" and v.Name) or tostring(v)
if n:sub(1, 13) == "Enum.KeyCode." then
n = n:sub(14)
elseif n:sub(1, 19) == "Enum.UserInputType." then
n = n:sub(20)
end
if n == "" or n == "Unknown" or n == "NONE" or n == "None" or n == "-" or n == "–" then
return "–"
end
return KEY_ABBREV[n] or n
end
local function normalizeBoundName(v)
if v == nil or v == false or v == "" then return nil end
local n = (typeof(v) == "EnumItem" and v.Name) or tostring(v)
if n:sub(1, 13) == "Enum.KeyCode." then
n = n:sub(14)
elseif n:sub(1, 19) == "Enum.UserInputType." then
n = n:sub(20)
end
if n == "" or n == "Unknown" or n == "NONE" or n == "None" or n == "-" or n == "–" then return nil end
return n
end
function Widgets.Check(parent, x, y, text, value, onChange, width, ctx, keyCfg, lockCfg)
local rowH = L.checkSize
local w = width or 300
local swW, swH = 34, 18
local knobD = 14
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(w, rowH),
ZIndex = 4,
}, parent)
local lbl = label(holder, text, 0, 0, math.max(40, w - swW - 12), rowH, {
alpha = A.text,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 5,
})
local switchHost = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = off(w - swW * 0.5, rowH * 0.5),
Size = size2(swW, swH),
ZIndex = 4,
}, holder)
local checkScale = mk("UIScale", { Scale = 1 }, switchHost)
local glowHolder = shadow(switchHost, 0, 0, swW, swH, swH * 0.5, GLOW_ACCENT, C.accent, 0.85, 3)
local glowRings = {}
if glowHolder then
for _, ring in ipairs(glowHolder:GetChildren()) do
if ring:IsA("Frame") then
parkRing(ring)
glowRings[#glowRings + 1] = ring
end
end
end
local track = mk("Frame", {
BackgroundColor3 = C.switchOff,
BorderSizePixel = 0,
Size = size2(swW, swH),
ZIndex = 4,
}, switchHost)
cornerFull(track)
local trackStroke = stroke(track, C.border, 1, 0.30)
local knob = mk("Frame", {
BackgroundColor3 = C.white,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0, 0.5),
Position = UDim2.new(0, S(2), 0.5, 0),
Size = size2(knobD, knobD),
ZIndex = 6,
}, track)
cornerFull(knob)
stroke(knob, C.black, 1, 0.88)
local state = { value = value and true or false, hovered = false }
local locked = (lockCfg ~= nil and lockCfg.locked == true)
local function isLocked()
if locked then return true end
return lockCfg ~= nil and type(lockCfg.isLocked) == "function" and lockCfg.isLocked() == true
end
local lockIcon = nil
local lockPulseId = 0
local function ensureLockIcon()
if lockIcon then return lockIcon end
lockIcon = buildIcon("lock", knob, C.icon, 0.22, 9)
if lockIcon and lockIcon.frame then
lockIcon.frame.AnchorPoint = Vector2.new(0.5, 0.5)
lockIcon.frame.Position = UDim2.fromScale(0.5, 0.5)
lockIcon.frame.ZIndex = 7
pcall(function()
lockIcon.frame.Active = false
lockIcon.frame.Interactable = false
end)
lockIcon.setVisible(false)
end
return lockIcon
end
local toggleNow = nil
local keyState = nil
local getKeyFn, setKeyFn = nil, nil
if keyCfg ~= nil then
keyState = { value = normalizeBoundName(keyCfg.value), listening = false, justBoundAt = 0 }
local showInlineKey = not isMobileOnly()
local KEY_H = 18
local KEY_GAP = 8
local KEY_PAD = 7
local keyBg = mk("Frame", {
BackgroundColor3 = C.pill,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0, 0.5),
Position = UDim2.new(0, S(w - swW - KEY_GAP - 36), 0.5, 0),
Size = size2(36, KEY_H),
Visible = showInlineKey,
ZIndex = 9,
}, holder)
corner(keyBg, 5)
local keyStroke = stroke(keyBg, C.border, 1, 0.38)
local keyLbl = label(keyBg, "", 0, 0, 36, KEY_H, {
alpha = A.dim,
title = true,
size = 10.5,
xAlign = Enum.TextXAlignment.Center,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 10,
})
local keyHit = mk("TextButton", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AutoButtonColor = false,
Active = true,
Text = "",
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 11,
}, keyBg)
local function layoutInlineKey(animate)
if not showInlineKey then
lbl.Size = size2(math.max(40, w - swW - 12), rowH)
return
end
local txt = keyState.listening and "..." or prettyKeyName(keyState.value)
keyLbl.Text = txt
local tw = measure(txt, 10.5, true) / SCALE
local kw = clamp(math.floor(tw + KEY_PAD * 2 + 0.5), 28, 72)
local kx = w - swW - KEY_GAP - kw
local kPos = UDim2.new(0, S(kx), 0.5, 0)
local kSize = size2(kw, KEY_H)
lbl.Size = size2(math.max(40, kx - 10), rowH)
keyLbl.Size = kSize
if animate then
tween(keyBg, { Position = kPos, Size = kSize }, L.motionCheck, Enum.EasingStyle.Quint)
else
keyBg.Position = kPos
keyBg.Size = kSize
end
end
local function paintInlineKey(animate)
layoutInlineKey(animate)
local listen = keyState.listening
local bgCol = listen and C.panel or C.pill
local stCol = listen and C.accent or C.border
local stTr  = listen and 0.15 or 0.38
local txTr  = listen and A.textOn or A.dim
if animate then
tween(keyBg, { BackgroundColor3 = bgCol }, L.motionColour)
tween(keyStroke, { Color = stCol, Transparency = stTr }, L.motionColour)
tween(keyLbl, { TextTransparency = txTr }, L.motionColour)
else
keyBg.BackgroundColor3 = bgCol
keyStroke.Color = stCol
keyStroke.Transparency = stTr
keyLbl.TextTransparency = txTr
end
end
local keyConn = nil
local unbindInlineKey = nil
local function stopKeyListen(animate)
if keyState.listening then
keybindListeningCount = math.max(0, keybindListeningCount - 1)
end
if activeUnbindFn == unbindInlineKey then
activeUnbindFn = nil
end
keyState.listening = false
if keyConn then
pcall(keyConn.Disconnect, keyConn)
keyConn = nil
end
paintInlineKey(animate)
notifyHintState()
end
unbindInlineKey = function()
keyState.value = nil
playSfx("toggle_off")
stopKeyListen(true)
if ctx and ctx.notifyKeybinds then ctx.notifyKeybinds() end
if keyCfg.onChange then
local ok, err = pcall(keyCfg.onChange, nil)
if not ok then warn("[latte.cc] keybind: " .. tostring(err)) end
end
end
if ctx and ctx.registerCleanup then
ctx.registerCleanup(function() stopKeyListen(false) end)
end
registerFontListener(keyBg, function() layoutInlineKey(false) end)
keyHit.Activated:Connect(function()
playSfx("click")
if keyState.listening then
stopKeyListen(true)
return
end
keyState.listening = true
keybindListeningCount = keybindListeningCount + 1
activeUnbindFn = unbindInlineKey
paintInlineKey(true)
notifyHintState()
keyConn = UserInput.InputBegan:Connect(function(input, processed)
if not holder.Parent then
stopKeyListen(false)
return
end
local utype = input.UserInputType
if utype == Enum.UserInputType.MouseMovement
or utype == Enum.UserInputType.MouseWheel then
return
end
if utype == Enum.UserInputType.MouseButton1
or utype == Enum.UserInputType.Touch then
local pos = (utype == Enum.UserInputType.Touch) and input.Position or getMouseGuiPos()
if isPointInFrame(activeHintFrame, pos) then
unbindInlineKey()
return
end
local ap, as = keyBg.AbsolutePosition, keyBg.AbsoluteSize
local inside = pos.X >= ap.X and pos.X <= ap.X + as.X
and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y
if not inside then
stopKeyListen(true)
end
return
end
local kc = input.KeyCode
if kc == Enum.KeyCode.Escape then
stopKeyListen(true)
return
end
if kc == Enum.KeyCode.Backspace or kc == Enum.KeyCode.Delete then
unbindInlineKey()
return
end
local name = nil
if kc ~= Enum.KeyCode.Unknown then
if UserInput:GetFocusedTextBox() then return end
name = kc.Name
elseif utype == Enum.UserInputType.MouseButton2
or utype == Enum.UserInputType.MouseButton3 then
name = utype.Name
end
if not name or name == "Unknown" then return end
keyState.value = name
keyState.justBoundAt = os.clock()
playSfx("toggle_on")
stopKeyListen(true)
if ctx and ctx.notifyKeybinds then ctx.notifyKeybinds() end
if keyCfg.onChange then
local ok, err = pcall(keyCfg.onChange, name)
if not ok then warn("[latte.cc] keybind: " .. tostring(err)) end
end
end)
end)
local function triggerHotkey()
if not holder.Parent then return end
if keyState.listening then return end
if (os.clock() - (keyState.justBoundAt or 0)) < 0.15 then return end
if toggleNow then
toggleNow()
end
tween(keyStroke, { Color = C.accent, Transparency = 0.10 }, L.motionColour)
tween(keyLbl, { TextTransparency = A.textOn }, L.motionColour)
task.delay(0.18, function()
if keyStroke and keyStroke.Parent and not keyState.listening then
tween(keyStroke, { Color = C.border, Transparency = 0.38 }, L.motionColour)
tween(keyLbl, { TextTransparency = A.dim }, L.motionColour)
end
end)
end
if ctx and ctx.registerHotkey then
ctx.registerHotkey({
holder = holder,
getBoundName = function() return normalizeBoundName(keyState.value) end,
fire = triggerHotkey,
})
else
local hotkeyConn = UserInput.InputBegan:Connect(function(input)
if not holder.Parent then return end
if UserInput:GetFocusedTextBox() then return end
local targetName = normalizeBoundName(keyState.value)
if not targetName then return end
local matched = (input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode.Name == targetName)
or ((input.UserInputType == Enum.UserInputType.MouseButton2
or input.UserInputType == Enum.UserInputType.MouseButton3)
and input.UserInputType.Name == targetName)
if matched then triggerHotkey() end
end)
if ctx and ctx.trackConn then
ctx.trackConn(hotkeyConn)
elseif ctx and ctx.registerCleanup then
ctx.registerCleanup(function() pcall(hotkeyConn.Disconnect, hotkeyConn) end)
end
end
hoverBind(keyHit, function()
playSfx("hover")
if not keyState.listening then
tween(keyBg, { BackgroundColor3 = C.pillHot }, L.motionColour)
tween(keyStroke, { Color = C.accent, Transparency = 0.28 }, L.motionColour)
tween(keyLbl, { TextTransparency = A.textOn }, L.motionColour)
end
end, function()
if not keyState.listening then
tween(keyBg, { BackgroundColor3 = C.pill }, L.motionColour)
tween(keyStroke, { Color = C.border, Transparency = 0.38 }, L.motionColour)
tween(keyLbl, { TextTransparency = A.dim }, L.motionColour)
end
end)
paintInlineKey(false)
getKeyFn = function() return keyState.value end
setKeyFn = function(v)
keyState.value = v
paintInlineKey(true)
end
end
if ctx and ctx.trackAccent then
ctx.trackAccent(function(col)
if state.value and not isLocked() then
track.BackgroundColor3 = col
trackStroke.Color = col
end
shadowRecolor(glowHolder, col)
end)
end
local hit = hitArea(holder, 0, 0, w, rowH, 8)
local function paint(animate)
local lk = isLocked()
local on = state.value and not lk
local speed = L.motionCheck
local textAlpha = lk and A.dim or (on and A.textOn or (state.hovered and A.textHot or A.text))
local trackCol = lk and C.pill or (on and C.accent or (state.hovered and C.pillHot or C.switchOff))
local strokeCol = (not lk and on) and C.accent or C.border
local strokeTr = lk and 0.25 or (on and 0.15 or 0.30)
local knobPos = on and UDim2.new(0, S(swW - knobD - 2), 0.5, 0) or UDim2.new(0, S(2), 0.5, 0)
local knobTr = lk and 0.08 or 0
if lk then
local li = ensureLockIcon()
if li then
li.setVisible(true)
li.setTint(C.icon, 0.22, false)
end
if animate then
tween(checkScale, { Scale = 1 }, speed, Enum.EasingStyle.Quad)
else
checkScale.Scale = 1
end
elseif lockIcon then
lockIcon.setVisible(false)
end
if animate then
tween(track, { BackgroundColor3 = trackCol }, speed)
tween(trackStroke, { Color = strokeCol, Transparency = strokeTr }, speed)
tween(knob, { Position = knobPos, BackgroundTransparency = knobTr }, speed, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
tween(lbl, { TextTransparency = textAlpha }, L.motionColour)
if glowHolder then
glowHolder.Visible = true
for i = 1, #glowRings do
local ring = glowRings[i]
tween(ring, { BackgroundTransparency = on and (1 - ringBase(ring)) or 1 }, speed)
end
end
else
track.BackgroundColor3 = trackCol
trackStroke.Color = strokeCol
trackStroke.Transparency = strokeTr
knob.Position = knobPos
knob.BackgroundTransparency = knobTr
lbl.TextTransparency = textAlpha
if glowHolder then
glowHolder.Visible = on
for i = 1, #glowRings do
showRing(glowRings[i], on)
end
end
end
end
paint(false)
local changeListeners = {}
local function notifyState(v)
for i = 1, #changeListeners do
pcall(changeListeners[i], v)
end
end
toggleNow = function()
if isLocked() then
local li = ensureLockIcon()
if li then
lockPulseId += 1
local stamp = lockPulseId
li.setTint(C.red, 0.14, true)
task.delay(0.24, function()
if lockPulseId == stamp and li.frame and li.frame.Parent then
li.setTint(C.icon, 0.22, true)
end
end)
end
if lockCfg and type(lockCfg.onBlocked) == "function" then
pcall(lockCfg.onBlocked)
end
return
end
state.value = not state.value
playSfx(state.value and "toggle_on" or "toggle_off")
paint(true)
notifyState(state.value)
if onChange then
local ok, err = pcall(onChange, state.value)
if not ok then warn("[latte.cc] toggle: " .. tostring(err)) end
end
end
hit.Activated:Connect(toggleNow)
hoverBind(hit, function()
state.hovered = true
if isLocked() then return end
playSfx("hover")
if not state.value then
tween(track, { BackgroundColor3 = C.pillHot }, L.motionColour)
end
tween(checkScale, { Scale = 1.04 }, L.motionCheck, Enum.EasingStyle.Quad)
tween(lbl, { TextTransparency = state.value and A.textOn or A.textHot }, L.motionColour)
end, function()
state.hovered = false
if isLocked() then return end
if not state.value then
tween(track, { BackgroundColor3 = C.switchOff }, L.motionColour)
end
tween(checkScale, { Scale = 1 }, L.motionCheck, Enum.EasingStyle.Quad)
tween(lbl, { TextTransparency = state.value and A.textOn or A.text }, L.motionColour)
end)
return {
frame = holder,
height = rowH,
set = function(v)
local nv = v and true or false
local changed = (nv ~= state.value)
state.value = nv
paint(false)
if changed then notifyState(nv) end
end,
get = function() return state.value end,
getKey = getKeyFn,
setKey = setKeyFn,
subscribe = function(fn)
if type(fn) == "function" then
changeListeners[#changeListeners + 1] = fn
end
end,
setLocked = function(v)
local nv = v and true or false
if nv == locked then return end
locked = nv
if lockCfg then lockCfg.locked = locked end
paint(true)
end,
isLocked = isLocked,
}
end
function Widgets.Slider(parent, x, y, width, text, value, minV, maxV, step, onChange, format, ctx)
minV = tonumber(minV) or 0
maxV = tonumber(maxV) or 100
if maxV < minV then minV, maxV = maxV, minV end
local labelH = 18
local trackY = L.rowSliderTrack
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(width, trackY + L.sliderH),
ZIndex = 4,
}, parent)
local lbl = label(holder, text, 0, 0, math.max(40, width - 90), labelH, {
alpha = A.text,
truncate = Enum.TextTruncate.AtEnd,
z = 5,
})
local function snapValue(v)
v = clamp(tonumber(v) or minV, minV, maxV)
if step and step > 0 then
v = minV + math.floor((v - minV) / step + 0.5) * step
local inv = 1 / step
local invRound = math.floor(inv + 0.5)
if invRound > 0 and math.abs(inv - invRound) < 1e-6 then
v = math.floor(v * invRound + 0.5) / invRound
end
end
return clamp(v, minV, maxV)
end
local state = { value = snapValue(value) }
local fmt = format or (step and step < 1 and "%.1f" or "%.0f")
local function formatted()
local ok, out = pcall(string.format, fmt, state.value)
return ok and out or tostring(state.value)
end
local valueLabel = label(holder, formatted(), width - 88, L.sliderValueDy, 88, labelH, {
alpha = A.dim,
size = 13,
xAlign = Enum.TextXAlignment.Right,
z = 5,
})
local trackW = width
shadow(holder, 0, trackY, trackW, L.sliderH, L.sliderRound, SHADOW_FIELD, C.black, 1, 3)
local track = mk("Frame", {
BackgroundColor3 = C.field,
BorderSizePixel = 0,
Position = off(0, trackY),
Size = size2(trackW, L.sliderH),
ZIndex = 4,
}, holder)
corner(track, L.sliderRound)
stroke(track, C.border, 1, 0.5)
local function pct()
if maxV <= minV then return 0 end
return clamp((state.value - minV) / (maxV - minV), 0, 1)
end
local fillW = trackW * pct()
local glowHolder = shadow(holder, 0, trackY, math.max(fillW, L.sliderH), L.sliderH, L.sliderRound, GLOW_SLIDER, C.accent, 1, 4)
local fill = accentFill(holder, 0, trackY, math.max(fillW, L.sliderH), L.sliderH, L.sliderRound, 1, 5)
local thumbD = 12
local thumbR = thumbD * 0.5 + 1
local thumb = mk("Frame", {
BackgroundColor3 = C.panel,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = off(clamp(fillW, thumbR, trackW - thumbR), trackY + L.sliderH * 0.5),
Size = size2(thumbD, thumbD),
ZIndex = 7,
}, holder)
cornerFull(thumb)
local thumbStroke = stroke(thumb, C.accent, 2, 0)
local thumbScale = mk("UIScale", { Scale = 1 }, thumb)
if ctx and ctx.trackAccent then
ctx.trackAccent(function(col)
fill.BackgroundColor3 = col
thumbStroke.Color = col
shadowRecolor(glowHolder, col)
end)
end
local function renderWidth(w)
fill.Size = size2(w, L.sliderH)
thumb.Position = off(clamp(w, thumbR, trackW - thumbR), trackY + L.sliderH * 0.5)
if glowHolder then
glowHolder.Size = size2(w, L.sliderH)
shadowResize(glowHolder, w, L.sliderH)
end
end
local fillSpring = createFloatSpring(math.max(fillW, L.sliderH), L.motionFill, renderWidth, holder)
if ctx and ctx.registerCleanup then
ctx.registerCleanup(fillSpring.stop)
end
local function applyWidth(animate)
local w = math.max(trackW * pct(), L.sliderH)
fillSpring.set(w, animate)
end
local hitPad = isTouchEnabled() and 12 or L.sliderHit
local hit = hitArea(holder, 0, trackY - hitPad, trackW, L.sliderH + hitPad * 2, 9)
local dragging = false
local activeTouch = nil
local lockedScroller = nil
local prevScrollEnabled = true
local dragConnChanged = nil
local dragConnEnded = nil
local hovered = false
local function stopDrag()
dragging = false
activeTouch = nil
if dragConnChanged then
pcall(dragConnChanged.Disconnect, dragConnChanged)
dragConnChanged = nil
end
if dragConnEnded then
pcall(dragConnEnded.Disconnect, dragConnEnded)
dragConnEnded = nil
end
if lockedScroller and lockedScroller.Parent then
lockedScroller.ScrollingEnabled = prevScrollEnabled
end
lockedScroller = nil
end
if ctx and ctx.registerCleanup then
ctx.registerCleanup(stopDrag)
end
local function valueFromInputX(ix)
local rel = (ix - holder.AbsolutePosition.X) / math.max(holder.AbsoluteSize.X, 1)
local v = minV + (maxV - minV) * clamp(rel, 0, 1)
return snapValue(v)
end
local function commit(v, fire, animate)
v = snapValue(v)
local changed = (v ~= state.value)
state.value = v
valueLabel.Text = formatted()
applyWidth(animate)
if fire and changed then
playSfx("slider")
if onChange then
local ok, err = pcall(onChange, v)
if not ok then warn("[latte.cc] slider: " .. tostring(err)) end
end
end
end
local function fromInput(input)
local ix
if input.UserInputType == Enum.UserInputType.Touch then
ix = input.Position.X
else
ix = getMouseGuiPos().X
end
commit(valueFromInputX(ix), true, true)
end
hit.InputBegan:Connect(function(input)
local utype = input.UserInputType
if utype ~= Enum.UserInputType.MouseButton1
and utype ~= Enum.UserInputType.Touch then
return
end
stopDrag()
dragging = true
if utype == Enum.UserInputType.Touch then
activeTouch = input
local sc = findAncestorScroller(holder)
if sc then
lockedScroller = sc
prevScrollEnabled = sc.ScrollingEnabled
sc.ScrollingEnabled = false
end
end
tween(thumbScale, { Scale = 1.24 }, L.motionCheck, Enum.EasingStyle.Back)
fromInput(input)
dragConnChanged = UserInput.InputChanged:Connect( function(inp)
if not dragging then stopDrag() return end
if not holder.Parent then stopDrag() return end
local ut = inp.UserInputType
if activeTouch then
if ut == Enum.UserInputType.Touch and inp == activeTouch then
fromInput(inp)
end
elseif ut == Enum.UserInputType.MouseMovement then
fromInput(inp)
end
end)
dragConnEnded = UserInput.InputEnded:Connect(function(inp)
if not dragging then stopDrag() return end
local ut = inp.UserInputType
if activeTouch then
if ut ~= Enum.UserInputType.Touch or inp ~= activeTouch then return end
elseif ut ~= Enum.UserInputType.MouseButton1 then
return
end
stopDrag()
tween(thumbScale, { Scale = hovered and 1.12 or 1 }, L.motionCheck, Enum.EasingStyle.Quad)
end)
end)
hoverBind(hit, function()
hovered = true
tween(lbl, { TextTransparency = A.textOn }, L.motionColour)
tween(valueLabel, { TextTransparency = A.textHot }, L.motionColour)
tween(track, { BackgroundColor3 = C.fieldHot }, L.motionColour)
if not dragging then
tween(thumbScale, { Scale = 1.12 }, L.motionCheck, Enum.EasingStyle.Back)
end
end, function()
hovered = false
tween(lbl, { TextTransparency = A.text }, L.motionColour)
tween(valueLabel, { TextTransparency = A.dim }, L.motionColour)
tween(track, { BackgroundColor3 = C.field }, L.motionColour)
if not dragging then
tween(thumbScale, { Scale = 1 }, L.motionCheck, Enum.EasingStyle.Quad)
end
end)
applyWidth(false)
return {
frame = holder,
height = trackY + L.sliderH,
set = function(v)
commit(tonumber(v) or minV, false, true)
end,
get = function() return state.value end,
}
end
local function buildComboBox(parent, x, boxY, width, previewText, isMulti, onClick, hoverOut)
local box = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, boxY),
Size = size2(width, L.comboH),
ZIndex = 4,
}, parent)
shadow(box, 0, 0, width, L.comboH, L.comboRound, SHADOW_FIELD, C.black, 1, 3)
local bg = mk("Frame", {
BackgroundColor3 = C.field,
BorderSizePixel = 0,
Position = off(0, 0),
Size = size2(width, L.comboH),
ZIndex = 4,
}, box)
corner(bg, L.comboRound)
local bgStroke = stroke(bg, C.border, 1, 0.45)
local inset = isMulti and L.comboTextMulti or L.comboTextSingle
local text = label(box, previewText, inset, 0, width - inset - 26, L.comboH, {
alpha = A.text,
yAlign = Enum.TextYAlignment.Center,
z = 5,
truncate = Enum.TextTruncate.AtEnd,
})
local chevX = width - L.comboChevDx
local chev = chevron(box, chevX, L.comboChevDy, L.comboChevH, C.icon, A.iconOff, 5)
local hit = hitArea(box, 0, 0, width, L.comboH, 8)
hit.Activated:Connect(function()
playSfx("click")
if onClick then onClick() end
end)
hoverBind(hit, function()
playSfx("hover")
tween(bg, { BackgroundColor3 = C.fieldHot }, L.motionColour)
tween(bgStroke, { Color = C.accent, Transparency = 0.25 }, L.motionColour)
tween(text, { TextTransparency = A.textOn }, L.motionColour)
if chev then chev.setTint(C.icon, A.iconHot, true) end
end, function()
tween(bg, { BackgroundColor3 = C.field }, L.motionColour)
tween(bgStroke, { Color = C.border, Transparency = 0.45 }, L.motionColour)
tween(text, { TextTransparency = A.text }, L.motionColour)
if chev then chev.setTint(C.icon, A.iconOff, true) end
if hoverOut then hoverOut() end
end)
return { frame = box, text = text, bg = bg, hit = hit }
end
local POPUP_MAX_H = 168
local function buildPopup(menu, x, y, width, rowCount, render, heightOverride, triggerFrame)
local contentH = rowCount * L.comboRowH
local rawH = heightOverride or (contentH + 2)
local scrollable = (not heightOverride) and (rawH > POPUP_MAX_H)
local h = scrollable and POPUP_MAX_H or rawH
x = clamp(x, 4, L.menuW - width - 4)
if y + h > L.menuH - 4 then
if triggerFrame then
local rScale = menuRenderScale(menu)
local aboveY = (triggerFrame.AbsolutePosition.Y - menu.AbsolutePosition.Y) / rScale - h - L.comboPopupGap
if aboveY >= L.menuHead + 4 then
y = aboveY
else
y = math.max(L.menuHead + 4, L.menuH - h - 4)
end
else
y = math.max(L.menuHead + 4, L.menuH - h - 4)
end
end
local targetPos = off(x + width * 0.5, y + h * 0.5)
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = targetPos,
Size = size2(width, h),
ZIndex = 400,
}, menu)
local popScale = mk("UIScale", { Scale = 1 }, holder)
shadow(holder, 0, 0, width, h, L.comboPopupRound, SHADOW_SMALL, C.black, 1, 399)
local bg = mk("Frame", {
BackgroundColor3 = C.popupBg,
BorderSizePixel = 0,
Active = true,
Position = off(0, 0),
Size = size2(width, h),
ZIndex = 400,
}, holder)
corner(bg, L.comboPopupRound)
stroke(bg, C.border, 1, 0.35)
local list
if scrollable then
list = mk("ScrollingFrame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(0, 1),
Size = size2(width, h - 2),
CanvasSize = UDim2.new(0, 0, 0, S(contentH)),
ScrollBarThickness = math.max(2, S(isTouchEnabled() and 5 or 3)),
ScrollBarImageColor3 = C.icon,
ScrollBarImageTransparency = 0.65,
ScrollingDirection = Enum.ScrollingDirection.Y,
ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
ClipsDescendants = true,
ZIndex = 401,
}, holder)
else
list = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(0, 1),
Size = size2(width, h - 2),
ClipsDescendants = true,
ZIndex = 401,
}, holder)
end
local popupConns = {}
local closed = false
local popup = {
holder = holder,
list = list,
trigger = triggerFrame,
}
function popup.trackConn(c)
if c then popupConns[#popupConns + 1] = c end
return c
end
function popup.close(immediate)
if closed then return end
closed = true
for i = 1, #popupConns do
pcall(function() popupConns[i]:Disconnect() end)
end
popupConns = {}
if not (holder and holder.Parent) then return end
if immediate or not animationsEnabled then
holder:Destroy()
return
end
tweenTimed(holder, { Position = off(x + width * 0.5, y + h * 0.5 - 5) }, 0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
task.delay(0.11, function()
if holder and holder.Parent then holder:Destroy() end
end)
end
render(list, width, popup)
if animationsEnabled then
popScale.Scale = 1
holder.Position = off(x + width * 0.5, y + h * 0.5 - 7)
tweenTimed(holder, { Position = targetPos }, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
end
return popup
end
function Widgets.Dropdown(parent, menu, x, y, width, text, values, value, onChange, ctx)
values = values or {}
local labelH = 18
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(width, L.rowComboBox + L.comboH),
ZIndex = 4,
}, parent)
label(holder, text, 0, 0, width, labelH, { alpha = A.text, z = 5 })
local state = { value = value ~= nil and value or values[1] }
local localPopup = nil
local function closeSelf()
if ctx and ctx.popupMgr then
ctx.popupMgr.closeIf(holder)
elseif localPopup then
localPopup.close()
localPopup = nil
end
end
local box
box = buildComboBox(holder, 0, L.rowComboBox, width, tostring(state.value or ""), false, function()
if #values == 0 then return end
local function openNew()
local rScale = menuRenderScale(menu)
local absolute = box.frame.AbsolutePosition
local relX = (absolute.X - menu.AbsolutePosition.X) / rScale
local relY = (absolute.Y - menu.AbsolutePosition.Y + box.frame.AbsoluteSize.Y) / rScale + L.comboPopupGap
return buildPopup(menu, relX, relY, width, #values, function(list, w)
for i, item in ipairs(values) do
local rowY = (i - 1) * L.comboRowH
local row = mk("TextButton", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AutoButtonColor = false,
Text = "",
Position = off(0, rowY),
Size = size2(w, L.comboRowH),
ZIndex = 402,
}, list)
local rowBg = mk("Frame", {
BackgroundColor3 = C.popupRow,
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 401,
}, row)
local selected = (item == state.value)
local rowLabel = label(row, tostring(item), 8, 3, w - 16, 18, {
alpha = selected and A.textOn or A.text,
truncate = Enum.TextTruncate.AtEnd,
z = 403,
})
hoverBind(row, function()
tween(rowBg, { BackgroundTransparency = 0 }, L.motionColour)
tween(rowLabel, { TextTransparency = A.textOn }, L.motionColour)
end, function()
tween(rowBg, { BackgroundTransparency = 1 }, L.motionColour)
tween(rowLabel, { TextTransparency = selected and A.textOn or A.text }, L.motionColour)
end)
row.Activated:Connect(function()
playSfx("click")
state.value = item
box.text.Text = tostring(item)
closeSelf()
if onChange then
local ok, err = pcall(onChange, item)
if not ok then warn("[latte.cc] dropdown: " .. tostring(err)) end
end
end)
end
end, nil, box.frame)
end
if ctx and ctx.popupMgr then
ctx.popupMgr.toggle(holder, openNew)
else
if localPopup then
localPopup.close()
localPopup = nil
else
localPopup = openNew()
end
end
end)
return {
frame = holder,
height = L.rowComboBox + L.comboH,
set = function(v)
state.value = v
box.text.Text = tostring(v ~= nil and v or "")
end,
setValues = function(newVals, selectedVal)
closeSelf()
values = type(newVals) == "table" and newVals or {}
if selectedVal ~= nil then
state.value = selectedVal
elseif #values > 0 then
local found = false
for i = 1, #values do
if values[i] == state.value then found = true break end
end
if not found then state.value = values[1] end
else
state.value = nil
end
box.text.Text = tostring(state.value ~= nil and state.value or "")
end,
get = function() return state.value end,
}
end
function Widgets.Keybind(parent, x, y, width, text, value, onChange, ctx)
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(width, L.rowKeybind - 6),
ZIndex = 4,
}, parent)
local state = { value = value, listening = false }
local PAD, MAXP = 8, 96
local PILL_Y, PILL_H = -2, 21
local ICON_W, ICON_H, ICON_GAP = 16, 11, 7
local lbl = label(holder, text, 0, -1, width - 90, 18, {
alpha = A.text,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 5,
})
local keyBg = mk("Frame", {
BackgroundColor3 = C.field,
BorderSizePixel = 0,
Position = off(width - 40, PILL_Y),
Size = size2(34, PILL_H),
ZIndex = 4,
}, holder)
corner(keyBg, L.comboRound)
stroke(keyBg, C.border, 1, 0.45)
local keyText = label(holder, "", width - 40, PILL_Y, 34, PILL_H, {
alpha = A.dim,
xAlign = Enum.TextXAlignment.Center,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 5,
})
local kbHolder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(width - 74, 2),
Size = size2(ICON_W, ICON_H),
ZIndex = 5,
}, holder)
keyboardIcon(kbHolder, 0, 0, C.icon, A.iconOff, false, 5)
local function pretty(k)
if k == nil or k == "" then return "NONE" end
local n
if typeof(k) == "EnumItem" then
n = k.Name
else
n = tostring(k)
n = n:match("([%w_]+)$") or n
end
return KEY_ABBREV[n] or n
end
local function layout(animate)
local txt = state.listening and "..." or pretty(state.value)
keyText.Text = txt
local tw = measure(txt, L.fontText, false) / SCALE
local pillW = math.min(math.max(34, tw + PAD * 2), MAXP)
pillW = math.min(pillW, math.max(34, width - ICON_W - ICON_GAP - 40))
local pillPos = off(width - pillW, PILL_Y)
local pillSize = size2(pillW, PILL_H)
local kbPos = off(width - pillW - ICON_GAP - ICON_W, PILL_Y + (PILL_H - ICON_H) / 2)
local lblSize = size2(math.max(24, width - pillW - ICON_GAP - ICON_W - 8), 18)
if animate then
tween(keyBg, { Position = pillPos, Size = pillSize }, L.motionCheck, Enum.EasingStyle.Quint)
tween(keyText, { Position = pillPos, Size = pillSize }, L.motionCheck, Enum.EasingStyle.Quint)
tween(kbHolder, { Position = kbPos }, L.motionCheck, Enum.EasingStyle.Quint)
lbl.Size = lblSize
else
keyBg.Position = pillPos
keyBg.Size = pillSize
keyText.Position = pillPos
keyText.Size = pillSize
kbHolder.Position = kbPos
lbl.Size = lblSize
end
end
local function paint(animate)
layout(animate)
local targetAlpha = state.listening and A.textOn or A.dim
local targetBg = state.listening and C.pill or C.field
if animate then
tween(keyText, { TextTransparency = targetAlpha }, L.motionColour)
tween(keyBg, { BackgroundColor3 = targetBg }, L.motionColour)
else
keyText.TextTransparency = targetAlpha
keyBg.BackgroundColor3 = targetBg
end
end
local listener = nil
local unbindRowKey = nil
local function stopListening(animate)
if state.listening then
keybindListeningCount = math.max(0, keybindListeningCount - 1)
end
if activeUnbindFn == unbindRowKey then
activeUnbindFn = nil
end
state.listening = false
if listener then
pcall(listener.Disconnect, listener)
listener = nil
end
paint(animate)
notifyHintState()
end
unbindRowKey = function()
state.value = nil
playSfx("toggle_off")
stopListening(true)
if onChange then
local ok, err = pcall(onChange, nil)
if not ok then warn("[latte.cc] keybind: " .. tostring(err)) end
end
end
if ctx and ctx.registerCleanup then
ctx.registerCleanup(function() stopListening(false) end)
end
registerFontListener(holder, function() layout(false) end)
local hit = hitArea(holder, 0, 0, width, L.rowKeybind - 6, 8)
hit.Activated:Connect(function()
playSfx("click")
if state.listening then
stopListening(true)
return
end
state.listening = true
keybindListeningCount = keybindListeningCount + 1
activeUnbindFn = unbindRowKey
paint(true)
notifyHintState()
listener = UserInput.InputBegan:Connect(function(input, processed)
if not holder.Parent then
stopListening(false)
return
end
local utype = input.UserInputType
if utype == Enum.UserInputType.MouseMovement
or utype == Enum.UserInputType.MouseWheel then
return
end
if utype == Enum.UserInputType.MouseButton1
or utype == Enum.UserInputType.Touch then
local pos = (utype == Enum.UserInputType.Touch) and input.Position or getMouseGuiPos()
if isPointInFrame(activeHintFrame, pos) then
unbindRowKey()
return
end
local ap, as = hit.AbsolutePosition, hit.AbsoluteSize
local inside = pos.X >= ap.X and pos.X <= ap.X + as.X
and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y
if not inside then
stopListening(true)
end
return
end
local kind = input.KeyCode
if kind == Enum.KeyCode.Escape then
stopListening(true)
return
end
if kind == Enum.KeyCode.Backspace or kind == Enum.KeyCode.Delete then
unbindRowKey()
return
end
local name = nil
if kind ~= Enum.KeyCode.Unknown then
if UserInput:GetFocusedTextBox() then return end
name = kind.Name
elseif utype == Enum.UserInputType.MouseButton2
or utype == Enum.UserInputType.MouseButton3 then
name = utype.Name
end
if not name or name == "Unknown" then return end
state.value = name
stopListening(true)
if onChange then
local ok, err = pcall(onChange, name)
if not ok then warn("[latte.cc] keybind: " .. tostring(err)) end
end
end)
end)
hoverBind(hit, function()
tween(lbl, { TextTransparency = A.textOn }, L.motionColour)
tween(keyBg, { BackgroundColor3 = state.listening and C.pillHot or C.fieldHot }, L.motionColour)
end, function()
tween(lbl, { TextTransparency = A.text }, L.motionColour)
tween(keyBg, { BackgroundColor3 = state.listening and C.pill or C.field }, L.motionColour)
end)
paint(false)
return {
frame = holder,
height = L.rowKeybind - 6,
set = function(v)
state.value = v
paint(true)
end,
get = function() return state.value end,
}
end
function Widgets.MultiDropdown(parent, menu, x, y, width, text, values, selected, onChange, ctx)
values = values or {}
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(width, L.rowComboBox + L.comboH),
ZIndex = 4,
}, parent)
label(holder, text, 0, 0, width, 18, { alpha = A.text, z = 5 })
local state = {}
local function applyMap(src)
for _, v in ipairs(values) do
state[v] = false
end
if type(src) == "table" then
for k, v in pairs(src) do
if type(k) == "number" then
state[v] = true
elseif state[k] ~= nil then
state[k] = v and true or false
end
end
end
end
applyMap(selected)
local function preview()
local parts = {}
for _, v in ipairs(values) do
if state[v] then parts[#parts + 1] = tostring(v) end
end
if #parts == 0 then return localizedNone() end
return table.concat(parts, ", ")
end
local localPopup = nil
local box
box = buildComboBox(holder, 0, L.rowComboBox, width, preview(), true, function()
if #values == 0 then return end
local function openNew()
local rScale = menuRenderScale(menu)
local absolute = box.frame.AbsolutePosition
local relX = (absolute.X - menu.AbsolutePosition.X) / rScale
local relY = (absolute.Y - menu.AbsolutePosition.Y + box.frame.AbsoluteSize.Y) / rScale + L.comboPopupGap
return buildPopup(menu, relX, relY, width, #values, function(list, w)
for i, item in ipairs(values) do
local rowY = (i - 1) * L.comboRowH
local row = mk("TextButton", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AutoButtonColor = false,
Text = "",
Position = off(0, rowY),
Size = size2(w, L.comboRowH),
ZIndex = 402,
}, list)
local rowBg = mk("Frame", {
BackgroundColor3 = C.popupRow,
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 401,
}, row)
local mark = mk("Frame", {
BackgroundColor3 = state[item] and C.accent or C.field,
BorderSizePixel = 0,
Position = off(6, 7),
Size = size2(11, 11),
ZIndex = 402,
}, row)
corner(mark, 2.7)
local rowLabel = label(row, tostring(item), 24, 3, w - 32, 18, {
alpha = state[item] and A.textOn or A.text,
truncate = Enum.TextTruncate.AtEnd,
z = 403,
})
hoverBind(row, function()
tween(rowBg, { BackgroundTransparency = 0 }, L.motionColour)
tween(rowLabel, { TextTransparency = A.textOn }, L.motionColour)
end, function()
tween(rowBg, { BackgroundTransparency = 1 }, L.motionColour)
tween(rowLabel, { TextTransparency = state[item] and A.textOn or A.text }, L.motionColour)
end)
row.Activated:Connect(function()
state[item] = not state[item]
playSfx(state[item] and "toggle_on" or "toggle_off")
tween(mark, { BackgroundColor3 = state[item] and C.accent or C.field }, L.motionCheck)
tween(rowLabel, { TextTransparency = state[item] and A.textOn or A.text }, L.motionColour)
box.text.Text = preview()
if onChange then
local copy = {}
for _, v in ipairs(values) do copy[v] = state[v] end
local ok, err = pcall(onChange, copy)
if not ok then warn("[latte.cc] multiselect: " .. tostring(err)) end
end
end)
end
end, nil, box.frame)
end
if ctx and ctx.popupMgr then
ctx.popupMgr.toggle(holder, openNew)
else
if localPopup then
localPopup.close()
localPopup = nil
else
localPopup = openNew()
end
end
end)
return {
frame = holder,
height = L.rowComboBox + L.comboH,
set = function(map)
applyMap(map)
box.text.Text = preview()
end,
get = function()
local copy = {}
for _, v in ipairs(values) do copy[v] = state[v] end
return copy
end,
}
end
function Widgets.Button(parent, x, y, width, text, onClick, ctx, lockCfg)
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(width, L.comboH),
ZIndex = 4,
}, parent)
local inner = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.new(0.5, 0, 0.5, 0),
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 4,
}, holder)
local btnScale = mk("UIScale", { Scale = 1 }, inner)
shadow(inner, 0, 0, width, L.comboH, L.comboRound, SHADOW_FIELD, C.black, 1, 3)
local bg = mk("Frame", {
BackgroundColor3 = C.field,
BorderSizePixel = 0,
Size = size2(width, L.comboH),
ZIndex = 4,
}, inner)
corner(bg, L.comboRound)
stroke(bg, C.border, 1, 0.45)
local hot = accentFill(inner, 0, 0, width, L.comboH, L.comboRound, 0, 5)
if ctx and ctx.trackAccent then
ctx.trackAccent(function(col)
hot.BackgroundColor3 = col
end)
end
local lbl = label(inner, text, 0, -1, width, L.comboH, {
alpha = A.text,
xAlign = Enum.TextXAlignment.Center,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 6,
})
local hit = hitArea(holder, 0, 0, width, L.comboH, 8)
local locked = (lockCfg ~= nil and lockCfg.locked == true)
local function isLocked()
if locked then return true end
return lockCfg ~= nil and type(lockCfg.isLocked) == "function" and lockCfg.isLocked() == true
end
local lockIcon = nil
local lockPulseId = 0
local function ensureLockIcon()
if lockIcon then return lockIcon end
lockIcon = buildIcon("lock", inner, C.icon, 0.22, 12)
if lockIcon and lockIcon.frame then
lockIcon.frame.AnchorPoint = Vector2.new(0.5, 0.5)
lockIcon.frame.Position = UDim2.new(1, -S(14), 0.5, 0)
lockIcon.frame.ZIndex = 7
pcall(function()
lockIcon.frame.Active = false
lockIcon.frame.Interactable = false
end)
lockIcon.setVisible(false)
end
return lockIcon
end
local hovered = false
local function paintLock(animate)
local lk = isLocked()
if lk then
local li = ensureLockIcon()
if li then
li.setVisible(true)
li.setTint(C.icon, 0.22, false)
end
lbl.Position = off(26, -1)
lbl.Size = size2(math.max(20, width - 52), L.comboH)
else
if lockIcon then lockIcon.setVisible(false) end
lbl.Position = off(0, -1)
lbl.Size = size2(width, L.comboH)
end
local bgCol = (not lk and hovered) and C.fieldHot or C.field
local textAlpha = lk and A.dim or (hovered and A.textOn or A.text)
if animate then
tween(bg, { BackgroundColor3 = bgCol }, L.motionColour)
tween(lbl, { TextTransparency = textAlpha }, L.motionColour)
if lk then
tween(hot, { BackgroundTransparency = 1 }, L.motionColour)
tween(btnScale, { Scale = 1 }, L.motionCheck, Enum.EasingStyle.Quad)
end
else
bg.BackgroundColor3 = bgCol
lbl.TextTransparency = textAlpha
if lk then
hot.BackgroundTransparency = 1
btnScale.Scale = 1
end
end
end
paintLock(false)
hit.Activated:Connect(function()
if isLocked() then
local li = ensureLockIcon()
if li then
lockPulseId += 1
local stamp = lockPulseId
li.setTint(C.red, 0.14, true)
task.delay(0.24, function()
if lockPulseId == stamp and li.frame and li.frame.Parent then
li.setTint(C.icon, 0.22, true)
end
end)
end
if lockCfg and type(lockCfg.onBlocked) == "function" then
pcall(lockCfg.onBlocked)
end
return
end
playSfx("click")
if onClick then
local ok, err = pcall(onClick)
if not ok then warn("[latte.cc] button: " .. tostring(err)) end
end
end)
hoverBind(hit, function()
hovered = true
if isLocked() then return end
playSfx("hover")
tween(bg, { BackgroundColor3 = C.fieldHot }, L.motionColour)
tween(lbl, { TextTransparency = A.textOn }, L.motionColour)
end, function()
hovered = false
if isLocked() then return end
tween(bg, { BackgroundColor3 = C.field }, L.motionColour)
tween(hot, { BackgroundTransparency = 1 }, L.motionColour)
tween(btnScale, { Scale = 1 }, L.motionCheck, Enum.EasingStyle.Back)
tween(lbl, { TextTransparency = A.text }, L.motionColour)
end)
hit.InputBegan:Connect(function(inp)
if isLocked() then return end
local ut = inp.UserInputType
if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
tween(hot, { BackgroundTransparency = 0 }, L.motionColour * 2)
tween(btnScale, { Scale = 0.975 }, L.motionCheck * 1.4, Enum.EasingStyle.Quad)
tween(lbl, { TextTransparency = 0 }, L.motionColour * 2)
end)
hit.InputEnded:Connect(function(inp)
if isLocked() then return end
local ut = inp.UserInputType
if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
tween(hot, { BackgroundTransparency = 1 }, L.motionColour)
tween(btnScale, { Scale = 1 }, L.motionCheck, Enum.EasingStyle.Back)
tween(lbl, { TextTransparency = hovered and A.textOn or A.text }, L.motionColour)
end)
return {
frame = holder,
height = L.comboH,
setLocked = function(v)
local nv = v and true or false
if nv == locked then return end
locked = nv
if lockCfg then lockCfg.locked = locked end
paintLock(true)
end,
isLocked = isLocked,
}
end
function Widgets.Paragraph(parent, x, y, width, text, desc)
local titleH = 18
local h = descHeight(desc, width, 11)
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(width, titleH + h),
ZIndex = 4,
}, parent)
label(holder, text, 0, 0, width, titleH, { alpha = A.title, z = 5 })
if desc and desc ~= "" then
label(holder, desc, 0, titleH, width, h, {
alpha = A.text,
size = 11,
wrap = true,
z = 5,
})
end
return { frame = holder, height = titleH + h }
end
function Widgets.StatGrid(parent, x, y, width, items)
items = items or {}
local n = math.max(1, #items)
local cardH = 44
local gap = 8
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(width, cardH),
ZIndex = 4,
}, parent)
local valLabels = {}
local byKey = {}
local baseW = math.floor((width - gap * (n - 1)) / n)
local curX = 0
for i = 1, n do
local it = items[i] or {}
local tw = (i == n) and (width - curX) or baseW
local tile = mk("Frame", {
BackgroundColor3 = C.subBg,
BorderSizePixel = 0,
Position = off(curX, 0),
Size = size2(tw, cardH),
ZIndex = 4,
}, holder)
corner(tile, 6)
stroke(tile, C.border, 1, 0.38)
label(tile, tostring(it.Label or it.Title or ""), 10, 6, math.max(20, tw - 20), 14, {
alpha = A.dim,
size = 10.5,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 5,
})
local vLbl = label(tile, tostring(it.Value ~= nil and it.Value or "0"), 10, 21, math.max(20, tw - 20), 18, {
alpha = A.textOn,
title = true,
size = 14.5,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 5,
})
valLabels[i] = vLbl
if it.Key ~= nil then
byKey[it.Key] = vLbl
end
curX = curX + tw + gap
end
local function setValue(keyOrIdx, val)
local lblObj = byKey[keyOrIdx] or valLabels[keyOrIdx]
if lblObj and lblObj.Parent then
lblObj.Text = tostring(val)
end
end
return {
frame = holder,
height = cardH,
set = setValue,
}
end
local function buildHueBar(parent, x, y, w, h)
local bar = mk("Frame", {
BackgroundColor3 = C.white,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(w, h),
ZIndex = 410,
}, parent)
corner(bar, 2)
local stops = {}
for i = 0, 6 do
stops[#stops + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1))
end
local g = Instance.new("UIGradient")
g.Color = ColorSequence.new(stops)
g.Rotation = 90
g.Parent = bar
return bar
end
function Widgets.Colorpicker(parent, menu, x, y, width, text, value, onChange, ctx)
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(width, L.checkSize),
ZIndex = 4,
}, parent)
local state = { colour = value or C.accent }
local h, s, v = state.colour:ToHSV()
local hsv = { h = h, s = s, v = v }
local lbl = label(holder, text, 0, 0, width - 36, L.checkSize, {
alpha = A.text,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 5,
})
local swW, swH = 26, 16
local swatchHost = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = off(width - swW * 0.5, L.checkSize * 0.5),
Size = size2(swW, swH),
ZIndex = 4,
}, holder)
local swatchScale = mk("UIScale", { Scale = 1 }, swatchHost)
local swatchGlow = shadow(swatchHost, 0, 0, swW, swH, 6, GLOW_ACCENT, state.colour, 0.5, 3)
local swatch = mk("Frame", {
BackgroundColor3 = state.colour,
BorderSizePixel = 0,
Position = off(0, 0),
Size = size2(swW, swH),
ZIndex = 4,
}, swatchHost)
corner(swatch, 5)
stroke(swatch, C.black, 1, 0.84)
local localPopup = nil
local syncOpenPicker = nil
local function closePopup()
syncOpenPicker = nil
if ctx and ctx.popupMgr then
ctx.popupMgr.closeIf(holder)
elseif localPopup then
localPopup.close()
localPopup = nil
end
end
local function openPopup()
local function buildPickerPopup()
local rScale = menuRenderScale(menu)
local absolute = swatch.AbsolutePosition
local relX = (absolute.X - menu.AbsolutePosition.X) / rScale - 196 + L.checkSize
local relY = (absolute.Y - menu.AbsolutePosition.Y) / rScale + L.checkSize + 4
local stopSvDrag, stopHueDrag = nil, nil
local p = buildPopup(menu, relX, relY, 196, 1, function(list, w, pop)
local inner = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(8, 8),
Size = size2(180, 150),
ZIndex = 405,
}, list)
local sv = mk("Frame", {
BackgroundColor3 = Color3.fromHSV(hsv.h, 1, 1),
BorderSizePixel = 0,
Position = off(0, 0),
Size = size2(156, 150),
ZIndex = 405,
}, inner)
corner(sv, 3)
local white = mk("Frame", {
BackgroundColor3 = C.white,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 406,
}, sv)
corner(white, 3)
local wg = Instance.new("UIGradient")
wg.Rotation = 0
wg.Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0, 0),
NumberSequenceKeypoint.new(1, 1),
})
wg.Parent = white
local black = mk("Frame", {
BackgroundColor3 = Color3.new(0, 0, 0),
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 407,
}, sv)
corner(black, 3)
local bg = Instance.new("UIGradient")
bg.Rotation = 90
bg.Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0, 1),
NumberSequenceKeypoint.new(1, 0),
})
bg.Parent = black
local cursor = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.new(hsv.s, 0, 1 - hsv.v, 0),
Size = size2(9, 9),
ZIndex = 409,
}, sv)
cornerFull(cursor)
stroke(cursor, C.white, 1.4, 0)
local hue = buildHueBar(inner, 164, 0, 12, 150)
local hueCursor = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(161, hsv.h * 150 - 2),
Size = size2(18, 4),
ZIndex = 411,
}, inner)
stroke(hueCursor, C.white, 1.4, 0)
corner(hueCursor, 1)
local function syncVisuals()
swatch.BackgroundColor3 = state.colour
shadowRecolor(swatchGlow, state.colour)
if sv.Parent then
sv.BackgroundColor3 = Color3.fromHSV(hsv.h, 1, 1)
cursor.Position = UDim2.new(hsv.s, 0, 1 - hsv.v, 0)
hueCursor.Position = off(161, hsv.h * 150 - 2)
end
end
syncOpenPicker = syncVisuals
local function commit()
state.colour = Color3.fromHSV(hsv.h, hsv.s, hsv.v)
syncVisuals()
if onChange then
local ok, err = pcall(onChange, state.colour)
if not ok then warn("[latte.cc] colour: " .. tostring(err)) end
end
end
local grabSV = hitArea(sv, 0, 0, 156, 150, 410)
local svDragging = false
local svTouch = nil
local svC1, svC2 = nil, nil
stopSvDrag = function()
svDragging = false
svTouch = nil
if svC1 then pcall(svC1.Disconnect, svC1); svC1 = nil end
if svC2 then pcall(svC2.Disconnect, svC2); svC2 = nil end
end
local function svFromInput(pos)
if not sv.Parent then stopSvDrag() return end
local ax, ay = sv.AbsolutePosition.X, sv.AbsolutePosition.Y
local w2, h2 = sv.AbsoluteSize.X, sv.AbsoluteSize.Y
hsv.s = clamp((pos.X - ax) / math.max(w2, 1), 0, 1)
hsv.v = clamp(1 - (pos.Y - ay) / math.max(h2, 1), 0, 1)
commit()
end
grabSV.InputBegan:Connect(function(input)
local ut = input.UserInputType
if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
stopSvDrag()
svDragging = true
if ut == Enum.UserInputType.Touch then
svTouch = input
svFromInput(input.Position)
else
svFromInput(getMouseGuiPos())
end
svC1 = UserInput.InputChanged:Connect( function(inp)
if not svDragging then stopSvDrag() return end
if svTouch then
if inp.UserInputType == Enum.UserInputType.Touch and inp == svTouch then
svFromInput(inp.Position)
end
elseif inp.UserInputType == Enum.UserInputType.MouseMovement then
svFromInput(getMouseGuiPos())
end
end)
svC2 = UserInput.InputEnded:Connect(function(inp)
if not svDragging then stopSvDrag() return end
if svTouch then
if inp.UserInputType == Enum.UserInputType.Touch and inp == svTouch then stopSvDrag() end
elseif inp.UserInputType == Enum.UserInputType.MouseButton1 then
stopSvDrag()
end
end)
end)
local grabHue = isTouchEnabled()
and hitArea(inner, 158, 0, 24, 150, 412)
or hitArea(hue, 0, 0, 12, 150, 412)
local hueDrag = false
local hueTouch = nil
local hueC1, hueC2 = nil, nil
stopHueDrag = function()
hueDrag = false
hueTouch = nil
if hueC1 then pcall(hueC1.Disconnect, hueC1); hueC1 = nil end
if hueC2 then pcall(hueC2.Disconnect, hueC2); hueC2 = nil end
end
local function hueFromInput(pos)
if not hue.Parent then stopHueDrag() return end
local ay = hue.AbsolutePosition.Y
local h2 = hue.AbsoluteSize.Y
hsv.h = clamp((pos.Y - ay) / math.max(h2, 1), 0, 1)
commit()
end
grabHue.InputBegan:Connect(function(input)
local ut = input.UserInputType
if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
stopHueDrag()
hueDrag = true
if ut == Enum.UserInputType.Touch then
hueTouch = input
hueFromInput(input.Position)
else
hueFromInput(getMouseGuiPos())
end
hueC1 = UserInput.InputChanged:Connect( function(inp)
if not hueDrag then stopHueDrag() return end
if hueTouch then
if inp.UserInputType == Enum.UserInputType.Touch and inp == hueTouch then
hueFromInput(inp.Position)
end
elseif inp.UserInputType == Enum.UserInputType.MouseMovement then
hueFromInput(getMouseGuiPos())
end
end)
hueC2 = UserInput.InputEnded:Connect(function(inp)
if not hueDrag then stopHueDrag() return end
if hueTouch then
if inp.UserInputType == Enum.UserInputType.Touch and inp == hueTouch then stopHueDrag() end
elseif inp.UserInputType == Enum.UserInputType.MouseButton1 then
stopHueDrag()
end
end)
end)
end, 166, holder)
local origClose = p.close
p.close = function(immediate)
syncOpenPicker = nil
if stopSvDrag then stopSvDrag() end
if stopHueDrag then stopHueDrag() end
origClose(immediate)
end
return p
end
if ctx and ctx.popupMgr then
ctx.popupMgr.toggle(holder, buildPickerPopup)
else
if localPopup then
closePopup()
else
localPopup = buildPickerPopup()
end
end
end
local hit = hitArea(holder, 0, 0, width, L.checkSize, 8)
hit.Activated:Connect(openPopup)
hoverBind(hit, function()
tween(lbl, { TextTransparency = A.textHot }, L.motionColour)
tween(swatchScale, { Scale = 1.1 }, L.motionCheck, Enum.EasingStyle.Back)
end, function()
tween(lbl, { TextTransparency = A.text }, L.motionColour)
tween(swatchScale, { Scale = 1 }, L.motionCheck, Enum.EasingStyle.Quad)
end)
local handle = {
frame = holder,
height = L.checkSize,
set = function(col)
if not col then return end
state.colour = col
swatch.BackgroundColor3 = col
shadowRecolor(swatchGlow, col)
local hh, ss, vv = col:ToHSV()
hsv.h, hsv.s, hsv.v = hh, ss, vv
if syncOpenPicker then syncOpenPicker() end
end,
get = function() return state.colour end,
close = closePopup,
}
return handle
end
local CURVE_MODES = { "In", "Out", "In Out", "Linear" }
local function easeMode(mode, t)
if mode == 2 then
local u = 1 - t
return 1 - u * u * u
elseif mode == 3 then
if t < 0.5 then return 4 * t * t * t end
local u = 1 - t
return 1 - 4 * u * u * u
elseif mode == 4 then
return t
end
return t * t * t
end
function Widgets.Curve(parent, menu, x, y, width, text, cfg, ctx)
cfg = cfg or {}
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(width, L.curveH),
ZIndex = 4,
}, parent)
local box = mk("Frame", {
BackgroundColor3 = C.field,
BorderSizePixel = 0,
Size = size2(width, L.curveH),
ZIndex = 4,
}, holder)
corner(box, L.curveRound)
label(holder, text, L.curveLabelX, L.curveLabelY, width - 100, 18, { alpha = A.textOn, z = 5 })
local state = {
x0 = cfg.x0 or 0,
v0 = cfg.v0 or 25,
x1 = cfg.x1 or 300,
v1 = cfg.v1 or 1,
mode = clamp(cfg.mode or 1, 1, #CURVE_MODES),
}
local gx0, gx1 = L.curveGridX0, math.max(L.curveGridX0 + 40, width - 21)
local gy0, gy1 = L.curveGridY0, L.curveGridY1
local function PX(xv) return gx0 + xv / L.curveXMax * (gx1 - gx0) end
local function PY(v) return gy1 + 0.5 - (v - L.curveVMin) / (L.curveVMax - L.curveVMin) * (gy1 - gy0) end
local function VX(ppx) return (ppx - gx0) / (gx1 - gx0) * L.curveXMax end
local function VY(ppy) return L.curveVMin + (gy1 + 0.5 - ppy) / (gy1 - gy0) * (L.curveVMax - L.curveVMin) end
local gridOpacity = 1 - A.grid
for i = 0, L.curveCells do
local t = i / L.curveCells
local gx = mix(gx0, gx1, t)
local gy = mix(gy0, gy1, t)
lineSeg(holder, gx, gy0, gx, gy1, 1, C.grid, gridOpacity, 5)
lineSeg(holder, gx0, gy, gx1, gy, 1, C.grid, gridOpacity, 5)
end
local lineLayer = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = size2(width, L.curveH),
ZIndex = 6,
}, holder)
local STEPS = 28
local glowSegs = {}
local mainSegs = {}
for i = 1, STEPS do
glowSegs[i] = mk("Frame", {
BackgroundColor3 = C.accent,
BackgroundTransparency = 1 - L.curveGlow,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
ZIndex = 6,
}, lineLayer)
mainSegs[i] = mk("Frame", {
BackgroundColor3 = C.accent,
BackgroundTransparency = 0,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
ZIndex = 7,
}, lineLayer)
end
if ctx and ctx.trackAccent then
ctx.trackAccent(function(col)
for i = 1, STEPS do
glowSegs[i].BackgroundColor3 = col
mainSegs[i].BackgroundColor3 = col
end
end)
end
local d0 = mk("Frame", {
BackgroundColor3 = C.panel,
BackgroundTransparency = A.dot,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Size = size2(L.curveDotR * 2, L.curveDotR * 2),
ZIndex = 8,
}, lineLayer)
cornerFull(d0)
local d0Stroke = stroke(d0, C.accent, 1.8, 0)
local d1 = mk("Frame", {
BackgroundColor3 = C.panel,
BackgroundTransparency = A.dot,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Size = size2(L.curveDotR * 2, L.curveDotR * 2),
ZIndex = 8,
}, lineLayer)
cornerFull(d1)
local d1Stroke = stroke(d1, C.accent, 1.8, 0)
if ctx and ctx.trackAccent then
ctx.trackAccent(function(col)
d0Stroke.Color = col
d1Stroke.Color = col
end)
end
local function makeTag()
local f = mk("Frame", {
BackgroundColor3 = C.tag,
BackgroundTransparency = 0.06,
BorderSizePixel = 0,
Size = size2(40, L.curveTagH),
ZIndex = 9,
}, lineLayer)
corner(f, L.curveTagRound)
stroke(f, C.border, 1, 0.4)
local l = label(f, "", L.curveTagPad, 1, 40, L.curveTagH, {
alpha = A.textOn,
size = L.curveTagSize,
z = 10,
})
return { frame = f, label = l }
end
local tag0 = makeTag()
local tag1 = makeTag()
local function placeTag(tObj, anchorX, anchorY, xv, v, leftOf)
local txt = string.format("%.0fm, %.0f", xv, v)
local twRef = measure(txt, L.curveTagSize, false) / SCALE
local wRef = math.ceil(twRef) + L.curveTagPad * 2
local ax = leftOf and (anchorX - 7 - wRef) or (anchorX + 6)
local ay = leftOf and (anchorY + 6) or (anchorY - 23)
ax = clamp(ax, 2, math.max(2, width - wRef - 2))
ay = clamp(ay, 2, math.max(2, L.curveH - L.curveTagH - 2))
tObj.frame.Position = off(ax, ay)
tObj.frame.Size = size2(wRef, L.curveTagH)
tObj.label.Text = txt
tObj.label.Size = size2(wRef, L.curveTagH)
end
local dragging = nil
local activeTouch = nil
local lockedScroller = nil
local prevScrollEnabled = true
local dragC1, dragC2 = nil, nil
local grabR = L.curveDotR + (isTouchEnabled() and 11 or 4)
local grab0 = hitArea(holder, 0, 0, grabR * 2, grabR * 2, 12)
local grab1 = hitArea(holder, 0, 0, grabR * 2, grabR * 2, 12)
local function stopCurveDrag()
dragging = nil
activeTouch = nil
if dragC1 then pcall(dragC1.Disconnect, dragC1); dragC1 = nil end
if dragC2 then pcall(dragC2.Disconnect, dragC2); dragC2 = nil end
if lockedScroller and lockedScroller.Parent then
lockedScroller.ScrollingEnabled = prevScrollEnabled
end
lockedScroller = nil
end
if ctx and ctx.registerCleanup then
ctx.registerCleanup(stopCurveDrag)
end
local function drawLine()
local p0x, p0y = PX(state.x0), PY(state.v0)
local p1x, p1y = PX(state.x1), PY(state.v1)
local prevX, prevY = p0x, p0y
for i = 1, STEPS do
local t = i / STEPS
local px_ = mix(p0x, p1x, t)
local py_ = mix(p0y, p1y, easeMode(state.mode, t))
updateLineSeg(glowSegs[i], prevX, prevY, px_, py_, L.curveGlowThick)
updateLineSeg(mainSegs[i], prevX, prevY, px_, py_, L.curveThick)
prevX, prevY = px_, py_
end
d0.Position = off(p0x, p0y)
d1.Position = off(p1x, p1y)
grab0.Position = off(p0x - grabR, p0y - grabR)
grab1.Position = off(p1x - grabR, p1y - grabR)
placeTag(tag0, p0x, p0y, state.x0, state.v0, false)
placeTag(tag1, p1x, p1y, state.x1, state.v1, true)
end
local function applyCurvePos(pos)
local rScale = menuRenderScale(menu)
local rel = holder.AbsolutePosition
local px_ = (pos.X - rel.X) / rScale
local py_ = (pos.Y - rel.Y) / rScale
if dragging == 1 then
state.x0 = clamp(VX(px_), 0, state.x1 - 20)
state.v0 = clamp(VY(py_), L.curveVMin, L.curveVMax)
else
state.x1 = clamp(VX(px_), state.x0 + 20, L.curveXMax)
state.v1 = clamp(VY(py_), L.curveVMin, L.curveVMax)
end
drawLine()
if cfg.onChange then
local ok, err = pcall(cfg.onChange, state)
if not ok then warn("[latte.cc] curve: " .. tostring(err)) end
end
end
local function beginCurveDrag(which, input)
local ut = input.UserInputType
if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
stopCurveDrag()
dragging = which
if ut == Enum.UserInputType.Touch then
activeTouch = input
local sc = findAncestorScroller(holder)
if sc then
lockedScroller = sc
prevScrollEnabled = sc.ScrollingEnabled
sc.ScrollingEnabled = false
end
end
dragC1 = UserInput.InputChanged:Connect( function(inp)
if not dragging or not holder.Parent then stopCurveDrag() return end
if activeTouch then
if inp.UserInputType == Enum.UserInputType.Touch and inp == activeTouch then
applyCurvePos(inp.Position)
end
elseif inp.UserInputType == Enum.UserInputType.MouseMovement then
applyCurvePos(getMouseGuiPos())
end
end)
dragC2 = UserInput.InputEnded:Connect(function(inp)
if not dragging then stopCurveDrag() return end
if activeTouch then
if inp.UserInputType == Enum.UserInputType.Touch and inp == activeTouch then
stopCurveDrag()
end
elseif inp.UserInputType == Enum.UserInputType.MouseButton1 then
stopCurveDrag()
end
end)
end
grab0.InputBegan:Connect(function(input) beginCurveDrag(1, input) end)
grab1.InputBegan:Connect(function(input) beginCurveDrag(2, input) end)
local pillDx = math.max(8, width - L.curvePillW - 16)
local pill = mk("Frame", {
BackgroundColor3 = C.pill,
BorderSizePixel = 0,
Position = off(pillDx, L.curvePillDy),
Size = size2(L.curvePillW, L.curvePillH),
ZIndex = 7,
}, holder)
corner(pill, L.curvePillRound)
local pillText = label(pill, CURVE_MODES[state.mode], L.curvePillTextX, L.curvePillTextY,
L.curvePillW - 20, 16, { alpha = A.pillText, size = L.curvePillTextSize, z = 8 })
chevron(pill, L.curvePillW - 12.5, 15.6, 4.5, C.icon, A.chevPill, 8)
local localPopup = nil
local pillHit = hitArea(pill, 0, 0, L.curvePillW, L.curvePillH, 9)
pillHit.Activated:Connect(function()
local function openModePopup()
local rScale = menuRenderScale(menu)
local absolute = pill.AbsolutePosition
local relX = (absolute.X - menu.AbsolutePosition.X) / rScale
local relY = (absolute.Y - menu.AbsolutePosition.Y + pill.AbsoluteSize.Y) / rScale + L.comboPopupGap
return buildPopup(menu, relX, relY, L.curvePillW, #CURVE_MODES, function(list, w)
for i, name in ipairs(CURVE_MODES) do
local rowY = (i - 1) * L.comboRowH
local row = mk("TextButton", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AutoButtonColor = false,
Text = "",
Position = off(0, rowY),
Size = size2(w, L.comboRowH),
ZIndex = 402,
}, list)
local rowBg = mk("Frame", {
BackgroundColor3 = C.popupRow,
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 401,
}, row)
local rowLabel = label(row, name, 8, 3, w - 16, 18, {
alpha = (i == state.mode) and A.textOn or A.text,
z = 403,
})
hoverBind(row, function()
tween(rowBg, { BackgroundTransparency = 0 }, L.motionColour)
tween(rowLabel, { TextTransparency = A.textOn }, L.motionColour)
end, function()
tween(rowBg, { BackgroundTransparency = 1 }, L.motionColour)
tween(rowLabel, { TextTransparency = (i == state.mode) and A.textOn or A.text }, L.motionColour)
end)
row.Activated:Connect(function()
state.mode = i
pillText.Text = name
drawLine()
if ctx and ctx.popupMgr then
ctx.popupMgr.closeIf(pill)
elseif localPopup then
localPopup.close()
localPopup = nil
end
if cfg.onChange then
local ok, err = pcall(cfg.onChange, state)
if not ok then warn("[latte.cc] curve: " .. tostring(err)) end
end
end)
end
end, nil, pill)
end
if ctx and ctx.popupMgr then
ctx.popupMgr.toggle(pill, openModePopup)
else
if localPopup then
localPopup.close()
localPopup = nil
else
localPopup = openModePopup()
end
end
end)
hoverBind(pillHit, function()
tween(pill, { BackgroundColor3 = C.pillHot }, L.motionColour)
end, function()
tween(pill, { BackgroundColor3 = C.pill }, L.motionColour)
end)
drawLine()
registerFontListener(holder, drawLine)
return {
frame = holder,
height = L.curveH,
set = function(c2)
if type(c2) ~= "table" then return end
if c2.x0 ~= nil then state.x0 = clamp(c2.x0, 0, L.curveXMax - 20) end
if c2.x1 ~= nil then state.x1 = clamp(c2.x1, state.x0 + 20, L.curveXMax) end
if c2.v0 ~= nil then state.v0 = clamp(c2.v0, L.curveVMin, L.curveVMax) end
if c2.v1 ~= nil then state.v1 = clamp(c2.v1, L.curveVMin, L.curveVMax) end
if c2.mode ~= nil then
state.mode = clamp(c2.mode, 1, #CURVE_MODES)
pillText.Text = CURVE_MODES[state.mode]
end
drawLine()
end,
get = function() return state end,
redraw = drawLine,
}
end
function Widgets.Input(parent, x, y, width, hint, value, onChange, ctx)
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(width, L.comboH),
ZIndex = 4,
}, parent)
shadow(holder, 0, 0, width, L.comboH, L.comboRound, SHADOW_FIELD, C.black, 1, 3)
local bg = mk("Frame", {
BackgroundColor3 = C.field,
BorderSizePixel = 0,
Size = size2(width, L.comboH),
ZIndex = 4,
}, holder)
corner(bg, L.comboRound)
local focusStroke = stroke(bg, C.border, 1, 0.45)
local focused = false
if ctx and ctx.trackAccent then
ctx.trackAccent(function(col)
if focused then focusStroke.Color = col end
end)
end
local box = mk("TextBox", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(L.comboTextSingle, 0),
Size = size2(width - L.comboTextSingle * 2, L.comboH),
Text = value or "",
PlaceholderText = hint or "",
PlaceholderColor3 = mixCol(C.cream, C.field, 0.55),
TextColor3 = C.cream,
TextTransparency = 0.08,
TextXAlignment = Enum.TextXAlignment.Left,
TextYAlignment = Enum.TextYAlignment.Center,
ClearTextOnFocus = false,
ZIndex = 5,
}, holder)
applyFont(box, FACE_TEXT, FONT_ENUM, fontPx(L.fontText), false)
box.Focused:Connect(function()
focused = true
tween(box, { TextTransparency = 0 }, L.motionColour)
tween(bg, { BackgroundColor3 = C.panel }, L.motionColour)
tween(focusStroke, { Color = C.accent, Transparency = 0.1 }, L.motionColour)
end)
box.FocusLost:Connect(function()
focused = false
tween(box, { TextTransparency = 0.08 }, L.motionColour)
tween(bg, { BackgroundColor3 = C.field }, L.motionColour)
tween(focusStroke, { Color = C.border, Transparency = 0.45 }, L.motionColour)
if onChange then
local ok, err = pcall(onChange, box.Text)
if not ok then warn("[latte.cc] input: " .. tostring(err)) end
end
end)
return {
frame = holder,
height = L.comboH,
set = function(v) box.Text = v or "" end,
get = function() return box.Text end,
}
end
function Widgets.SelectRow(parent, x, y, width, text, selected, onClick, ctx)
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(width, L.comboH),
ZIndex = 4,
}, parent)
local state = { selected = selected and true or false }
local bg = mk("Frame", {
BackgroundColor3 = C.field,
BorderSizePixel = 0,
Size = size2(width, L.comboH),
ZIndex = 4,
}, holder)
corner(bg, L.comboRound)
stroke(bg, C.border, 1, 0.45)
local barGlow = shadow(holder, 0, 0, 3, L.comboH, 1, GLOW_LINE, C.accent, 1, 5)
local barGlowRings = {}
if barGlow then
for _, ring in ipairs(barGlow:GetChildren()) do
if ring:IsA("Frame") then
parkRing(ring)
barGlowRings[#barGlowRings + 1] = ring
end
end
end
local bar = accentFill(holder, 0, 0, 3, L.comboH, 1, 0, 6)
if ctx and ctx.trackAccent then
ctx.trackAccent(function(col)
bar.BackgroundColor3 = col
shadowRecolor(barGlow, col)
end)
end
local lbl = label(holder, text, L.comboTextSingle + 4, -1, width - 18, L.comboH, {
alpha = A.text,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 6,
})
local function paint(animate)
local on = state.selected
if animate then
tween(bg, { BackgroundColor3 = on and C.pill or C.field }, L.motionColour)
tween(bar, { BackgroundTransparency = on and 0 or 1 }, L.motionColour)
if barGlow then
barGlow.Visible = true
for i = 1, #barGlowRings do
local ring = barGlowRings[i]
tween(ring, { BackgroundTransparency = on and (1 - ringBase(ring)) or 1 }, L.motionColour)
end
end
tween(lbl, { TextTransparency = on and A.textOn or A.text }, L.motionColour)
else
bg.BackgroundColor3 = on and C.pill or C.field
bar.BackgroundTransparency = on and 0 or 1
if barGlow then
barGlow.Visible = on
for i = 1, #barGlowRings do
showRing(barGlowRings[i], on)
end
end
lbl.TextTransparency = on and A.textOn or A.text
end
end
local changeListeners = {}
local function notifyState(v)
for i = 1, #changeListeners do
pcall(changeListeners[i], v)
end
end
local hit = hitArea(holder, 0, 0, width, L.comboH, 8)
hit.Activated:Connect(function()
state.selected = not state.selected
playSfx(state.selected and "toggle_on" or "toggle_off")
paint(true)
notifyState(state.selected)
if onClick then
local ok, err = pcall(onClick, state.selected)
if not ok then warn("[latte.cc] row: " .. tostring(err)) end
end
end)
hoverBind(hit, function()
playSfx("hover")
if not state.selected then
tween(bg, { BackgroundColor3 = C.pill }, L.motionColour)
tween(lbl, { TextTransparency = A.textHot }, L.motionColour)
end
end, function()
if not state.selected then
tween(bg, { BackgroundColor3 = C.field }, L.motionColour)
tween(lbl, { TextTransparency = A.text }, L.motionColour)
end
end)
paint(false)
return {
frame = holder,
height = L.comboH,
set = function(v)
local nv = v and true or false
local changed = (nv ~= state.selected)
state.selected = nv
paint(false)
if changed then notifyState(nv) end
end,
get = function() return state.selected end,
subscribe = function(fn)
if type(fn) == "function" then
changeListeners[#changeListeners + 1] = fn
end
end,
}
end
local avatarThumbCache = {}
local function getAvatarThumb(userId)
local cached = avatarThumbCache[userId]
if cached then return cached end
local url = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId) .. "&w=60&h=60"
avatarThumbCache[userId] = url
return url
end
function Widgets.PlayerList(parent, x, y, width, height, cfg, ctx)
cfg = cfg or {}
height = height or 270
local allText = cfg.AllLabel or "All Survivors"
local onChanged = cfg.Callback
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(width, height),
ZIndex = 4,
}, parent)
local bg = mk("Frame", {
BackgroundColor3 = C.field,
BorderSizePixel = 0,
Size = size2(width, height),
ZIndex = 4,
}, holder)
corner(bg, L.comboRound)
stroke(bg, C.border, 1, 0.45)
local scroll = mk("ScrollingFrame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(0, 0),
Size = size2(width, height),
CanvasSize = UDim2.new(0, 0, 0, 0),
AutomaticCanvasSize = Enum.AutomaticSize.Y,
ScrollBarThickness = isTouchEnabled() and 5 or 3,
ScrollBarImageColor3 = C.accent,
ScrollBarImageTransparency = 0.25,
ScrollingDirection = Enum.ScrollingDirection.Y,
ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
ClipsDescendants = true,
ZIndex = 5,
}, holder)
mk("UIPadding", {
PaddingTop = UDim.new(0, 6),
PaddingBottom = UDim.new(0, 6),
PaddingLeft = UDim.new(0, 6),
PaddingRight = UDim.new(0, 8),
}, scroll)
mk("UIListLayout", {
SortOrder = Enum.SortOrder.LayoutOrder,
Padding = UDim.new(0, 4),
}, scroll)
local selectedSet = {}
local rowMap = {}
local accentBars = {}
local conns = {}
local destroyed = false
local function copySelected()
local out = {}
for k, v in pairs(selectedSet) do
if v then out[k] = true end
end
return out
end
local function hasAnySelected()
return next(selectedSet) ~= nil
end
local function fireChanged()
if onChanged then
local ok, err = pcall(onChanged, copySelected())
if not ok then warn("[latte.cc] playerlist: " .. tostring(err)) end
end
end
local function isZombieTeam(plr)
return plr.Team and string.find(string.lower(plr.Team.Name), "zombie", 1, true) ~= nil
end
local allRow = mk("Frame", {
Name = "_AllRow",
BackgroundColor3 = C.pill,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 0, 28),
LayoutOrder = 0,
ZIndex = 5,
}, scroll)
corner(allRow, L.comboRound)
stroke(allRow, C.border, 1, 0.5)
local allBar = accentFill(allRow, 0, 0, 3, 28, 1, 0, 6)
accentBars[#accentBars + 1] = allBar
local allLbl = label(allRow, allText, 12, 0, width - 34, 28, {
alpha = A.textOn,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 6,
})
local function paintAllRow(animate)
local on = not hasAnySelected()
if animate then
tween(allRow, { BackgroundColor3 = on and C.pill or C.field }, L.motionColour)
tween(allBar, { BackgroundTransparency = on and 0 or 1 }, L.motionColour)
tween(allLbl, { TextTransparency = on and A.textOn or A.text }, L.motionColour)
else
allRow.BackgroundColor3 = on and C.pill or C.field
allBar.BackgroundTransparency = on and 0 or 1
allLbl.TextTransparency = on and A.textOn or A.text
end
end
local function paintPlayerRow(entry, animate)
local on = selectedSet[entry.name] == true
if animate then
tween(entry.row, { BackgroundColor3 = on and C.pill or C.field }, L.motionColour)
tween(entry.bar, { BackgroundTransparency = on and 0 or 1 }, L.motionColour)
tween(entry.nameLbl, { TextTransparency = on and A.textOn or A.text }, L.motionColour)
else
entry.row.BackgroundColor3 = on and C.pill or C.field
entry.bar.BackgroundTransparency = on and 0 or 1
entry.nameLbl.TextTransparency = on and A.textOn or A.text
end
end
local allHit = hitArea(allRow, 0, 0, width - 16, 28, 7)
allHit.Size = UDim2.new(1, 0, 1, 0)
allHit.Activated:Connect(function()
if hasAnySelected() then
table.clear(selectedSet)
playSfx("toggle_on")
paintAllRow(true)
for _, entry in pairs(rowMap) do
paintPlayerRow(entry, true)
end
fireChanged()
end
end)
if ctx and ctx.trackAccent then
ctx.trackAccent(function(col)
scroll.ScrollBarImageColor3 = col
for i = #accentBars, 1, -1 do
local b = accentBars[i]
if b and b.Parent then
b.BackgroundColor3 = col
else
table.remove(accentBars, i)
end
end
end)
end
local function updateRowTeam(plr, entry)
local zmb = isZombieTeam(plr)
entry.row.LayoutOrder = (zmb and 500 or 100) + (plr.UserId % 300)
end
local function addPlayerRow(plr)
if destroyed or plr == LocalPlayer or rowMap[plr] then return end
local rowH = 36
local row = mk("Frame", {
Name = "Plr_" .. plr.Name,
BackgroundColor3 = C.field,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 0, rowH),
LayoutOrder = 100,
ZIndex = 5,
}, scroll)
corner(row, L.comboRound)
stroke(row, C.border, 1, 0.55)
local bar = accentFill(row, 0, 0, 3, rowH, 1, 1, 6)
accentBars[#accentBars + 1] = bar
local avBg = mk("Frame", {
BackgroundColor3 = C.field,
BorderSizePixel = 0,
Position = off(9, 4),
Size = size2(28, 28),
ZIndex = 6,
}, row)
corner(avBg, 14)
local avImg = mk("ImageLabel", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = size2(28, 28),
Image = getAvatarThumb(plr.UserId),
ScaleType = Enum.ScaleType.Crop,
ZIndex = 6,
}, avBg)
corner(avImg, 14)
local disp = plr.DisplayName
local hasSub = (disp ~= plr.Name)
local nameLbl = label(row, disp, 44, hasSub and 4 or 0, width - 64, hasSub and 15 or rowH, {
alpha = A.text,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 6,
})
if hasSub then
label(row, "@" .. plr.Name, 44, 18, width - 64, 13, {
alpha = 0.48,
size = 10,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 6,
})
end
local entry = {
name = plr.Name,
row = row,
bar = bar,
nameLbl = nameLbl,
teamConn = nil,
}
rowMap[plr] = entry
updateRowTeam(plr, entry)
paintPlayerRow(entry, false)
entry.teamConn = plr:GetPropertyChangedSignal("Team"):Connect(function()
if not destroyed and entry.row.Parent then
updateRowTeam(plr, entry)
end
end)
local hit = hitArea(row, 0, 0, width - 16, rowH, 7)
hit.Size = UDim2.new(1, 0, 1, 0)
hit.Activated:Connect(function()
if selectedSet[plr.Name] then
selectedSet[plr.Name] = nil
playSfx("toggle_off")
else
table.clear(selectedSet)
selectedSet[plr.Name] = true
playSfx("toggle_on")
end
for _, other in pairs(rowMap) do
paintPlayerRow(other, true)
end
paintAllRow(true)
fireChanged()
end)
hoverBind(hit, function()
playSfx("hover")
if not selectedSet[plr.Name] then
tween(row, { BackgroundColor3 = C.pill }, L.motionColour)
end
end, function()
if not selectedSet[plr.Name] then
tween(row, { BackgroundColor3 = C.field }, L.motionColour)
end
end)
end
local function removePlayerRow(plr)
local entry = rowMap[plr]
if not entry then return end
rowMap[plr] = nil
if entry.teamConn then pcall(entry.teamConn.Disconnect, entry.teamConn) end
if entry.row and entry.row.Parent then pcall(entry.row.Destroy, entry.row) end
if selectedSet[entry.name] then
selectedSet[entry.name] = nil
paintAllRow(true)
fireChanged()
end
end
for _, p in ipairs(Players:GetPlayers()) do
addPlayerRow(p)
end
paintAllRow(false)
conns[#conns + 1] = Players.PlayerAdded:Connect(function(p)
task.defer(addPlayerRow, p)
end)
conns[#conns + 1] = Players.PlayerRemoving:Connect(removePlayerRow)
local function cleanup()
if destroyed then return end
destroyed = true
for i = #conns, 1, -1 do
pcall(conns[i].Disconnect, conns[i])
conns[i] = nil
end
for plr, entry in pairs(rowMap) do
if entry.teamConn then pcall(entry.teamConn.Disconnect, entry.teamConn) end
rowMap[plr] = nil
end
end
holder.Destroying:Connect(cleanup)
return {
frame = holder,
height = height,
get = copySelected,
set = function(map)
table.clear(selectedSet)
if type(map) == "table" then
for k, v in pairs(map) do
if v then selectedSet[k] = true end
end
end
paintAllRow(false)
for _, entry in pairs(rowMap) do
paintPlayerRow(entry, false)
end
end,
destroy = cleanup,
}
end
function Widgets.Plus(parent, x, y, onClick)
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(14, 15),
ZIndex = 6,
}, parent)
local iconHandle = buildIcon("plus15", holder, C.icon, A.text)
if iconHandle then
iconHandle.setPosition(0, 0)
iconHandle.frame.ZIndex = 7
end
local hit = hitArea(holder, 0, 0, 14, 15, 8)
hit.Activated:Connect(function()
if onClick then
local ok, err = pcall(onClick)
if not ok then warn("[latte.cc] plus: " .. tostring(err)) end
end
end)
hoverBind(hit, function()
if iconHandle then iconHandle.setTint(C.icon, A.textOn, true) end
end, function()
if iconHandle then iconHandle.setTint(C.icon, A.text, true) end
end)
return { frame = holder, height = 15 }
end
local function getGuiParent()
local ok, hidden = pcall(function() return gethui and gethui() end)
if ok and hidden then return hidden end
local ok2, hidden2 = pcall(function() return get_hidden_gui and get_hidden_gui() end)
if ok2 and hidden2 then return hidden2 end
ok, hidden = pcall(function() return safeRef(game:GetService("CoreGui")) end)
if ok and hidden and pcall(function() hidden:GetChildren() end) then return hidden end
if LocalPlayer then
local okPg, pg = pcall(function() return LocalPlayer:WaitForChild("PlayerGui", 5) end)
if okPg and pg then return pg end
end
return nil
end
local function makeHandle(getFn, setFn, extra)
local h = extra or {}
local function doSet(a, b)
local val
if a == h then val = b else val = a end
if setFn then setFn(val) end
end
local function doGet()
return getFn and getFn() or nil
end
h.Set = doSet
h.set = doSet
h.Get = doGet
h.get = doGet
return h
end
local TAB_ICON_ALIASES = {
crosshair = "cross23", cross = "cross23", aim = "cross23",
bolt = "bolt23", trigger = "bolt23",
eye = "eye23", esp = "eye23", visual = "eye23", visuals = "eye23",
folder = "folder23", misc = "folder23", config = "folder23",
gear = "gear23", settings = "gear23",
mouse = "mouse23", input = "mouse23",
shield = "shield23", skull = "skull23", sliders = "sliders23",
users = "users23", lock = "lock23", palette = "palette23",
pin = "pin23", search = "search23", keyboard = "keyboard23",
cube = "cube23", check = "check23",
zombie = "biohazard", troll = "bomb", target = "crosshair",
player = "user-round", user = "user-round",
}
local function resolveTabIcon(iconName, fallback)
if type(iconName) == "string" and iconName ~= "" then
if LUCIDE_ICONS[iconName] or ICON_ATLAS[iconName] then return iconName end
local lower = string.lower(iconName)
if LUCIDE_ICONS[lower] or ICON_ATLAS[lower] then return lower end
local mapped = TAB_ICON_ALIASES[lower]
if mapped and (LUCIDE_MAP[mapped] or ICON_ATLAS[mapped]) then return mapped end
if ICON_ATLAS[lower .. "23"] then return lower .. "23" end
end
return fallback
end
local P = {}
function P:SetLanguage(lang)
local l = string.lower(tostring(lang or "ru"))
if l == "uk" or l == "ua" then
CURRENT_LANG = "ua"
elseif l == "en" then
CURRENT_LANG = "en"
else
CURRENT_LANG = "ru"
end
if getgenv then
pcall(function() getgenv().__LATTE_LANG = CURRENT_LANG end)
end
if P._activeWindow and P._activeWindow._refreshLang then
pcall(P._activeWindow._refreshLang)
end
end
function P:GetLanguage()
return CURRENT_LANG
end
function P:SetAnimations(v)
animationsEnabled = v and true or false
end
function P:SetSounds(v)
soundsEnabled = v and true or false
end
function P:SetSoundVolume(v)
soundMasterVol = clamp(tonumber(v) or 0.85, 0, 1.5)
end
function P:SetFont(fontSpec)
return setActiveFont(fontSpec)
end
function P:GetFont()
return CURRENT_FONT_NAME
end
function P:GetFonts()
local copy = {}
for i = 1, #FONT_NAMES do copy[i] = FONT_NAMES[i] end
return copy
end
local keybindRegistry = {}
local keybindListeners = {}
local uiDestroyHooks = {}
local function notifyKeybindsHUD()
for i = 1, #keybindListeners do
pcall(keybindListeners[i])
end
end
function P:CreateWindow(cfg)
cfg = cfg or {}
local title = cfg.Title or "latte.cc"
if cfg.Font then
setActiveFont(cfg.Font)
end
SCALE = computeScale()
local parent = getGuiParent()
local screen = mk("ScreenGui", {
Name = "LatteUI",
ResetOnSpawn = false,
IgnoreGuiInset = true,
DisplayOrder = 10,
ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, parent)
P._screen = screen
local conns = {}
local cleanups = {}
local accentListeners = {}
local hotkeyEntries = {}
local function trackConn(c)
if c then conns[#conns + 1] = c end
return c
end
local function registerCleanup(fn)
if type(fn) == "function" then cleanups[#cleanups + 1] = fn end
end
local function trackAccent(fn)
if type(fn) == "function" then accentListeners[#accentListeners + 1] = fn end
end
local function registerHotkey(entry)
if type(entry) == "table" then
hotkeyEntries[#hotkeyEntries + 1] = entry
end
end
local stage = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 1,
}, screen)
local shade = shadow(stage, 0, 0, L.menuW, L.menuH, L.menuRound, SHADOW_MENU, C.black, 1, 1)
local root = mk("Frame", {
BackgroundColor3 = C.white,
BorderSizePixel = 0,
Active = true,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.new(0.5, 0, 0.5, 0),
Size = size2(L.menuW, L.menuH),
ZIndex = 2,
ClipsDescendants = false,
}, stage)
corner(root, L.menuRound)
gradient(root, C.bodyTop, C.body, 90)
stroke(root, C.border, 1, 0.35)
local bgDecor = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ClipsDescendants = true,
ZIndex = 2,
}, root)
corner(bgDecor, L.menuRound)
do
local usedTile = false
if ICON_MODE == "image" and AssetService and buffer and buffer.create then
local tileContent = ICON_CONTENT_CACHE["__bg_dot_tile"]
if not tileContent then
local tw, th = 22, 22
local okT, img = pcall(function()
return AssetService:CreateEditableImage({ Size = Vector2.new(tw, th) })
end)
if okT and img then
local b = buffer.create(tw * th * 4)
local function putPx(px_, py_, a_)
local o = (py_ * tw + px_) * 4
buffer.writeu8(b, o,     255)
buffer.writeu8(b, o + 1, 255)
buffer.writeu8(b, o + 2, 255)
buffer.writeu8(b, o + 3, a_)
end
putPx(10, 10, 26); putPx(11, 10, 22)
putPx(10, 11, 22); putPx(11, 11, 18)
putPx(0, 0, 10)
local okW = pcall(function()
img:WritePixelsBuffer(Vector2.zero, Vector2.new(tw, th), b)
end)
local okC, cObj = pcall(function() return Content.fromObject(img) end)
if okW and okC and cObj then
tileContent = { img = img, content = cObj }
ICON_CONTENT_CACHE["__bg_dot_tile"] = tileContent
else
pcall(function() img:Destroy() end)
end
end
end
if tileContent and tileContent.content then
local tileImg = mk("ImageLabel", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(0, L.menuHead),
Size = size2(L.menuW, L.menuH - L.menuHead),
ImageContent = tileContent.content,
ImageColor3 = C.grid,
ImageTransparency = 0.14,
ScaleType = Enum.ScaleType.Tile,
TileSize = UDim2.new(0, math.max(14, S(22)), 0, math.max(14, S(22))),
ZIndex = 2,
}, bgDecor)
local tg = Instance.new("UIGradient")
tg.Rotation = 90
tg.Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0, 0.35),
NumberSequenceKeypoint.new(0.5, 0.0),
NumberSequenceKeypoint.new(1, 0.45),
})
tg.Parent = tileImg
usedTile = true
end
end
if not usedTile then
local stepRef = 48
for gx = stepRef, L.menuW - stepRef, stepRef do
mk("Frame", {
BackgroundColor3 = C.grid,
BackgroundTransparency = 0.90,
BorderSizePixel = 0,
Position = off(gx, L.menuHead),
Size = UDim2.new(0, 1, 0, S(L.menuH - L.menuHead)),
ZIndex = 2,
}, bgDecor)
end
for gy = L.menuHead + stepRef, L.menuH - stepRef, stepRef do
mk("Frame", {
BackgroundColor3 = C.grid,
BackgroundTransparency = 0.90,
BorderSizePixel = 0,
Position = off(0, gy),
Size = UDim2.new(0, S(L.menuW), 0, 1),
ZIndex = 2,
}, bgDecor)
end
end
local bloomImg = nil
local bloomImgTop = nil
local bloomFallback = {}
if ICON_MODE == "image" and AssetService and buffer and buffer.create then
local bloomCache = ICON_CONTENT_CACHE["__bg_radial_bloom"]
if not bloomCache then
local bw, bh = 16, 12
local okB, img = pcall(function()
return AssetService:CreateEditableImage({ Size = Vector2.new(bw, bh) })
end)
if okB and img then
local b = fillRadialBuffer(bw, bh, 24)
local okW = pcall(function()
img:WritePixelsBuffer(Vector2.zero, Vector2.new(bw, bh), b)
end)
local okC, cObj = pcall(function() return Content.fromObject(img) end)
if okW and okC and cObj then
bloomCache = { img = img, content = cObj }
ICON_CONTENT_CACHE["__bg_radial_bloom"] = bloomCache
else
pcall(function() img:Destroy() end)
end
end
end
if bloomCache and bloomCache.content then
bloomImg = mk("ImageLabel", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = off(L.menuW - 80, L.menuH - 50),
Size = size2(460, 300),
ImageContent = bloomCache.content,
ImageColor3 = C.accent,
ImageTransparency = 0,
ResampleMode = Enum.ResamplerMode.Default,
ScaleType = Enum.ScaleType.Stretch,
ZIndex = 2,
}, bgDecor)
bloomImgTop = mk("ImageLabel", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = off(120, 75),
Size = size2(360, 220),
ImageContent = bloomCache.content,
ImageColor3 = C.accent,
ImageTransparency = 0.25,
ResampleMode = Enum.ResamplerMode.Default,
ScaleType = Enum.ScaleType.Stretch,
ZIndex = 2,
}, bgDecor)
end
end
if not bloomImg then
local bloomSpec = {
{ rx = 200, ry = 130, a = 0.008 },
{ rx = 120, ry = 80,  a = 0.010 },
}
for _, bs in ipairs(bloomSpec) do
local bf = mk("Frame", {
BackgroundColor3 = C.accent,
BackgroundTransparency = 1 - bs.a,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = off(L.menuW - 70, L.menuH - 40),
Size = size2(bs.rx * 2, bs.ry * 2),
ZIndex = 2,
}, bgDecor)
cornerFull(bf)
bloomFallback[#bloomFallback + 1] = bf
end
end
local topRim = mk("Frame", {
BackgroundColor3 = C.accent,
BackgroundTransparency = 0.45,
BorderSizePixel = 0,
Position = off(24, 0),
Size = UDim2.new(0, S(L.menuW - 48), 0, 1),
ZIndex = 6,
}, root)
local rimGrad = Instance.new("UIGradient")
rimGrad.Rotation = 0
rimGrad.Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0, 1),
NumberSequenceKeypoint.new(0.25, 0.25),
NumberSequenceKeypoint.new(0.5, 0),
NumberSequenceKeypoint.new(0.75, 0.25),
NumberSequenceKeypoint.new(1, 1),
})
rimGrad.Parent = topRim
trackAccent(function(col)
if bloomImg then
bloomImg.ImageColor3 = col
end
if bloomImgTop then
bloomImgTop.ImageColor3 = col
end
for i = 1, #bloomFallback do
bloomFallback[i].BackgroundColor3 = col
end
topRim.BackgroundColor3 = col
end)
end
local windowVpScale = computeViewportFitScale(L.menuW, L.menuH, 12, 16)
local windowAnimScale = 1
local windowAnimDy = 0
local savedRootPos = root.Position
local rootScale = mk("UIScale", { Scale = windowVpScale }, root)
local shadeScale = shade and mk("UIScale", { Scale = windowVpScale }, shade) or nil
if shade then
shade.AnchorPoint = Vector2.new(0.5, 0.5)
shade.Position = UDim2.new(0.5, 0, 0.5, 0)
shade.ZIndex = 1
end
local function applyWindowTransform(animMul, dyPx)
if animMul ~= nil then windowAnimScale = animMul end
if dyPx ~= nil then windowAnimDy = dyPx end
local sc = windowAnimScale * windowVpScale
rootScale.Scale = sc
if shadeScale then shadeScale.Scale = sc end
local p = UDim2.new(
savedRootPos.X.Scale, savedRootPos.X.Offset,
savedRootPos.Y.Scale, savedRootPos.Y.Offset + math.floor(windowAnimDy + 0.5)
)
root.Position = p
if shade then shade.Position = p end
end
local function applyWindowScale(animMul)
applyWindowTransform(animMul, windowAnimDy)
end
local function clampRootPosition()
if not (root and root.Parent) then return end
local vp = viewportSize()
local effW = S(L.menuW) * windowVpScale
local effH = S(L.menuH) * windowVpScale
local pos = savedRootPos
local cx = pos.X.Scale * vp.X + pos.X.Offset
local cy = pos.Y.Scale * vp.Y + pos.Y.Offset
local minX = math.min(vp.X * 0.5, math.max(effW * 0.5 + 6, 48))
local maxX = math.max(vp.X * 0.5, vp.X - math.max(effW * 0.5 + 6, 48))
local topMin = math.max(cachedGuiInset.Y + 6, 12) + effH * 0.5
local botMax = math.max(topMin, vp.Y - effH * 0.5 - 8)
if effW < vp.X - 16 then
minX = math.max(60, effW * 0.5 - 40)
maxX = math.min(vp.X - 60, vp.X - effW * 0.5 + 40)
end
local clampedX = clamp(cx, minX, maxX)
local clampedY = clamp(cy, math.min(vp.Y * 0.5, topMin), math.max(vp.Y * 0.5, botMax))
if math.abs(clampedX - cx) > 0.5 or math.abs(clampedY - cy) > 0.5 then
savedRootPos = UDim2.new(0.5, math.floor(clampedX - vp.X * 0.5 + 0.5), 0.5, math.floor(clampedY - vp.Y * 0.5 + 0.5))
applyWindowTransform(windowAnimScale, windowAnimDy)
end
end
local activePopup = nil
local activePopupOwner = nil
local popupMgr = {}
local hideTooltip = function(_immediate) end
function popupMgr.close(immediate)
hideTooltip(true)
if activePopup then
pcall(activePopup.close, immediate)
activePopup = nil
activePopupOwner = nil
end
end
function popupMgr.closeIf(owner)
if activePopupOwner == owner then
popupMgr.close()
end
end
function popupMgr.toggle(owner, openFn)
local wasSame = (activePopupOwner == owner)
popupMgr.close()
if wasSame then return nil end
local p = openFn()
if p then
activePopup = p
activePopupOwner = owner
end
return p
end
local function pointInGui(guiObj, pos)
if not guiObj or not guiObj.Parent then return false end
local ap, as = guiObj.AbsolutePosition, guiObj.AbsoluteSize
return pos.X >= ap.X and pos.X <= ap.X + as.X
and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y
end
trackConn(UserInput.InputBegan:Connect(function(input)
if not activePopup then return end
local utype = input.UserInputType
if utype ~= Enum.UserInputType.MouseButton1
and utype ~= Enum.UserInputType.MouseButton2
and utype ~= Enum.UserInputType.Touch then
return
end
local pos = (utype == Enum.UserInputType.Touch) and input.Position or getMouseGuiPos()
if pointInGui(activePopup.holder, pos) or pointInGui(activePopup.trigger, pos) then
return
end
popupMgr.close()
end))
local ctx = {
trackConn = trackConn,
registerCleanup = registerCleanup,
trackAccent = trackAccent,
registerHotkey = registerHotkey,
popupMgr = popupMgr,
notifyKeybinds = notifyKeybindsHUD,
}
local head = mk("Frame", {
BackgroundColor3 = C.head,
BorderSizePixel = 0,
Size = size2(L.menuW, L.menuHead),
ZIndex = 3,
}, root)
corner(head, L.menuRound)
mk("Frame", {
BackgroundColor3 = C.head,
BorderSizePixel = 0,
Position = off(0, L.menuHead - L.menuRound),
Size = size2(L.menuW, L.menuRound),
ZIndex = 3,
}, root)
mk("Frame", {
BackgroundColor3 = C.border,
BackgroundTransparency = 0.48,
BorderSizePixel = 0,
Position = off(0, L.menuHead),
Size = UDim2.new(0, S(L.menuW), 0, 1),
ZIndex = 5,
}, root)
local mainHeadGlow = headGlow(root, L.menuW, L.menuHead, L.menuRound, 1.15, 4)
trackAccent(function(col)
headGlowRecolor(mainHeadGlow, col)
end)
local logoHolder = buildLogo(root, 15, 12, 1.15)
label(root, title, 47, 14, 170, 22, {
alpha = A.mainTitle,
title = true,
size = L.fontTitle + 1,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 5,
})
local footerText = cfg.Footer ~= nil and cfg.Footer or "author - @lattescripts"
if footerText ~= "" then
label(root, footerText, 0, L.menuH - 21, L.menuW, 15, {
alpha = 0.56,
size = 11,
xAlign = Enum.TextXAlignment.Center,
yAlign = Enum.TextYAlignment.Center,
z = 5,
})
end
local kittenCfg = {
Enabled      = (cfg.Kitten == nil) or (cfg.Kitten.Enabled ~= false),
File         = (cfg.Kitten and cfg.Kitten.File) or "kitten.png",
SizePct      = (cfg.Kitten and cfg.Kitten.SizePct) or 20,
PopOutX      = (cfg.Kitten and cfg.Kitten.PopOutX) or 0.26,
PopOutY      = (cfg.Kitten and cfg.Kitten.PopOutY) or 0,
Transparency = (cfg.Kitten and cfg.Kitten.Transparency) or 0,
ZIndex       = (cfg.Kitten and cfg.Kitten.ZIndex) or 50,
}
local kittenImg = nil
local function applyKitten()
if not kittenImg then
if not kittenCfg.Enabled then return end
local asset = resolveSharedKittenAsset(kittenCfg.File)
if not asset then return end
kittenImg = mk("ImageButton", {
Name = "LatteKitten",
BackgroundTransparency = 1,
BorderSizePixel = 0,
AutoButtonColor = false,
Image = asset,
AnchorPoint = Vector2.new(0, 1),
ScaleType = Enum.ScaleType.Fit,
ZIndex = kittenCfg.ZIndex,
}, root)
kittenImg.Activated:Connect(function()
playSfx("meow")
end)
end
if not (kittenImg and kittenImg.Parent) then return end
kittenImg.Visible = kittenCfg.Enabled and true or false
local px = math.max(16, math.floor(S(L.menuH) * (kittenCfg.SizePct / 100) + 0.5))
kittenImg.Size = UDim2.fromOffset(px, px)
kittenImg.Position = UDim2.fromOffset(
math.floor(-px * kittenCfg.PopOutX + 0.5),
math.floor(px * kittenCfg.PopOutY + 0.5)
)
kittenImg.ImageTransparency = clamp(kittenCfg.Transparency, 0, 1)
end
task.defer(applyKitten)
local TAB_ICONS = { "cross23", "bolt23", "eye23", "folder23", "gear23", "mouse23" }
local strip = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(0, 0),
Size = size2(L.menuW, L.menuHead),
ZIndex = 4,
}, root)
local CAPSULE_H = 34
local CAPSULE_PAD = 4
local TAB_BTN_H = 26
local TAB_GAP = 4
local TAB_ICON_W = 32
local TAB_Y = (L.menuHead - CAPSULE_H) * 0.5
local tabCapsule = mk("Frame", {
BackgroundColor3 = C.pill,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0),
Position = off(L.menuW * 0.5, TAB_Y),
Size = size2(80, CAPSULE_H),
Visible = false,
ZIndex = 4,
}, strip)
corner(tabCapsule, 10)
stroke(tabCapsule, C.border, 1, 0.42)
local overControlCount = 0
local tabHandles = {}
local activeIndex = 1
local pages = {}
local function layoutTabStrip(animate)
local count = #tabHandles
if count == 0 then
tabCapsule.Visible = false
return
end
tabCapsule.Visible = true
local widths = {}
local totalW = CAPSULE_PAD * 2 + (count - 1) * TAB_GAP
for i = 1, count do
local h = tabHandles[i]
local selected = (i == activeIndex)
local w = TAB_ICON_W
if selected and h.title ~= "" then
local tw = math.min(118, measure(h.title, 12.5, true) / SCALE)
w = 10 + 16 + 6 + tw + 11
end
widths[i] = w
totalW = totalW + w
end
if animate and animationsEnabled then
tween(tabCapsule, { Size = size2(totalW, CAPSULE_H) }, L.motionTab, Enum.EasingStyle.Quint)
else
tabCapsule.Size = size2(totalW, CAPSULE_H)
end
local curX = CAPSULE_PAD
for i = 1, count do
local h = tabHandles[i]
local selected = (i == activeIndex)
local w = widths[i]
local iconSz = selected and 17 or 15
local targetPos = off(curX, CAPSULE_PAD)
local targetSize = size2(w, TAB_BTN_H)
local iconX = selected and (h.title ~= "") and 10 or (w - iconSz) * 0.5
local iconPos = off(iconX, (TAB_BTN_H - iconSz) * 0.5)
local iconSize = size2(iconSz, iconSz)
if animate and animationsEnabled then
tween(h.holder, { Position = targetPos, Size = targetSize }, L.motionTab, Enum.EasingStyle.Quint)
if h.icon then
tween(h.icon.frame, { Position = iconPos, Size = iconSize }, L.motionTab, Enum.EasingStyle.Quint)
end
else
h.holder.Position = targetPos
h.holder.Size = targetSize
if h.icon then
h.icon.frame.Position = iconPos
h.icon.frame.Size = iconSize
end
end
if h.label then
h.label.Visible = selected and (h.title ~= "")
h.label.Size = size2(math.max(0, w - 34), TAB_BTN_H)
end
curX = curX + w + TAB_GAP
end
end
registerFontListener(tabCapsule, function()
layoutTabStrip(false)
end)
local TAB_ICON_OFF_TR = 0.58
local TAB_ICON_HOT_TR = 0.28
local function paintTabs(animate)
local activeIconCol = mixCol(C.accent, C.cream, 0.36)
local lblCol = mixCol(C.icon, C.accent, 0.35)
for i, h in ipairs(tabHandles) do
local selected = (i == activeIndex)
if h.icon then
h.icon.setTint(
selected and activeIconCol or C.icon,
selected and 0 or (h.hovered and TAB_ICON_HOT_TR or TAB_ICON_OFF_TR),
animate
)
end
local pillBg = selected and C.panel or C.fieldHot
local pillTr = selected and 0 or (h.hovered and 0.35 or 1)
local stCol  = selected and mixCol(C.border, C.accent, 0.38) or C.border
local stTr   = selected and 0.30 or 1
if animate then
tween(h.pill, {
BackgroundColor3 = pillBg,
BackgroundTransparency = pillTr,
}, L.motionTab)
tween(h.pillStroke, {
Color = stCol,
Transparency = stTr,
}, L.motionTab)
if h.label then
tween(h.label, {
TextColor3 = lblCol,
TextTransparency = selected and 0.08 or 1,
}, L.motionTab)
end
else
h.pill.BackgroundColor3 = pillBg
h.pill.BackgroundTransparency = pillTr
h.pillStroke.Color = stCol
h.pillStroke.Transparency = stTr
if h.label then
h.label.TextColor3 = lblCol
h.label.TextTransparency = selected and 0.08 or 1
end
end
end
layoutTabStrip(animate)
end
local function selectTab(i)
if not pages[i] then return end
popupMgr.close()
if activeIndex == i then return end
playSfx("tab")
local dir = (i > activeIndex) and 14 or -14
activeIndex = i
paintTabs(true)
for idx, page in ipairs(pages) do
if page.frame then
local show = (idx == i)
page.frame.Visible = show
if show then
if animationsEnabled then
page.frame.Position = off(dir, 0)
tween(page.frame, { Position = off(0, 0) }, L.motionPage, Enum.EasingStyle.Quint)
else
page.frame.Position = off(0, 0)
end
end
end
end
end
local function addTabButton(index, iconName, tabTitle)
local resolvedIcon = resolveTabIcon(iconName, TAB_ICONS[index] or "cross23")
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(CAPSULE_PAD, CAPSULE_PAD),
Size = size2(TAB_ICON_W, TAB_BTN_H),
ClipsDescendants = true,
ZIndex = 5,
}, tabCapsule)
local pill = mk("Frame", {
BackgroundColor3 = C.panel,
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 5,
}, holder)
corner(pill, 7)
local pillStroke = stroke(pill, C.border, 1, 1)
local iconObj = buildIcon(resolvedIcon, holder, C.icon, A.iconOff, 16)
if iconObj then
iconObj.setPosition((TAB_ICON_W - 16) * 0.5, (TAB_BTN_H - 16) * 0.5)
iconObj.frame.ZIndex = 6
end
local lbl = label(holder, tabTitle or "", 31, 0, 60, TAB_BTN_H, {
color = mixCol(C.icon, C.accent, 0.35),
alpha = 1,
title = true,
size = 12.5,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 6,
})
lbl.Visible = false
local hit = mk("TextButton", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AutoButtonColor = false,
Active = true,
Text = "",
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 8,
}, holder)
local handle = {
holder = holder,
hit = hit,
pill = pill,
pillStroke = pillStroke,
icon = iconObj,
label = lbl,
title = tabTitle or "",
index = index,
hovered = false,
}
tabHandles[index] = handle
hit.Activated:Connect(function()
selectTab(index)
end)
hoverBind(hit, function()
overControlCount = overControlCount + 1
handle.hovered = true
if index ~= activeIndex then
playSfx("hover")
if iconObj then iconObj.setTint(C.icon, TAB_ICON_HOT_TR, true) end
tween(pill, { BackgroundColor3 = C.fieldHot, BackgroundTransparency = 0.35 }, L.motionColour)
end
end, function()
overControlCount = math.max(0, overControlCount - 1)
handle.hovered = false
if index ~= activeIndex then
if iconObj then iconObj.setTint(C.icon, TAB_ICON_OFF_TR, true) end
tween(pill, { BackgroundTransparency = 1 }, L.motionColour)
end
end)
paintTabs(false)
return handle
end
local pageArea = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(0, 0),
Size = size2(L.menuW, L.menuH),
ZIndex = 3,
}, root)
local tipHolder = mk("Frame", {
Name = "LatteTooltip",
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = UDim2.fromOffset(0, 0),
Size = size2(180, 32),
Visible = false,
Active = false,
ZIndex = 920,
}, screen)
local tipScale = mk("UIScale", { Scale = 1 }, tipHolder)
local tipShade = shadow(tipHolder, 0, 0, 180, 32, 8, SHADOW_SMALL, C.black, 1, 919)
local tipBg = mk("Frame", {
BackgroundColor3 = C.panel,
BorderSizePixel = 0,
Size = UDim2.fromScale(1, 1),
Active = false,
ZIndex = 920,
}, tipHolder)
corner(tipBg, 8)
local tipStroke = stroke(tipBg, C.border, 1, 0.24)
local tipAccent = mk("Frame", {
BackgroundColor3 = C.accent,
BorderSizePixel = 0,
Position = UDim2.new(0, S(5), 0, S(6)),
Size = UDim2.new(0, math.max(2, math.floor(S(2.5) + 0.5)), 1, -S(12)),
ZIndex = 921,
}, tipBg)
cornerFull(tipAccent)
local tipLbl = label(tipBg, "", 13, 6, 156, 20, {
colour = C.cream,
alpha = A.textOn,
size = 11.5,
wrap = true,
yAlign = Enum.TextYAlignment.Center,
z = 922,
})
trackAccent(function(col)
tipAccent.BackgroundColor3 = col
end)
local tipSeq = 0
local tipOwner = nil
local tipDismissConn = nil
local function stopTipDismiss()
if tipDismissConn then
pcall(tipDismissConn.Disconnect, tipDismissConn)
tipDismissConn = nil
end
end
hideTooltip = function(immediate)
tipSeq = tipSeq + 1
tipOwner = nil
stopTipDismiss()
if not (tipHolder and tipHolder.Parent and tipHolder.Visible) then return end
if immediate or not animationsEnabled then
tipHolder.Visible = false
tipScale.Scale = 1
return
end
local seq = tipSeq
tweenTimed(tipScale, { Scale = 0.94 }, 0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
task.delay(0.12, function()
if seq == tipSeq and tipHolder and tipHolder.Parent then
tipHolder.Visible = false
tipScale.Scale = 1
end
end)
end
registerCleanup(function()
stopTipDismiss()
tipOwner = nil
if tipHolder and tipHolder.Parent then
pcall(tipHolder.Destroy, tipHolder)
end
end)
local function showTooltip(anchorInst, text, isMobileTap)
if not (anchorInst and anchorInst.Parent and tipHolder and tipHolder.Parent) then return end
if type(text) ~= "string" or text == "" then return end
tipSeq = tipSeq + 1
local seq = tipSeq
tipOwner = anchorInst
stopTipDismiss()
local vp = viewportSize()
local maxRefW = math.min(232, math.max(130, math.floor((vp.X - 32) / math.max(SCALE, 0.5)) - 24))
local singleRefW = math.ceil(measure(text, 11.5, false) / math.max(SCALE, 0.01)) + 4
local textRefW = clamp(singleRefW, 64, maxRefW)
local textRefH = math.max(15, descHeight(text, textRefW, 11.5))
local boxRefW = textRefW + 23
local boxRefH = textRefH + 12
tipLbl.Text = text
tipLbl.Size = size2(textRefW, textRefH)
tipHolder.Size = size2(boxRefW, boxRefH)
shadowResize(tipShade, boxRefW, boxRefH)
local boxPxW = S(boxRefW)
local boxPxH = S(boxRefH)
local ap = anchorInst.AbsolutePosition
local as = anchorInst.AbsoluteSize
local gapPx = S(7)
local cx = ap.X + as.X * 0.5 - boxPxW * 0.5
local xPx = clamp(math.floor(cx + 0.5), 8, math.max(8, math.floor(vp.X - boxPxW - 8)))
local minY = math.max(cachedGuiInset.Y + 8, 10)
local yAbove = ap.Y - boxPxH - gapPx
local yBelow = ap.Y + as.Y + gapPx
local yPx
local fromDy
if yAbove >= minY then
yPx = math.floor(yAbove + 0.5)
fromDy = 5
else
yPx = clamp(math.floor(yBelow + 0.5), minY, math.max(minY, math.floor(vp.Y - boxPxH - 8)))
fromDy = -5
end
tipHolder.Visible = true
if animationsEnabled then
tipScale.Scale = 0.94
tipHolder.Position = UDim2.fromOffset(xPx, yPx + fromDy)
tweenTimed(tipScale, { Scale = 1 }, 0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
tweenTimed(tipHolder, { Position = UDim2.fromOffset(xPx, yPx) }, 0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
else
tipScale.Scale = 1
tipHolder.Position = UDim2.fromOffset(xPx, yPx)
end
if isMobileTap then
tipDismissConn = UserInput.InputBegan:Connect(function(inp)
local ut = inp.UserInputType
if ut ~= Enum.UserInputType.Touch and ut ~= Enum.UserInputType.MouseButton1 then return end
local pos = (ut == Enum.UserInputType.Touch) and inp.Position or getMouseGuiPos()
if isPointInFrame(tipBg, pos) or isPointInFrame(anchorInst, pos) then return end
hideTooltip(false)
end)
task.delay(3.8, function()
if seq == tipSeq then
hideTooltip(false)
end
end)
end
end
local function bindWidgetTooltip(frame, tipText, titleText, rowH, rowW)
if not (frame and type(tipText) == "string" and tipText ~= "") then return end
local hoverToken = 0
frame.MouseEnter:Connect(function()
if isTouchPreferred() then return end
hoverToken = hoverToken + 1
local tok = hoverToken
task.delay(0.18, function()
if tok == hoverToken and frame.Parent and open then
showTooltip(frame, tipText, false)
end
end)
end)
frame.MouseLeave:Connect(function()
hoverToken = hoverToken + 1
if tipOwner == frame then
hideTooltip(false)
end
end)
if isTouchEnabled() then
local INFO_SZ = 15
local titleW = (type(titleText) == "string" and titleText ~= "")
and (measure(titleText, L.fontBody, false) / math.max(SCALE, 0.01))
or 0
local maxRight = math.max(24, (rowW or 200) - 66)
local badgeX = clamp(math.floor(titleW + 7), 16, maxRight)
local badgeY = math.floor(math.min(rowH or 18, 22) * 0.5)
local infoBtn = mk("TextButton", {
Name = "TipInfoBtn",
BackgroundColor3 = C.pill,
BackgroundTransparency = 0.12,
BorderSizePixel = 0,
AutoButtonColor = false,
Active = true,
AnchorPoint = Vector2.new(0, 0.5),
Position = UDim2.new(0, S(badgeX), 0, S(badgeY)),
Size = size2(INFO_SZ, INFO_SZ),
Text = "i",
TextColor3 = C.accent,
TextTransparency = 0.08,
ZIndex = 18,
}, frame)
cornerFull(infoBtn)
local infoStroke = stroke(infoBtn, C.accent, 1, 0.45)
applyFont(infoBtn, FACE_TITLE, FONT_ENUM, S(10), true)
trackAccent(function(col)
if infoBtn and infoBtn.Parent then
infoBtn.TextColor3 = col
infoStroke.Color = col
end
end)
infoBtn.Activated:Connect(function()
playSfx("hover")
if tipOwner == infoBtn and tipHolder.Visible then
hideTooltip(false)
else
showTooltip(infoBtn, tipText, true)
end
end)
end
end
local function makeSection(page, tabCfg)
local width = L.panelLeftMax[1] - L.panelLeftMin[1]
local frame = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(0, 0),
Size = size2(width, 100),
ZIndex = 3,
}, page.frame)
local shadeHolder = shadow(frame, 0, 0, width, 100, L.panelRound, SHADOW_PANEL, C.black, 1, 2)
local body = mk("Frame", {
BackgroundColor3 = C.panel,
BorderSizePixel = 0,
Size = size2(width, 100),
ZIndex = 3,
}, frame)
corner(body, L.panelRound)
local bodyStroke = stroke(body, C.border, 1, 0.42)
local headFrame = mk("Frame", {
BackgroundColor3 = C.panelHead,
BorderSizePixel = 0,
Size = size2(width, L.panelHeadH),
ZIndex = 4,
}, body)
corner(headFrame, L.panelRound)
mk("Frame", {
BackgroundColor3 = C.panelHead,
BorderSizePixel = 0,
Position = off(0, L.panelHeadH - L.panelRound),
Size = size2(width, L.panelRound),
ZIndex = 4,
}, body)
mk("Frame", {
BackgroundColor3 = C.border,
BackgroundTransparency = 0.52,
BorderSizePixel = 0,
Position = off(0, L.panelHeadH),
Size = UDim2.new(0, S(width), 0, 1),
ZIndex = 5,
}, body)
local secAccentBar = mk("Frame", {
BackgroundColor3 = C.accent,
BorderSizePixel = 0,
Position = off(12, (L.panelHeadH - 14) / 2),
Size = size2(3, 14),
ZIndex = 6,
}, body)
cornerFull(secAccentBar)
trackAccent(function(col)
if secAccentBar and secAccentBar.Parent then
secAccentBar.BackgroundColor3 = col
end
end)
label(body, tabCfg.Title or "", 22, 0, width - 34, L.panelHeadH, {
alpha = A.title,
title = true,
size = L.fontTitle,
yAlign = Enum.TextYAlignment.Center,
z = 6,
truncate = Enum.TextTruncate.AtEnd,
})
hoverBind(body, function()
tween(bodyStroke, {
Color = mixCol(C.border, C.accent, 0.55),
Transparency = 0.20,
}, L.motionColour)
end, function()
tween(bodyStroke, {
Color = C.border,
Transparency = 0.42,
}, L.motionColour)
end)
local content = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(0, L.panelHeadH),
Size = size2(width, 10),
ClipsDescendants = false,
ZIndex = 5,
}, body)
local contentTopPad = L.firstY - L.panelHeadH
local sec = {
frame = frame,
body = body,
content = content,
width = width,
innerW = width - L.clipL - L.clipR,
cursorY = contentTopPad,
items = {},
widgets = {},
_dead = false,
}
local SUB_PAD_X = 10
local SUB_PAD_Y = 8
local subCards = {}
local function getSubCard(idx)
local card = subCards[idx]
if card and card.Parent then return card end
card = mk("Frame", {
BackgroundColor3 = C.subBg,
BorderSizePixel = 0,
Position = off(L.clipL, contentTopPad),
Size = size2(sec.innerW, 20),
Visible = false,
ZIndex = 3,
}, content)
corner(card, 8)
stroke(card, C.border, 1, 0.55)
subCards[idx] = card
return card
end
local function evalDepends(dep)
if type(dep) == "function" then
local okD, res = pcall(dep)
return okD and (res and true or false) or false
elseif type(dep) == "table" then
if dep.Get then
return dep:Get() and true or false
elseif dep.get then
return dep.get() and true or false
elseif dep[1] and (dep[1].Get or dep[1].get) then
local cur = dep[1].Get and dep[1]:Get() or dep[1].get()
if dep[2] ~= nil then return cur == dep[2] end
return cur and true or false
end
end
return true
end
local function computeRowGeom(c)
local hasDep = (c.DependsOn ~= nil) or (c._indent and c._indent > 0)
local pad = hasDep and SUB_PAD_X or 0
local x = L.clipL + pad
local w = math.max(40, sec.innerW - pad * 2)
return x, w, hasDep
end
function sec:reflow(animate)
local curY = contentTopPad
local runs = {}
local activeRun = nil
for _, item in ipairs(sec.items) do
local vis = item.visible and true or false
if item.frame then
item.frame.Visible = vis
end
if item.descFrame then
item.descFrame.Visible = vis
end
if vis then
if item.isSub then
if not activeRun then
curY = curY + SUB_PAD_Y
activeRun = { y0 = curY - SUB_PAD_Y, y1 = curY }
runs[#runs + 1] = activeRun
end
else
if activeRun then
curY = activeRun.y1 + SUB_PAD_Y + 8
activeRun = nil
end
end
local targetPos = off(item.x, curY)
if item.frame then
if animate and animationsEnabled then
tween(item.frame, { Position = targetPos }, L.motionTab, Enum.EasingStyle.Quint)
else
item.frame.Position = targetPos
end
end
if item.descFrame then
local descPos = off(item.x, curY + item.height + 1)
if animate and animationsEnabled then
tween(item.descFrame, { Position = descPos }, L.motionTab, Enum.EasingStyle.Quint)
else
item.descFrame.Position = descPos
end
end
local rowBottom = curY + item.height + (item.descH > 0 and item.descH + 2 or 0)
if activeRun then
activeRun.y1 = rowBottom
end
curY = rowBottom + item.gap
end
end
if activeRun then
curY = activeRun.y1 + SUB_PAD_Y + 4
end
for i, run in ipairs(runs) do
local card = getSubCard(i)
card.Visible = true
local cPos = off(L.clipL, run.y0)
local cSize = size2(sec.innerW, (run.y1 - run.y0) + SUB_PAD_Y)
if animate and animationsEnabled then
tween(card, { Position = cPos, Size = cSize }, L.motionTab, Enum.EasingStyle.Quint)
else
card.Position = cPos
card.Size = cSize
end
end
for i = #runs + 1, #subCards do
if subCards[i] and subCards[i].Parent then
subCards[i].Visible = false
end
end
sec.cursorY = curY
page.scheduleRelayout(animate)
end
local function measureDesc(c, w, ignoreDesc)
if not ignoreDesc and c.InlineDesc == true and type(c.Desc) == "string" and c.Desc ~= "" then
return descHeight(c.Desc, w, 11)
end
return 0
end
local function descLabel(c, x, w, y, rowH, descH)
if descH <= 0 then return nil end
return label(content, c.Desc, x, y + rowH + 1, w, descH, {
alpha = A.dim, size = 11, wrap = true, z = 5,
})
end
local function registerItem(c, widgetObj, height, gap, x, w, descH, descLbl, handle)
local initVis = (c.Visible ~= false)
if c.DependsOn ~= nil then
initVis = initVis and evalDepends(c.DependsOn)
end
local item = {
frame = widgetObj and widgetObj.frame or nil,
descFrame = descLbl,
isSub = (c.DependsOn ~= nil) or (c._indent and c._indent > 0) or false,
x = x,
w = w,
height = height,
descH = descH or 0,
gap = gap or L.rowBoxNext,
visible = initVis,
}
sec.items[#sec.items + 1] = item
local function setVis(a, b)
local v
if a == handle then v = b else v = a end
local nv = v and true or false
if item.visible == nv then return end
item.visible = nv
sec:reflow(true)
end
local function isVis()
return item.visible
end
if handle then
handle.SetVisible = setVis
handle.setVisible = setVis
handle.IsVisible = isVis
handle.isVisible = isVis
end
if c.DependsOn ~= nil then
local dep = c.DependsOn
local depObj = (type(dep) == "table" and (dep.OnChanged or dep.onChanged)) and dep
or (type(dep) == "table" and type(dep[1]) == "table" and dep[1])
if depObj then
local sub = depObj.OnChanged or depObj.onChanged
if sub then
sub(depObj, function()
local shouldShow = (c.Visible ~= false) and evalDepends(dep)
if item.visible ~= shouldShow then
item.visible = shouldShow
sec:reflow(true)
end
end)
end
end
end
local tipText = (type(c.Tooltip) == "string" and c.Tooltip ~= "") and c.Tooltip
or (c.InlineDesc ~= true and (descH or 0) == 0 and type(c.Desc) == "string" and c.Desc ~= "" and c.Desc)
or nil
if tipText and item.frame and c._isParagraph ~= true then
bindWidgetTooltip(item.frame, tipText, c.Title, height, w)
end
sec:reflow(false)
return handle
end
function sec:Toggle(c)
c = c or {}
local x, w = computeRowGeom(c)
local descH = measureDesc(c, w)
local y = sec.cursorY
local keyCfg = nil
if c.Keybind ~= nil or c.Key ~= nil or c.KeyCallback ~= nil or c.OnKeyChanged ~= nil then
keyCfg = {
value = c.Keybind ~= nil and c.Keybind or c.Key,
onChange = c.KeyCallback or c.OnKeyChanged,
}
end
local lockCfg = (c.Locked ~= nil or c.OnLockedClick ~= nil) and {
locked = c.Locked == true,
onBlocked = c.OnLockedClick,
} or nil
local wd = Widgets.Check(content, x, y, c.Title or "", c.Value, c.Callback, w, ctx, keyCfg, lockCfg)
local dl = descLabel(c, x, w, y, L.checkSize, descH)
local handle
local extra = {
OnChanged = function(a, b)
local fn = (a == nil or type(a) == "function") and a or b
if wd.subscribe and type(fn) == "function" then wd.subscribe(fn) end
end,
}
if wd.getKey then
extra.GetKey = function() return wd.getKey() end
extra.getKey = extra.GetKey
extra.SetKey = function(a, b)
local v
if a == handle then v = b else v = a end
wd.setKey(v)
notifyKeybindsHUD()
end
extra.setKey = extra.SetKey
keybindRegistry[#keybindRegistry + 1] = {
title = c.Title or "",
get = wd.get,
getKey = wd.getKey,
}
if wd.subscribe then
wd.subscribe(notifyKeybindsHUD)
end
notifyKeybindsHUD()
end
handle = makeHandle(wd.get, wd.set, extra)
if wd.setLocked then
local function setLocked(a, b)
local lk
if a == handle then lk = b else lk = a end
wd.setLocked(lk)
end
handle.SetLocked = setLocked
handle.setLocked = setLocked
end
handle.onChanged = handle.OnChanged
registerItem(c, wd, L.checkSize, L.rowCheck - L.checkSize, x, w, descH, dl, handle)
sec.widgets[#sec.widgets + 1] = handle
return handle
end
function sec:Slider(c)
c = c or {}
local val = c.Value
local minV, maxV, def
if type(val) == "table" then
minV = val[1] ~= nil and val[1] or (val.Min ~= nil and val.Min or (c.Min ~= nil and c.Min or 0))
maxV = val[2] ~= nil and val[2] or (val.Max ~= nil and val.Max or (c.Max ~= nil and c.Max or 100))
def  = val[3] ~= nil and val[3] or (val.Default ~= nil and val.Default or (c.Default ~= nil and c.Default or minV))
else
minV = c.Min ~= nil and c.Min or 0
maxV = c.Max ~= nil and c.Max or 100
def  = tonumber(val) or c.Default or minV
end
local x, w = computeRowGeom(c)
local descH = measureDesc(c, w)
local y = sec.cursorY
local wd = Widgets.Slider(content, x, y, w, c.Title or "",
def, minV, maxV, c.Step, c.Callback, c.Format, ctx)
local dl = descLabel(c, x, w, y, L.rowSliderTrack + L.sliderH, descH)
local handle = makeHandle(wd.get, wd.set)
registerItem(c, wd, L.rowSliderTrack + L.sliderH, L.rowSliderNext - L.sliderH, x, w, descH, dl, handle)
sec.widgets[#sec.widgets + 1] = handle
return handle
end
function sec:Dropdown(c)
c = c or {}
local x, w = computeRowGeom(c)
local descH = measureDesc(c, w)
local y = sec.cursorY
local wd = Widgets.Dropdown(content, page.menuRoot, x, y, w,
c.Title or "", c.Values or {}, c.Value, c.Callback, ctx)
local dl = descLabel(c, x, w, y, L.rowComboBox + L.comboH, descH)
local handle
local function doSetValues(a, b, d)
local list, sel
if a == handle then list, sel = b, d else list, sel = a, b end
if wd.setValues then wd.setValues(list, sel) end
end
handle = makeHandle(wd.get, wd.set, {
SetValues = doSetValues,
setValues = doSetValues,
})
registerItem(c, wd, L.rowComboBox + L.comboH, L.rowComboNext - L.comboH, x, w, descH, dl, handle)
sec.widgets[#sec.widgets + 1] = handle
return handle
end
function sec:MultiDropdown(c)
c = c or {}
local x, w = computeRowGeom(c)
local descH = measureDesc(c, w)
local y = sec.cursorY
local wd = Widgets.MultiDropdown(content, page.menuRoot, x, y, w,
c.Title or "", c.Values or {}, c.Selected or c.Value, c.Callback, ctx)
local dl = descLabel(c, x, w, y, L.rowComboBox + L.comboH, descH)
local handle = makeHandle(wd.get, wd.set)
registerItem(c, wd, L.rowComboBox + L.comboH, L.rowComboNext - L.comboH, x, w, descH, dl, handle)
sec.widgets[#sec.widgets + 1] = handle
return handle
end
function sec:Keybind(c)
c = c or {}
local x, w = computeRowGeom(c)
local descH = measureDesc(c, w)
local y = sec.cursorY
local wd = Widgets.Keybind(content, x, y, w, c.Title or "", c.Value, c.Callback, ctx)
local dl = descLabel(c, x, w, y, L.rowKeybind - 6, descH)
local handle = makeHandle(wd.get, wd.set)
registerItem(c, wd, L.rowKeybind - 6, 6, x, w, descH, dl, handle)
sec.widgets[#sec.widgets + 1] = handle
return handle
end
function sec:Button(c)
c = c or {}
local x, w = computeRowGeom(c)
local descH = measureDesc(c, w)
local y = sec.cursorY
local lockCfg = (c.Locked ~= nil or c.OnLockedClick ~= nil) and {
locked = c.Locked == true,
onBlocked = c.OnLockedClick,
} or nil
local wd = Widgets.Button(content, x, y, w, c.Title or "", c.Callback, ctx, lockCfg)
local dl = descLabel(c, x, w, y, L.comboH, descH)
local handle = { height = L.comboH }
if wd.setLocked then
local function setLocked(a, b)
local lk
if a == handle then lk = b else lk = a end
wd.setLocked(lk)
end
handle.SetLocked = setLocked
handle.setLocked = setLocked
end
registerItem(c, wd, L.comboH, L.rowBoxNext, x, w, descH, dl, handle)
return handle
end
function sec:Paragraph(c)
c = c or {}
c._isParagraph = true
local x, w = computeRowGeom(c)
local h = 18 + descHeight(c.Desc, w, 11)
local y = sec.cursorY
local wd = Widgets.Paragraph(content, x, y, w, c.Title or "", c.Desc)
local handle = { height = h }
registerItem(c, wd, h, L.rowBoxNext, x, w, 0, nil, handle)
return handle
end
function sec:StatGrid(c)
c = c or {}
local x, w = computeRowGeom(c)
local y = sec.cursorY
local wd = Widgets.StatGrid(content, x, y, w, c.Items or c)
local handle = { height = wd.height }
local function doSet(a, b, d)
local k, v
if a == handle then k, v = b, d else k, v = a, b end
if wd.set then wd.set(k, v) end
end
handle.Set = doSet
handle.set = doSet
registerItem(c, wd, wd.height, L.rowBoxNext, x, w, 0, nil, handle)
return handle
end
function sec:Colorpicker(c)
c = c or {}
local x, w = computeRowGeom(c)
local descH = measureDesc(c, w)
local y = sec.cursorY
local wd = Widgets.Colorpicker(content, page.menuRoot, x, y, w,
c.Title or "", c.Default or c.Value or C.accent, c.Callback, ctx)
local dl = descLabel(c, x, w, y, L.checkSize, descH)
local handle = makeHandle(wd.get, wd.set, { close = wd.close })
registerItem(c, wd, L.checkSize, L.rowCheck - L.checkSize, x, w, descH, dl, handle)
sec.widgets[#sec.widgets + 1] = handle
return handle
end
function sec:Curve(c)
c = c or {}
local x, w = computeRowGeom(c)
local descH = measureDesc(c, w)
local y = sec.cursorY
local wd = Widgets.Curve(content, page.menuRoot, x, y, w, c.Title or "", {
x0 = c.X0, v0 = c.V0, x1 = c.X1, v1 = c.V1, mode = c.Mode, onChange = c.Callback,
}, ctx)
local dl = descLabel(c, x, w, y, L.curveH, descH)
local handle = makeHandle(wd.get, wd.set, { redraw = wd.redraw })
registerItem(c, wd, L.curveH, L.rowBoxNext, x, w, descH, dl, handle)
sec.widgets[#sec.widgets + 1] = handle
return handle
end
function sec:Input(c)
c = c or {}
local x, w = computeRowGeom(c)
local descH = measureDesc(c, w)
local y = sec.cursorY
local wd = Widgets.Input(content, x, y, w, c.Placeholder, c.Value, c.Callback, ctx)
local dl = descLabel(c, x, w, y, L.comboH, descH)
local handle = makeHandle(wd.get, wd.set)
registerItem(c, wd, L.comboH, L.rowBoxNext, x, w, descH, dl, handle)
sec.widgets[#sec.widgets + 1] = handle
return handle
end
function sec:SelectRow(c)
c = c or {}
local x, w = computeRowGeom(c)
local descH = measureDesc(c, w)
local y = sec.cursorY
local wd = Widgets.SelectRow(content, x, y, w, c.Title or "", c.Value, c.Callback, ctx)
local dl = descLabel(c, x, w, y, L.comboH, descH)
local handle = makeHandle(wd.get, wd.set, {
OnChanged = function(a, b)
local fn = (a == nil or type(a) == "function") and a or b
if wd.subscribe and type(fn) == "function" then wd.subscribe(fn) end
end,
})
handle.onChanged = handle.OnChanged
registerItem(c, wd, L.comboH, L.rowBoxNext, x, w, descH, dl, handle)
sec.widgets[#sec.widgets + 1] = handle
return handle
end
function sec:PlayerList(c)
c = c or {}
local x, w = computeRowGeom(c)
local h = c.Height or 270
local descH = measureDesc(c, w)
local y = sec.cursorY
local wd = Widgets.PlayerList(content, x, y, w, h, c, ctx)
local dl = descLabel(c, x, w, y, h, descH)
local handle = makeHandle(wd.get, wd.set, {
Destroy = function()
if wd.destroy then wd.destroy() end
end,
})
registerItem(c, wd, h, L.rowBoxNext, x, w, descH, dl, handle)
sec.widgets[#sec.widgets + 1] = handle
return handle
end
function sec:Plus(c)
c = c or {}
local x, w = computeRowGeom(c)
local y = sec.cursorY
local wd = Widgets.Plus(content, x + w - 14, y, c.Callback)
local handle = { height = 15 }
registerItem(c, wd, 15, L.rowBoxNext, x + w - 14, 14, 0, nil, handle)
return handle
end
function sec:DependencyGroup(dep)
local proxy = {}
local methods = {
"Toggle", "Slider", "Dropdown", "MultiDropdown", "Keybind",
"Button", "Paragraph", "Colorpicker", "Curve", "Input",
"SelectRow", "Plus",
}
for _, m in ipairs(methods) do
proxy[m] = function(_, cfg_)
local copy = {}
if type(cfg_) == "table" then
for k, v in pairs(cfg_) do copy[k] = v end
end
if copy.DependsOn == nil then copy.DependsOn = dep end
return sec[m](sec, copy)
end
end
return proxy
end
sec.Sub = sec.DependencyGroup
function sec:finish(animate)
local contentH = math.max(sec.cursorY, contentTopPad)
local bodyH = L.panelHeadH + contentH + 10
if animate and animationsEnabled then
tween(sec.frame, { Size = size2(width, bodyH) }, L.motionTab, Enum.EasingStyle.Quint)
tween(sec.body, { Size = size2(width, bodyH) }, L.motionTab, Enum.EasingStyle.Quint)
sec.content.Size = size2(width, contentH)
shadowResize(shadeHolder, width, bodyH)
else
sec.frame.Size = size2(width, bodyH)
sec.body.Size = size2(width, bodyH)
sec.content.Size = size2(width, contentH)
shadowResize(shadeHolder, width, bodyH)
end
return bodyH
end
return sec
end
local COL_PAD = 8
local COL_X = { L.panelLeftMin[1] - COL_PAD, L.panelRightMin[1] - COL_PAD }
local COL_TOP = L.panelLeftMin[2] - COL_PAD
local COL_W = L.panelLeftMax[1] - L.panelLeftMin[1]
local COL_H = (L.panelLeftMax[2] - L.panelLeftMin[2]) + COL_PAD * 2
local function makeTab(tabCfg, index)
local pageFrame = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = size2(L.menuW, L.menuH),
Visible = (index == activeIndex),
ZIndex = 3,
}, pageArea)
local relayoutQueued = false
local relayoutAnimate = false
local page = {
frame = pageFrame,
title = tabCfg.Title or "",
sections = {},
menuRoot = root,
columns = {},
}
function page.scheduleRelayout(animate)
if animate then relayoutAnimate = true end
if relayoutQueued then return end
relayoutQueued = true
task.defer(function()
local doAnim = relayoutAnimate
relayoutQueued = false
relayoutAnimate = false
if not pageFrame.Parent then return end
local heights = {}
for i, s in ipairs(page.sections) do
heights[i] = s:finish(doAnim)
end
local leftY, rightY = COL_PAD, COL_PAD
for i, s in ipairs(page.sections) do
local h = heights[i]
if not s._colIndex then
s._colIndex = (leftY <= rightY) and 1 or 2
end
local useLeft = (s._colIndex == 1)
local col = page.columns[s._colIndex]
local y = useLeft and leftY or rightY
local firstPlace = (s.frame.Parent ~= col)
s.frame.Parent = col
local targetPos = off(COL_PAD, y)
if doAnim and not firstPlace and animationsEnabled then
tween(s.frame, { Position = targetPos }, L.motionTab, Enum.EasingStyle.Quint)
else
s.frame.Position = targetPos
end
if useLeft then
leftY = leftY + h + 12
else
rightY = rightY + h + 12
end
end
page.columns[1].CanvasSize = UDim2.new(0, 0, 0, S(math.max(leftY + COL_PAD, COL_H)))
page.columns[2].CanvasSize = UDim2.new(0, 0, 0, S(math.max(rightY + COL_PAD, COL_H)))
end)
end
for i = 1, 2 do
local col = mk("ScrollingFrame", {
Name = "Col" .. i,
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(COL_X[i], COL_TOP),
Size = size2(COL_W + COL_PAD * 2, COL_H),
CanvasSize = UDim2.new(0, 0, 0, 0),
ScrollBarThickness = math.max(2, S(isTouchEnabled() and 5 or 3)),
ScrollBarImageColor3 = C.icon,
ScrollBarImageTransparency = 0.65,
ScrollingDirection = Enum.ScrollingDirection.Y,
ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
ClipsDescendants = true,
ZIndex = 3,
}, pageFrame)
col:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
popupMgr.close()
end)
page.columns[i] = col
end
local tab = {}
function tab:Section(c)
local sec = makeSection(page, c or {})
page.sections[#page.sections + 1] = sec
page.scheduleRelayout()
return sec
end
function tab:show(v)
pageFrame.Visible = v and true or false
end
pages[index] = page
addTabButton(index, tabCfg.Icon, tabCfg.Title)
return tab
end
local dragging = false
local dragTouch = nil
local dragStart, startPos
local winDragC1, winDragC2 = nil, nil
local function stopWinDrag()
dragging = false
dragTouch = nil
if winDragC1 then pcall(winDragC1.Disconnect, winDragC1); winDragC1 = nil end
if winDragC2 then pcall(winDragC2.Disconnect, winDragC2); winDragC2 = nil end
end
registerCleanup(stopWinDrag)
local headHit = mk("TextButton", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AutoButtonColor = false,
Active = true,
Text = "",
Size = size2(L.menuW, L.menuHead),
ZIndex = 2,
}, head)
headHit.InputBegan:Connect(function(input)
if overControlCount > 0 then return end
local ut = input.UserInputType
if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
stopWinDrag()
dragging = true
startPos = savedRootPos
if ut == Enum.UserInputType.Touch then
dragTouch = input
dragStart = Vector2.new(input.Position.X, input.Position.Y)
else
dragStart = UserInput:GetMouseLocation()
end
winDragC1 = UserInput.InputChanged:Connect( function(inp)
if not dragging or not root.Parent then stopWinDrag() return end
local now
if dragTouch then
if inp.UserInputType ~= Enum.UserInputType.Touch or inp ~= dragTouch then return end
now = Vector2.new(inp.Position.X, inp.Position.Y)
elseif inp.UserInputType == Enum.UserInputType.MouseMovement then
now = UserInput:GetMouseLocation()
else
return
end
local dx = math.floor(now.X - dragStart.X + 0.5)
local dy = math.floor(now.Y - dragStart.Y + 0.5)
savedRootPos = UDim2.new(
startPos.X.Scale, startPos.X.Offset + dx,
startPos.Y.Scale, startPos.Y.Offset + dy
)
applyWindowTransform(windowAnimScale, 0)
clampRootPosition()
end)
winDragC2 = UserInput.InputEnded:Connect(function(inp)
if not dragging then stopWinDrag() return end
if dragTouch then
if inp.UserInputType == Enum.UserInputType.Touch and inp == dragTouch then
stopWinDrag()
end
elseif inp.UserInputType == Enum.UserInputType.MouseButton1 then
stopWinDrag()
end
end)
end)
local setOpen
local closePill = mk("Frame", {
BackgroundColor3 = C.red,
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(L.menuW - 40, (L.menuHead - 28) * 0.5),
Size = size2(28, 28),
ZIndex = 8,
}, head)
corner(closePill, 8)
local closeHitPad = isTouchEnabled() and 4 or 0
local closeHit = hitArea(head, L.menuW - 40 - closeHitPad, (L.menuHead - 28) * 0.5 - closeHitPad, 28 + closeHitPad * 2, 28 + closeHitPad * 2, 9)
local closeIcon = buildIcon("xmark15", closePill, C.icon, A.iconOff, 15)
if closeIcon then
closeIcon.frame.AnchorPoint = Vector2.new(0.5, 0.5)
closeIcon.frame.Position = UDim2.new(0.5, 0, 0.5, 0)
closeIcon.frame.ZIndex = 10
end
hoverBind(closeHit, function()
overControlCount = overControlCount + 1
tween(closePill, { BackgroundTransparency = 0.84 }, L.motionColour)
if closeIcon then closeIcon.setTint(C.red, 0.05, true) end
end, function()
overControlCount = math.max(0, overControlCount - 1)
tween(closePill, { BackgroundTransparency = 1 }, L.motionColour)
if closeIcon then closeIcon.setTint(C.icon, A.iconOff, true) end
end)
closeHit.Activated:Connect(function()
setOpen(false)
end)
local blurEnabled = (cfg.Blur ~= false)
local blurTargetSize = tonumber(cfg.BlurSize) or 14
local blurEffect = nil
local initialBlurLevel = 0
if Lighting then
pcall(function()
local old = Lighting:FindFirstChild("LatteUIBlur")
if old and old:IsA("BlurEffect") then
blurEffect = old
if old.Enabled and blurTargetSize > 0 then
initialBlurLevel = clamp(old.Size / blurTargetSize, 0, 1)
end
else
if old then old:Destroy() end
local b = Instance.new("BlurEffect")
b.Name = "LatteUIBlur"
b.Size = 0
b.Enabled = false
b.Parent = Lighting
blurEffect = b
end
end)
end
local backdropDim = mk("Frame", {
Name = "LatteBackdropDim",
BackgroundColor3 = Color3.fromRGB(28, 21, 16),
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
Visible = false,
Active = false,
ZIndex = 0,
}, screen)
local DIM_TARGET_ALPHA = 0.87
local function applyBackdropLevel(level)
local l = clamp(level or 0, 0, 1)
local active = blurEnabled and l > 0.01
if blurEffect and blurEffect.Parent then
blurEffect.Enabled = active
blurEffect.Size = active and (blurTargetSize * l) or 0
end
if backdropDim and backdropDim.Parent then
backdropDim.Visible = active
backdropDim.BackgroundTransparency = 1 - (1 - DIM_TARGET_ALPHA) * l
end
end
local hintEnabled = (cfg.Hint ~= nil) and (cfg.Hint and true or false) or (not isMobileOnly())
local toggleKey = Enum.KeyCode.RightShift
local open = true
local TAP_CAP_BY_LANG = {
ru = "Нажать",
ua = "Торкнутися",
en = "Tap",
}
local function formatHintKey(k)
if isMobileOnly() then
return TAP_CAP_BY_LANG[CURRENT_LANG] or TAP_CAP_BY_LANG.ru
end
local raw = (typeof(k) == "EnumItem" and k.Name) or tostring(k or "RightShift")
local prettyMap = {
RightShift = "RShift",
LeftShift = "LShift",
RightControl = "RCtrl",
LeftControl = "LCtrl",
RightAlt = "RAlt",
LeftAlt = "LAlt",
Insert = "Ins",
Delete = "Del",
}
return prettyMap[raw] or raw
end
local hintHolder = mk("Frame", {
Name = "LatteHintPill",
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 1),
Position = UDim2.new(0.5, 0, 1, -S(26)),
Size = size2(240, 32),
Visible = false,
ZIndex = 25,
}, screen)
local hintScale = mk("UIScale", { Scale = 1 }, hintHolder)
local hintShade = shadow(hintHolder, 0, 0, 240, 32, 10, SHADOW_SMALL, C.black, 1, 24)
local hintBg = mk("Frame", {
BackgroundColor3 = C.panel,
BackgroundTransparency = 0.04,
BorderSizePixel = 0,
Size = size2(240, 32),
ZIndex = 25,
}, hintHolder)
corner(hintBg, 10)
local hintStroke = stroke(hintBg, C.border, 1, 0.34)
local hintBadge = mk("Frame", {
BackgroundColor3 = C.accent,
BackgroundTransparency = 0.82,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0, 0.5),
Position = UDim2.new(0, S(7), 0.5, 0),
Size = size2(20, 20),
ZIndex = 26,
}, hintBg)
cornerFull(hintBadge)
local hintBadgeStroke = stroke(hintBadge, C.accent, 1, 0.55)
local hintInfoIcon = buildIcon("info15", hintBadge, C.accent, 0.04, 13)
if hintInfoIcon then
hintInfoIcon.frame.AnchorPoint = Vector2.new(0.5, 0.5)
hintInfoIcon.frame.Position = UDim2.new(0.5, 0, 0.5, 0)
hintInfoIcon.frame.ZIndex = 27
end
local HINT_TEXT_BY_LANG = {
ru = "Скрыть меню",
ua = "Приховати меню",
en = "Hide menu",
}
local HINT_UNBIND_BY_LANG = {
ru = "Отключить бинд",
ua = "Вимкнути бінд",
en = "Unbind",
}
local function isBindingNow()
return keybindListeningCount > 0
end
local function getHintPrefix()
if isBindingNow() then
return HINT_UNBIND_BY_LANG[CURRENT_LANG] or HINT_UNBIND_BY_LANG.ru
end
return HINT_TEXT_BY_LANG[CURRENT_LANG] or HINT_TEXT_BY_LANG.ru
end
local function getHintKeyCapLabel()
if isBindingNow() then
return "Backspace"
end
return formatHintKey(toggleKey)
end
local hintText = label(hintBg, getHintPrefix(), 34, -3, 120, 32, {
alpha = A.text,
size = 12.5,
yAlign = Enum.TextYAlignment.Center,
z = 27,
})
local hintKeyCap = mk("Frame", {
BackgroundColor3 = C.field,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0, 0.5),
Position = UDim2.new(0, S(148), 0.5, 0),
Size = size2(56, 20),
ZIndex = 26,
}, hintBg)
corner(hintKeyCap, 6)
local hintKeyStroke = stroke(hintKeyCap, C.border, 1, 0.36)
local hintKeyLbl = label(hintKeyCap, formatHintKey(toggleKey), 0, -2.5, 56, 20, {
alpha = A.title,
title = true,
size = 11.5,
xAlign = Enum.TextXAlignment.Center,
yAlign = Enum.TextYAlignment.Center,
z = 27,
})
local hintHit = hitArea(hintBg, 0, 0, 240, 32, 28)
local hintBaseW = 240
local function getHintFitScale()
local vp = viewportSize()
local availW = math.max(180, vp.X - 28)
return clamp(availW / math.max(1, S(hintBaseW)), 0.65, 1)
end
local function layoutHintPill()
local prefix = getHintPrefix()
hintText.Text = prefix
local kStr = getHintKeyCapLabel()
hintKeyLbl.Text = kStr
local textW = measure(prefix, 12.5, false) / SCALE
local keyW = math.max(44, (measure(kStr, 11.5, true) / SCALE) + 16)
local totalW = 34 + textW + 10 + keyW + 9
hintBaseW = totalW
hintHolder.Size = size2(totalW, 32)
hintBg.Size = size2(totalW, 32)
hintHit.Size = size2(totalW, 32)
hintText.Size = size2(textW + 4, 32)
hintKeyCap.Position = UDim2.new(0, S(34 + textW + 10), 0.5, 0)
hintKeyCap.Size = size2(keyW, 20)
hintKeyLbl.Size = size2(keyW, 20)
shadowResize(hintShade, totalW, 32)
hintScale.Scale = getHintFitScale()
end
local hintAnimSeq = 0
local function hintShownPos()
return UDim2.new(0.5, 0, 1, -S(26))
end
local function hintBelowPos()
return UDim2.new(0.5, 0, 1, S(64))
end
local function refreshHintForBind()
if not (hintHolder and hintHolder.Parent) then return end
if not (hintHolder.Visible and hintEnabled and open) then
layoutHintPill()
return
end
if not animationsEnabled then
layoutHintPill()
hintHolder.Position = hintShownPos()
return
end
hintAnimSeq += 1
local seq = hintAnimSeq
tweenTimed(hintHolder, { Position = hintBelowPos() }, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
task.delay(0.17, function()
if seq ~= hintAnimSeq then return end
if not (hintHolder and hintHolder.Parent) then return end
layoutHintPill()
if not (hintEnabled and open) then return end
hintHolder.Position = hintBelowPos()
tweenTimed(hintHolder, { Position = hintShownPos() }, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
end)
end
layoutHintPill()
registerFontListener(hintHolder, layoutHintPill)
hintStateListeners[#hintStateListeners + 1] = refreshHintForBind
if registerCleanup then
registerCleanup(function()
for i = #hintStateListeners, 1, -1 do
if hintStateListeners[i] == refreshHintForBind then
table.remove(hintStateListeners, i)
end
end
end)
end
trackAccent(function(col)
hintBadge.BackgroundColor3 = col
hintBadgeStroke.Color = col
if hintInfoIcon then hintInfoIcon.setTint(col, 0.04, false) end
end)
hoverBind(hintHit, function()
playSfx("hover")
tween(hintStroke, { Color = C.accent, Transparency = 0.18 }, L.motionColour)
tween(hintKeyCap, { BackgroundColor3 = C.fieldHot }, L.motionColour)
tween(hintText, { TextTransparency = A.textOn }, L.motionColour)
end, function()
tween(hintStroke, { Color = C.border, Transparency = 0.34 }, L.motionColour)
tween(hintKeyCap, { BackgroundColor3 = C.field }, L.motionColour)
tween(hintText, { TextTransparency = A.text }, L.motionColour)
end)
activeHintFrame = hintBg
if registerCleanup then
registerCleanup(function()
if activeHintFrame == hintBg then
activeHintFrame = nil
end
end)
end
hintHit.Activated:Connect(function()
if isBindingNow() then
if type(activeUnbindFn) == "function" then
pcall(activeUnbindFn)
end
return
end
setOpen(false)
end)
local function syncHintVisibility(show, animate)
hintAnimSeq += 1
local seq = hintAnimSeq
local shouldShow = hintEnabled and show
local targetSc = getHintFitScale()
hintScale.Scale = targetSc
if not shouldShow then
if animate and animationsEnabled and hintHolder.Visible then
tweenTimed(hintHolder, { Position = UDim2.new(0.5, 0, 1, S(24)) }, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
task.delay(0.17, function()
if seq == hintAnimSeq and not (hintEnabled and open) and hintHolder and hintHolder.Parent then
hintHolder.Visible = false
end
end)
else
hintHolder.Visible = false
end
return
end
hintHolder.Visible = true
if animate and animationsEnabled then
hintHolder.Position = UDim2.new(0.5, 0, 1, S(20))
tweenTimed(hintHolder, { Position = hintShownPos() }, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
else
hintHolder.Position = hintShownPos()
end
end
local mobileBtnExplicit = (cfg.MobileButton ~= nil)
local mobileBtnEnabled = mobileBtnExplicit and (cfg.MobileButton and true or false) or isTouchPreferred()
local FAB_SIZE = 46
local fabHolder = mk("Frame", {
Name = "LatteMobileToggle",
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0, 0),
Position = UDim2.new(0, 14, 0.5, -math.floor(FAB_SIZE * 0.5)),
Size = UDim2.fromOffset(FAB_SIZE, FAB_SIZE),
Visible = mobileBtnEnabled,
ZIndex = 35,
}, screen)
local fabScale = mk("UIScale", { Scale = 1 }, fabHolder)
local fabShade = mk("Frame", {
BackgroundColor3 = C.black,
BackgroundTransparency = 0.84,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.new(0.5, 0, 0.5, 2),
Size = UDim2.fromOffset(FAB_SIZE + 6, FAB_SIZE + 6),
ZIndex = 34,
}, fabHolder)
cornerFull(fabShade)
local fabBg = mk("Frame", {
BackgroundColor3 = C.panel,
BackgroundTransparency = 0.04,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 35,
}, fabHolder)
cornerFull(fabBg)
local fabStroke = stroke(fabBg, C.accent, 1.5, 0.25)
local fabLogo = buildLogo(fabBg, 0, 0, 1.15)
if fabLogo then
fabLogo.AnchorPoint = Vector2.new(0.5, 0.5)
fabLogo.Position = UDim2.new(0.5, 0, 0.5, -1)
fabLogo.ZIndex = 36
for _, ch in ipairs(fabLogo:GetChildren()) do
if ch:IsA("GuiObject") then ch.ZIndex = 37 end
end
end
local fabHit = mk("TextButton", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AutoButtonColor = false,
Active = true,
Text = "",
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 38,
}, fabBg)
local function clampFabPosition()
if not (fabHolder and fabHolder.Parent) then return end
local vp = viewportSize()
local pos = fabHolder.Position
local x = clamp(pos.X.Scale * vp.X + pos.X.Offset, 8, math.max(8, vp.X - FAB_SIZE - 8))
local minY = math.max(cachedGuiInset.Y + 8, 12)
local y = clamp(pos.Y.Scale * vp.Y + pos.Y.Offset, minY, math.max(minY, vp.Y - FAB_SIZE - 12))
fabHolder.Position = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
end
clampFabPosition()
local function paintFabState()
if not (fabStroke and fabStroke.Parent) then return end
tween(fabStroke, {
Color = open and C.accent or C.border,
Transparency = open and 0.18 or 0.32,
}, L.motionColour)
tween(fabBg, {
BackgroundTransparency = open and 0.04 or 0.12,
}, L.motionColour)
end
trackAccent(function(col)
if fabLogo then paintLogo(fabLogo) end
if open and fabStroke and fabStroke.Parent then
fabStroke.Color = col
end
end)
local fabDragging = false
local fabTouch = nil
local fabC1, fabC2 = nil, nil
local function stopFabDrag()
fabDragging = false
fabTouch = nil
if fabC1 then pcall(fabC1.Disconnect, fabC1); fabC1 = nil end
if fabC2 then pcall(fabC2.Disconnect, fabC2); fabC2 = nil end
end
registerCleanup(stopFabDrag)
fabHit.InputBegan:Connect(function(input)
local ut = input.UserInputType
if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
stopFabDrag()
fabDragging = true
local moved = false
local startPtr = (ut == Enum.UserInputType.Touch)
and Vector2.new(input.Position.X, input.Position.Y)
or UserInput:GetMouseLocation()
if ut == Enum.UserInputType.Touch then fabTouch = input end
local vp = viewportSize()
local startX = fabHolder.Position.X.Scale * vp.X + fabHolder.Position.X.Offset
local startY = fabHolder.Position.Y.Scale * vp.Y + fabHolder.Position.Y.Offset
tween(fabScale, { Scale = 0.92 }, L.motionCheck, Enum.EasingStyle.Quad)
fabC1 = UserInput.InputChanged:Connect( function(inp)
if not fabDragging or not fabHolder.Parent then stopFabDrag() return end
local nowPtr
if fabTouch then
if inp.UserInputType ~= Enum.UserInputType.Touch or inp ~= fabTouch then return end
nowPtr = Vector2.new(inp.Position.X, inp.Position.Y)
elseif inp.UserInputType == Enum.UserInputType.MouseMovement then
nowPtr = UserInput:GetMouseLocation()
else
return
end
local dx = nowPtr.X - startPtr.X
local dy = nowPtr.Y - startPtr.Y
if not moved and (dx * dx + dy * dy) >= 100 then
moved = true
end
if moved then
local v = viewportSize()
local nx = clamp(startX + dx, 8, math.max(8, v.X - FAB_SIZE - 8))
local minY = math.max(cachedGuiInset.Y + 8, 12)
local ny = clamp(startY + dy, minY, math.max(minY, v.Y - FAB_SIZE - 12))
fabHolder.Position = UDim2.fromOffset(math.floor(nx + 0.5), math.floor(ny + 0.5))
end
end)
fabC2 = UserInput.InputEnded:Connect(function(inp)
if not fabDragging then stopFabDrag() return end
if fabTouch then
if inp.UserInputType ~= Enum.UserInputType.Touch or inp ~= fabTouch then return end
elseif inp.UserInputType ~= Enum.UserInputType.MouseButton1 then
return
end
stopFabDrag()
tween(fabScale, { Scale = 1 }, L.motionCheck, Enum.EasingStyle.Back)
if not moved and setOpen then
setOpen(not open)
end
end)
end)
local vpConn = nil
local function onViewportChanged()
if not (screen and screen.Parent) then return end
refreshGuiInset()
windowVpScale = computeViewportFitScale(L.menuW, L.menuH, 12, 16)
applyWindowScale(windowAnimScale)
clampRootPosition()
clampFabPosition()
if hintHolder and hintHolder.Parent then
hintScale.Scale = getHintFitScale()
end
end
local function bindCameraViewport()
if vpConn then pcall(vpConn.Disconnect, vpConn); vpConn = nil end
local cam = Workspace.CurrentCamera
if cam then
vpConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(onViewportChanged)
end
onViewportChanged()
end
bindCameraViewport()
trackConn(Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCameraViewport))
pcall(function()
trackConn(UserInput:GetPropertyChangedSignal("PreferredInput"):Connect(function()
if not (screen and screen.Parent) then return end
if not mobileBtnExplicit then
mobileBtnEnabled = isTouchPreferred()
if fabHolder and fabHolder.Parent then
fabHolder.Visible = mobileBtnEnabled
if mobileBtnEnabled then clampFabPosition() end
end
end
layoutHintPill()
end))
end)
registerCleanup(function()
if vpConn then pcall(vpConn.Disconnect, vpConn); vpConn = nil end
end)
local FADE_OPEN_DUR  = 0.22
local FADE_CLOSE_DUR = 0.16
local introActive = false
local fadeConn = nil
local function stopFade()
if fadeConn then
pcall(fadeConn.Disconnect, fadeConn)
fadeConn = nil
end
end
local function startFade(fromAlpha, toAlpha, _fromScale, _toScale, dur, hideAfter, keepBlur)
if hideAfter and not open then
hideTooltip(true)
end
stopFade()
local fromBlur = keepBlur and 1 or (1 - fromAlpha)
local toBlur = keepBlur and 1 or (1 - toAlpha)
local opening = (toAlpha < fromAlpha)
local fromDy = opening and S(20) or windowAnimDy
local toDy = opening and 0 or S(16)
if not animationsEnabled then
applyWindowTransform(1, 0)
local vis = not (hideAfter and not open)
stage.Visible = vis
if root  then root.Visible  = vis end
if shade then shade.Visible = vis end
applyBackdropLevel(vis and 1 or 0)
return
end
stage.Visible = true
if root  then root.Visible  = true end
if shade then shade.Visible = true end
applyWindowTransform(1, fromDy)
applyBackdropLevel(fromBlur)
local elapsed = 0
fadeConn = RENDER_SIGNAL:Connect( function(dt)
if not fadeConn or not root.Parent then
stopFade()
return
end
elapsed = elapsed + dt
local t = math.min(elapsed / dur, 1)
local e
if opening then
local inv = 1 - t
e = 1 - inv * inv * inv
else
e = t * t
end
applyWindowTransform(1, fromDy + (toDy - fromDy) * e)
applyBackdropLevel(fromBlur + (toBlur - fromBlur) * e)
if t >= 1 then
stopFade()
if hideAfter and not open then
stage.Visible = false
if root  then root.Visible  = false end
if shade then shade.Visible = false end
applyWindowTransform(1, 0)
applyBackdropLevel(0)
else
stage.Visible = true
applyWindowTransform(1, 0)
applyBackdropLevel(1)
end
end
end)
end
local introContainer = nil
local introPourSound = nil
local introBlurConn = nil
local function stopIntroBlur()
if introBlurConn then
pcall(introBlurConn.Disconnect, introBlurConn)
introBlurConn = nil
end
end
local function stopIntroPour(fadeDur)
local s = introPourSound
introPourSound = nil
if not (s and s.Parent) then return end
if fadeDur and fadeDur > 0 then
pcall(function()
tweenTimed(s, { Volume = 0 }, fadeDur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end)
task.delay(fadeDur + 0.05, function()
if s and s.Parent then pcall(function() s:Stop(); s:Destroy() end) end
end)
else
pcall(function() s:Stop(); s:Destroy() end)
end
end
local function runIntroAnimation()
introActive = true
stage.Visible = false
if root  then root.Visible  = false end
if shade then shade.Visible = false end
hintHolder.Visible = false
local IW, IH = 318, 166
local introVpScale = computeViewportFitScale(IW, IH, 16, 20)
local wrap = mk("Frame", {
Name = "LatteIntro",
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 900,
}, screen)
introContainer = wrap
local cardAnchor = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.new(0.5, 0, 0, -S(IH * 0.75)),
Size = size2(IW, IH),
ZIndex = 901,
}, wrap)
local cardScale = mk("UIScale", { Scale = introVpScale }, cardAnchor)
shadow(cardAnchor, 0, 0, IW, IH, 16, SHADOW_MENU, C.black, 1, 900)
local card = mk("Frame", {
BackgroundColor3 = C.white,
BorderSizePixel = 0,
Size = size2(IW, IH),
ClipsDescendants = true,
ZIndex = 901,
}, cardAnchor)
corner(card, 16)
gradient(card, C.bodyTop, C.body, 90)
stroke(card, C.border, 1, 0.30)
local introRim = mk("Frame", {
BackgroundColor3 = C.accent,
BackgroundTransparency = 0.35,
BorderSizePixel = 0,
Position = off(28, 0),
Size = UDim2.new(0, S(IW - 56), 0, math.max(1, S(2))),
ZIndex = 904,
}, card)
local introRimGrad = Instance.new("UIGradient")
introRimGrad.Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0, 1),
NumberSequenceKeypoint.new(0.5, 0),
NumberSequenceKeypoint.new(1, 1),
})
introRimGrad.Parent = introRim
local bloomCache = ICON_CONTENT_CACHE["__bg_radial_bloom"]
if bloomCache and bloomCache.content then
mk("ImageLabel", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.new(0.5, 0, 0.35, 0),
Size = size2(260, 180),
ImageContent = bloomCache.content,
ImageColor3 = C.accent,
ImageTransparency = 0.05,
ScaleType = Enum.ScaleType.Stretch,
ZIndex = 902,
}, card)
end
local pulseRing = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = off(IW * 0.5, 48),
Size = size2(46, 46),
ZIndex = 902,
}, card)
cornerFull(pulseRing)
local pulseStroke = stroke(pulseRing, C.accent, 2, 0.35)
local emblem = mk("Frame", {
BackgroundColor3 = C.accent,
BackgroundTransparency = 0.82,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = off(IW * 0.5, 48),
Size = size2(48, 48),
ZIndex = 903,
}, card)
cornerFull(emblem)
stroke(emblem, C.accent, 1.5, 0.48)
local emblemScale = mk("UIScale", { Scale = 0.55 }, emblem)
local introLogo = buildLogo(emblem, 0, 0, 1.32)
if introLogo then
introLogo.AnchorPoint = Vector2.new(0.5, 0.5)
introLogo.Position = UDim2.new(0.5, 0, 0.5, -S(1))
introLogo.ZIndex = 904
for _, ch in ipairs(introLogo:GetChildren()) do
if ch:IsA("GuiObject") then ch.ZIndex = 905 end
end
end
local introTitle = label(card, title, 0, 84, IW, 26, {
alpha = 1,
title = true,
size = 21,
xAlign = Enum.TextXAlignment.Center,
yAlign = Enum.TextYAlignment.Center,
z = 904,
})
local barW = 228
local barX = (IW - barW) * 0.5
local barY = 122
local barTrack = mk("Frame", {
BackgroundColor3 = C.field,
BorderSizePixel = 0,
Position = off(barX, barY),
Size = size2(barW, 6),
ClipsDescendants = true,
ZIndex = 903,
}, card)
cornerFull(barTrack)
stroke(barTrack, C.border, 1, 0.45)
local barFill = accentFill(barTrack, 0, 0, 0, 6, 3, 1, 904)
barFill.ClipsDescendants = true
local sheen = mk("Frame", {
BackgroundColor3 = C.white,
BackgroundTransparency = 0.52,
BorderSizePixel = 0,
Position = UDim2.new(-0.35, 0, 0, 0),
Size = UDim2.new(0.35, 0, 1, 0),
ZIndex = 905,
}, barFill)
local sheenGrad = Instance.new("UIGradient")
sheenGrad.Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0, 1),
NumberSequenceKeypoint.new(0.5, 0.2),
NumberSequenceKeypoint.new(1, 1),
})
sheenGrad.Parent = sheen
local initStatusText = (CURRENT_LANG == "ua" and "підготовка...")
or (CURRENT_LANG == "en" and "preparing...")
or "подготовка..."
local statusLbl = label(card, initStatusText, barX, 134, barW - 44, 16, {
alpha = A.dim,
size = 11,
yAlign = Enum.TextYAlignment.Center,
z = 904,
})
local pctLbl = label(card, "0%", barX + barW - 44, 134, 44, 16, {
alpha = A.text,
title = true,
size = 11,
xAlign = Enum.TextXAlignment.Right,
yAlign = Enum.TextYAlignment.Center,
z = 904,
})
task.spawn(function()
local preparedPour = nil
if soundsEnabled and soundMasterVol > 0 and SoundService then
pcall(function()
local preset = SOUND_PRESETS.intro
local s = Instance.new("Sound")
s.Name = "LatteIntroPour"
s.SoundId = preset.id
s.Volume = 0
s.TimePosition = 0
s.PlaybackSpeed = preset.p0 + math.random() * (preset.p1 - preset.p0)
s.RollOffMaxDistance = 0
s.Parent = SoundService
introPourSound = s
preparedPour = s
end)
end
local pourStarted = false
local function startPourAt1Pct()
if pourStarted then return end
pourStarted = true
local s = preparedPour
if not (s and s.Parent and introPourSound == s) then return end
pcall(function()
local preset = SOUND_PRESETS.intro
s.TimePosition = 0
s:Play()
tweenTimed(s, { Volume = preset.vol * soundMasterVol }, 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end)
task.delay(2.75, function()
if introPourSound == s then
stopIntroPour(0.25)
end
end)
end
tweenTimed(cardAnchor, { Position = UDim2.new(0.5, 0, 0.5, 0) }, 0.52, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local blurFrom = initialBlurLevel
if blurFrom >= 0.99 then
applyBackdropLevel(1)
else
local blurRampT = 0
stopIntroBlur()
introBlurConn = RENDER_SIGNAL:Connect( function(dt)
if not (wrap and wrap.Parent) then
stopIntroBlur()
return
end
blurRampT = math.min(1, blurRampT + dt / 0.42)
local inv = 1 - blurRampT
local e = 1 - inv * inv * inv
applyBackdropLevel(blurFrom + (1 - blurFrom) * e)
if blurRampT >= 1 then
stopIntroBlur()
end
end)
end
task.wait(0.22)
if not (wrap and wrap.Parent) then stopIntroPour(0) return end
tweenTimed(emblemScale, { Scale = 1 }, 0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
tweenTimed(pulseRing, { Size = size2(80, 80) }, 0.65, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
tweenTimed(pulseStroke, { Transparency = 1 }, 0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
introTitle.Position = off(0, 90)
tweenTimed(introTitle, { Position = off(0, 82), TextTransparency = A.mainTitle }, 0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local TOTAL_LOAD_DUR = 2.55
local keyframes = {
{ 0.00, 0.00 },
{ 0.36, 0.20 },
{ 0.80, 0.33 },
{ 1.38, 0.64 },
{ 1.88, 0.78 },
{ 2.24, 0.93 },
{ 2.55, 1.00 },
}
local STATUS_BY_LANG = {
ru = {
{ at = 0,  text = "подготовка..." },
{ at = 12, text = "наливаем латте..." },
{ at = 42, text = "загрузка модулей..." },
{ at = 74, text = "настройка интерфейса..." },
{ at = 99, text = "готово" },
},
ua = {
{ at = 0,  text = "підготовка..." },
{ at = 12, text = "наливаємо лате..." },
{ at = 42, text = "завантаження модулів..." },
{ at = 74, text = "налаштування інтерфейсу..." },
{ at = 99, text = "готово" },
},
en = {
{ at = 0,  text = "preparing..." },
{ at = 12, text = "pouring latte..." },
{ at = 42, text = "loading modules..." },
{ at = 74, text = "setting up interface..." },
{ at = 99, text = "ready" },
},
}
local statusSteps = STATUS_BY_LANG[CURRENT_LANG] or STATUS_BY_LANG.ru
local function sampleCurve(t)
for i = 1, #keyframes - 1 do
local a, b = keyframes[i], keyframes[i + 1]
if t <= b[1] then
local u = clamp((t - a[1]) / math.max(0.001, b[1] - a[1]), 0, 1)
local s = u * u * (3 - 2 * u)
return a[2] + (b[2] - a[2]) * s
end
end
return 1
end
local runIntroLoop =  function()
local elapsed = 0
local displayPct = 0
local sheenPhase = 0
local lastStatus = ""
while elapsed < TOTAL_LOAD_DUR or displayPct < 0.996 do
if not (wrap and wrap.Parent) then stopIntroPour(0) return false end
local dt = RENDER_SIGNAL:Wait()
elapsed = math.min(TOTAL_LOAD_DUR, elapsed + dt)
local targetPct = sampleCurve(elapsed)
local alpha = 1 - math.exp(-dt * 12)
displayPct = displayPct + (targetPct - displayPct) * alpha
if elapsed >= TOTAL_LOAD_DUR and displayPct > 0.995 then
displayPct = 1
end
sheenPhase = (sheenPhase + dt * 0.95) % 1.45
sheen.Position = UDim2.new(-0.35 + sheenPhase, 0, 0, 0)
local pctInt = math.floor(displayPct * 100 + 0.5)
if pctInt >= 1 then
startPourAt1Pct()
end
barFill.Size = size2(barW * displayPct, 6)
pctLbl.Text = tostring(pctInt) .. "%"
local nextStatus = lastStatus
for i = #statusSteps, 1, -1 do
if pctInt >= statusSteps[i].at then
nextStatus = statusSteps[i].text
break
end
end
if nextStatus ~= lastStatus then
lastStatus = nextStatus
statusLbl.Text = nextStatus
end
end
return true
end
local introCompleted = runIntroLoop()
if not introCompleted then return end
stopIntroPour(0.28)
task.wait(0.18)
if not (wrap and wrap.Parent) then return end
fadeOutSubtree(cardAnchor, 0.20)
tweenTimed(cardAnchor, { Position = UDim2.new(0.5, 0, 0.5, S(16)) }, 0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
task.wait(0.23)
if wrap and wrap.Parent then wrap:Destroy() end
introContainer = nil
introActive = false
if not (root and root.Parent) then return end
if open then
stage.Visible = true
root.Visible = true
if shade then shade.Visible = true end
playSfx("open")
startFade(1, 0, 1, 1, FADE_OPEN_DUR, false, true)
syncHintVisibility(true, true)
paintFabState()
else
stage.Visible = false
applyBackdropLevel(0)
paintFabState()
end
end)
end
if cfg.Intro ~= false and animationsEnabled then
runIntroAnimation()
else
if animationsEnabled then
startFade(1, 0, 1, 1, FADE_OPEN_DUR, false)
else
applyBackdropLevel(1)
end
syncHintVisibility(true, animationsEnabled)
paintFabState()
end
setOpen = function(v)
v = v and true or false
if v == open then return end
open = v
if not open then
popupMgr.close(true)
stopWinDrag()
end
paintFabState()
if introActive then
return
end
playSfx(open and "open" or "close")
syncHintVisibility(open, true)
if open then
startFade(1, 0, 1, 1, FADE_OPEN_DUR, false)
else
startFade(0, 1, 1, 1, FADE_CLOSE_DUR, true)
end
end
local toggleConn = trackConn(UserInput.InputBegan:Connect(function(input, processed)
if not (screen and screen.Parent) then return end
if keybindListeningCount > 0 then return end
local focusedTb = UserInput:GetFocusedTextBox()
if focusedTb then return end
local kc = input.KeyCode
local ut = input.UserInputType
if not processed and kc ~= Enum.KeyCode.Unknown and kc == toggleKey then
setOpen(not open)
return
end
if #hotkeyEntries == 0 then return end
local pressedName = nil
if kc ~= Enum.KeyCode.Unknown then
pressedName = kc.Name
elseif ut == Enum.UserInputType.MouseButton2 or ut == Enum.UserInputType.MouseButton3 then
pressedName = ut.Name
end
if not pressedName then return end
for i = 1, #hotkeyEntries do
local e = hotkeyEntries[i]
if e and e.holder and e.holder.Parent then
if e.getBoundName() == pressedName then
e.fire()
end
end
end
end))
local W = {
_root = root,
_screen = screen,
_head = head,
Closed = false,
_toggleKey = toggleKey,
_toggleConn = toggleConn,
_trackAccent = trackAccent,
_refreshLang = layoutHintPill,
_isHintShown = function()
return hintHolder ~= nil and hintHolder.Parent ~= nil and hintHolder.Visible == true
end,
}
P._activeWindow = W
function W:SetMobileButton(v)
mobileBtnEnabled = v and true or false
if fabHolder and fabHolder.Parent then
fabHolder.Visible = mobileBtnEnabled
if mobileBtnEnabled then clampFabPosition() end
end
end
function W:GetMobileButton()
return mobileBtnEnabled
end
function W:Tab(c)
c = c or {}
local index = #pages + 1
if index > #L.tabMidX then
warn("[latte.cc] six tabs is the strip. Further tabs have no icon slot.")
end
return makeTab(c, index)
end
function W:SetToggleKey(key)
if type(key) == "string" then
local okKey, kc = pcall(function() return Enum.KeyCode[key] end)
if okKey and kc then key = kc end
end
toggleKey = key or Enum.KeyCode.RightShift
W._toggleKey = toggleKey
layoutHintPill()
end
function W:SetHintVisible(v)
hintEnabled = v and true or false
syncHintVisibility(open and not introActive, true)
end
function W:GetHintVisible()
return hintEnabled
end
function W:SetBlur(enabled, size)
if enabled ~= nil then
blurEnabled = enabled and true or false
end
if size ~= nil then
blurTargetSize = clamp(tonumber(size) or 14, 0, 32)
end
applyBackdropLevel((open or introActive) and 1 or 0)
end
function W:SetSounds(v)
soundsEnabled = v and true or false
end
function W:SetSoundVolume(v)
soundMasterVol = clamp(tonumber(v) or 0.85, 0, 1.5)
end
function W:SetAnimations(v)
animationsEnabled = v and true or false
end
function W:SetFont(fontSpec)
return setActiveFont(fontSpec)
end
function W:GetFont()
return CURRENT_FONT_NAME
end
function W:GetFonts()
return P:GetFonts()
end
function W:SetKittenEnabled(v)
kittenCfg.Enabled = v and true or false
applyKitten()
end
function W:SetKittenSize(pct)
kittenCfg.SizePct = clamp(tonumber(pct) or 20, 5, 40)
applyKitten()
end
function W:SetKittenOffsetX(pct)
kittenCfg.PopOutX = clamp((tonumber(pct) or 26) / 100, -0.5, 1)
applyKitten()
end
function W:SetKittenOffsetY(pct)
kittenCfg.PopOutY = clamp((tonumber(pct) or 0) / 100, -0.5, 1)
applyKitten()
end
function W:SetKittenTransparency(pct)
kittenCfg.Transparency = clamp((tonumber(pct) or 0) / 100, 0, 1)
applyKitten()
end
function W:GetKittenConfig()
return {
Enabled = kittenCfg.Enabled,
SizePct = kittenCfg.SizePct,
PopOutX = kittenCfg.PopOutX,
PopOutY = kittenCfg.PopOutY,
Transparency = kittenCfg.Transparency,
}
end
function W:SetAccent(col)
if not col then return end
C.accent = col
for _, h in ipairs(tabHandles) do
if h.line then
h.line.BackgroundColor3 = col
end
if h.glow then
shadowRecolor(h.glow, col)
end
end
paintLogo(logoHolder)
for i = 1, #accentListeners do
pcall(accentListeners[i], col)
end
paintTabs(true)
end
function W:SetOpen(v)
setOpen(v)
end
function W:IsOpen()
return open
end
function W:Destroy()
if W._dead then return end
W._dead = true
W.Closed = true
popupMgr.close(true)
stopFade()
stopIntroBlur()
stopIntroPour(0)
if introContainer and introContainer.Parent then
pcall(introContainer.Destroy, introContainer)
end
introContainer = nil
if blurEffect and blurEffect.Parent then
pcall(blurEffect.Destroy, blurEffect)
end
blurEffect = nil
for i = 1, #cleanups do
pcall(cleanups[i])
end
cleanups = {}
for i = 1, #conns do
pcall(conns[i].Disconnect, conns[i])
end
conns = {}
accentListeners = {}
hotkeyEntries = {}
table.clear(keybindRegistry)
table.clear(keybindListeners)
stopSharedSpringLoop()
for i = 1, #uiDestroyHooks do
pcall(uiDestroyHooks[i])
end
if soundFolder and soundFolder.Parent then
pcall(soundFolder.Destroy, soundFolder)
soundFolder = nil
table.clear(soundPool)
end
toggleConn = nil
W._toggleConn = nil
if P._screen == screen then P._screen = nil end
if P._activeWindow == W then P._activeWindow = nil end
pcall(screen.Destroy, screen)
for obj in pairs(trackedText) do
if not obj or not obj.Parent then trackedText[obj] = nil end
end
for ownerInst in pairs(fontListeners) do
if not ownerInst or not ownerInst.Parent then fontListeners[ownerInst] = nil end
end
end
return W
end
local function smallFrame(parent, x, y, w, h, headW)
local holder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(x, y),
Size = size2(w, h),
ZIndex = 20,
}, parent)
local shadeHolder = shadow(holder, 0, 0, w, h, L.smallRound, SHADOW_SMALL, C.black, 1, 19)
local body = mk("Frame", {
BackgroundColor3 = C.panel,
BorderSizePixel = 0,
Size = size2(w, h),
ZIndex = 20,
}, holder)
corner(body, L.smallRound)
stroke(body, C.border, 1, 0.38)
local bar = mk("Frame", {
BackgroundColor3 = C.panel,
BorderSizePixel = 0,
Size = size2(headW or w, L.smallHead),
ZIndex = 21,
}, body)
corner(bar, L.smallRound)
local foot
if h > L.smallHead then
foot = mk("Frame", {
BackgroundColor3 = C.panel,
BorderSizePixel = 0,
Position = off(0, L.smallHead - L.smallRound),
Size = size2(headW or w, L.smallRound),
ZIndex = 21,
}, body)
headShade(body, 0, L.smallHead, headW or w, 22)
end
return holder, body, shadeHolder, bar
end
local badges = {}
local fpsLoop = nil
local cachedPingItem = nil
local pingItemLookedUp = false
local function readPingMs()
if not pingItemLookedUp then
pingItemLookedUp = true
pcall(function()
local statsSvc = safeRef(game:GetService("Stats"))
local net = statsSvc and statsSvc:FindFirstChild("Network")
local ssi = net and net:FindFirstChild("ServerStatsItem")
local dp = ssi and ssi:FindFirstChild("Data Ping")
if dp then cachedPingItem = dp end
end)
end
if cachedPingItem and cachedPingItem.Parent then
local okV, val = pcall(cachedPingItem.GetValue, cachedPingItem)
if okV and type(val) == "number" then
return math.max(0, math.floor(val + 0.5))
end
end
if LocalPlayer then
local okP, sec = pcall(LocalPlayer.GetNetworkPing, LocalPlayer)
if okP and type(sec) == "number" then
return math.max(0, math.floor(sec * 1000 + 0.5))
end
end
return 0
end
local FPS_SAMPLE = 0.35
local function stopFpsLoop()
if fpsLoop then
pcall(fpsLoop.Disconnect, fpsLoop)
fpsLoop = nil
end
end
uiDestroyHooks[#uiDestroyHooks + 1] = stopFpsLoop
local function startFpsLoop()
if fpsLoop then return end
local acc, frames = 0, 0
fpsLoop = POST_SIM_SIGNAL:Connect( function(dt)
acc = acc + dt
frames = frames + 1
if acc < FPS_SAMPLE then return end
local fps = math.floor(frames / acc + 0.5)
local ping = nil
acc, frames = 0, 0
local anyActive = false
for badge, rec in pairs(badges) do
if badge.Parent == nil then
badges[badge] = nil
elseif badge.Visible and rec.needsLoop() then
anyActive = true
if ping == nil and rec.wantsPing() then
ping = readPingMs()
end
rec.paint(fps, ping or 0)
end
end
if not anyActive then
stopFpsLoop()
end
end)
end
function P:Watermark(cfg)
cfg = cfg or {}
local screen = self._screen
if not screen then return nil end
local stage = cfg.Parent or screen
local brand = cfg.Title or "latte.cc"
local logoScale = 0.80
local logoW = 21 * logoScale
local logoH = 21 * logoScale
local padL, gap, padR = 10, 7, 11
local bandH = L.smallHead
local opts = {
Ping     = (cfg.ShowPing ~= false),
FPS      = (cfg.ShowFPS == true),
Nickname = (cfg.ShowNickname == true),
}
local displayName = (LocalPlayer and LocalPlayer.DisplayName and LocalPlayer.DisplayName ~= "")
and LocalPlayer.DisplayName
or (LocalPlayer and LocalPlayer.Name)
or "Player"
local lastFps = cfg.FPS or 60
local lastPing = opts.Ping and readPingMs() or 0
local lastFpsDigits = (lastFps >= 1000 and 4) or (lastFps >= 100 and 3) or 2
local lastPingDigits = (lastPing >= 1000 and 4) or (lastPing >= 100 and 3) or 2
local function sampleForDigits(d)
if d >= 4 then return 8888 end
if d == 3 then return 888 end
return 88
end
local function compose(fps, ping)
local parts = { brand }
if opts.Nickname then
parts[#parts + 1] = displayName
end
if opts.Ping then
parts[#parts + 1] = string.format("%d ms", ping)
end
if opts.FPS then
parts[#parts + 1] = string.format("%d fps", fps)
end
return table.concat(parts, " | ")
end
local function measurePill()
local sampleStr = compose(sampleForDigits(lastFpsDigits), sampleForDigits(lastPingDigits))
local tw = math.ceil(measure(sampleStr, L.fontText, false) / SCALE)
return tw, padL + logoW + gap + tw + padR
end
local textW, w = measurePill()
local holder, body, shadeHolder, bar = smallFrame(stage, 0, 0, w, bandH, w)
body.Size = UDim2.new(1, 0, 1, 0)
body.ClipsDescendants = true
bar.Size = UDim2.new(1, 0, 1, 0)
if shadeHolder then shadeHolder.Size = UDim2.new(1, 0, 1, 0) end
local wmScale = mk("UIScale", { Scale = (viewportSize().X < 640) and 0.84 or 1 }, holder)
local bodyStroke = body:FindFirstChildOfClass("UIStroke")
local defaultTopY = math.max(S(64), math.floor(cachedGuiInset.Y + 12))
local initY = (cfg.Y ~= nil) and S(cfg.Y) or defaultTopY
local wmTargetPos
if cfg.Right == true then
holder.AnchorPoint = Vector2.new(1, 0)
wmTargetPos = UDim2.new(1, -S(cfg.Inset or 14), 0, initY)
else
holder.AnchorPoint = Vector2.new(0, 0)
wmTargetPos = UDim2.new(0, S(cfg.X or 14), 0, initY)
end
holder.Position = wmTargetPos
local wmLogo = buildLogo(body, padL, (bandH - logoH) * 0.5, logoScale)
if wmLogo then
wmLogo.AnchorPoint = Vector2.new(0, 0.5)
wmLogo.Position = UDim2.new(0, S(padL), 0.5, -S(0.5))
end
local text = label(body, compose(lastFps, lastPing), padL + logoW + gap, 0, textW + 4, bandH, {
alpha = A.headText,
yAlign = Enum.TextYAlignment.Center,
z = 23,
})
local glow = headGlow(body, w, bandH, L.smallRound, HEAD_GLOW_SMALL_SCALE, 24)
if glow then glow.Size = UDim2.new(1, 0, 1, 0) end
if animationsEnabled then
local dx = (holder.AnchorPoint.X > 0.5) and S(18) or -S(18)
holder.Position = UDim2.new(wmTargetPos.X.Scale, wmTargetPos.X.Offset + dx, wmTargetPos.Y.Scale, wmTargetPos.Y.Offset)
tweenTimed(holder, { Position = wmTargetPos }, 0.30, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
end
local wmHit = mk("TextButton", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AutoButtonColor = false,
Active = true,
Text = "",
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 26,
}, body)
local wmDragging = false
local wmTouch = nil
local wmC1, wmC2 = nil, nil
local function stopWmDrag()
wmDragging = false
wmTouch = nil
if wmC1 then pcall(wmC1.Disconnect, wmC1); wmC1 = nil end
if wmC2 then pcall(wmC2.Disconnect, wmC2); wmC2 = nil end
end
local function clampWmPos(px_, py_)
local vp = viewportSize()
local effW = math.max(40, holder.AbsoluteSize.X)
local effH = math.max(20, holder.AbsoluteSize.Y)
local minY = math.max(8, math.floor(cachedGuiInset.Y + 4))
local cx = clamp(px_, 8, math.max(8, vp.X - effW - 8))
local cy = clamp(py_, minY, math.max(minY, vp.Y - effH - 8))
return math.floor(cx + 0.5), math.floor(cy + 0.5)
end
wmHit.InputBegan:Connect(function(input)
local ut = input.UserInputType
if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
stopWmDrag()
wmDragging = true
local startPtr = (ut == Enum.UserInputType.Touch)
and Vector2.new(input.Position.X, input.Position.Y)
or UserInput:GetMouseLocation()
if ut == Enum.UserInputType.Touch then wmTouch = input end
local vp = viewportSize()
local effW = holder.AbsoluteSize.X
local curX = holder.Position.X.Scale * vp.X + holder.Position.X.Offset - holder.AnchorPoint.X * effW
local curY = holder.Position.Y.Scale * vp.Y + holder.Position.Y.Offset - holder.AnchorPoint.Y * holder.AbsoluteSize.Y
holder.AnchorPoint = Vector2.new(0, 0)
local sx, sy = clampWmPos(curX, curY)
holder.Position = UDim2.fromOffset(sx, sy)
wmC1 = UserInput.InputChanged:Connect( function(inp)
if not wmDragging or not holder.Parent then stopWmDrag() return end
local nowPtr
if wmTouch then
if inp.UserInputType ~= Enum.UserInputType.Touch or inp ~= wmTouch then return end
nowPtr = Vector2.new(inp.Position.X, inp.Position.Y)
elseif inp.UserInputType == Enum.UserInputType.MouseMovement then
nowPtr = UserInput:GetMouseLocation()
else
return
end
local nx, ny = clampWmPos(sx + (nowPtr.X - startPtr.X), sy + (nowPtr.Y - startPtr.Y))
wmTargetPos = UDim2.fromOffset(nx, ny)
holder.Position = wmTargetPos
end)
wmC2 = UserInput.InputEnded:Connect(function(inp)
if not wmDragging then stopWmDrag() return end
if wmTouch then
if inp.UserInputType == Enum.UserInputType.Touch and inp == wmTouch then
stopWmDrag()
end
elseif inp.UserInputType == Enum.UserInputType.MouseButton1 then
stopWmDrag()
end
end)
end)
if bodyStroke then
hoverBind(wmHit, function()
tween(bodyStroke, { Color = C.accent, Transparency = 0.20 }, L.motionColour)
end, function()
tween(bodyStroke, { Color = C.border, Transparency = 0.38 }, L.motionColour)
end)
end
if self._activeWindow and self._activeWindow._trackAccent then
self._activeWindow._trackAccent(function(col)
if not holder.Parent then return end
paintLogo(wmLogo)
headGlowRecolor(glow, col)
end)
end
local wmHandle = {
frame = holder,
width = w,
}
local function resizePill(animate)
local tw2, w2 = measurePill()
wmHandle.width = w2
local targetSz = size2(w2, bandH)
text.Size = size2(tw2 + 4, bandH)
if animate and animationsEnabled and holder.Visible then
tween(holder, { Size = targetSz }, L.motionTab, Enum.EasingStyle.Quint)
else
holder.Size = targetSz
end
if wmScale and wmScale.Parent then
wmScale.Scale = (viewportSize().X < 640) and 0.84 or 1
end
end
local rec = {}
rec.needsLoop = function()
return opts.Ping or opts.FPS
end
rec.wantsPing = function()
return opts.Ping
end
rec.paint = function(fps, ping)
lastFps = fps
if opts.Ping and ping ~= nil then
lastPing = ping
end
local fd = (lastFps >= 1000 and 4) or (lastFps >= 100 and 3) or 2
local pd = (lastPing >= 1000 and 4) or (lastPing >= 100 and 3) or 2
if fd ~= lastFpsDigits or pd ~= lastPingDigits then
lastFpsDigits = fd
lastPingDigits = pd
resizePill(true)
end
text.Text = compose(lastFps, lastPing)
end
badges[holder] = rec
if rec.needsLoop() then
startFpsLoop()
end
registerFontListener(holder, function() resizePill(false) end)
local function doSetText(a, b)
local v
if a == wmHandle then v = b else v = a end
brand = tostring(v or brand)
resizePill(true)
text.Text = compose(lastFps, lastPing)
end
local function doSetOptions(a, b)
local map
if a == wmHandle then map = b else map = a end
if type(map) ~= "table" then return end
if map.Ping ~= nil then opts.Ping = map.Ping and true or false end
if map.FPS ~= nil then opts.FPS = map.FPS and true or false end
if map.Nickname ~= nil then opts.Nickname = map.Nickname and true or false end
if opts.Ping then lastPing = readPingMs() end
lastPingDigits = (lastPing >= 1000 and 4) or (lastPing >= 100 and 3) or 2
resizePill(true)
text.Text = compose(lastFps, lastPing)
if holder.Visible and rec.needsLoop() then
startFpsLoop()
end
end
local function doGetOptions()
return {
Ping = opts.Ping,
FPS = opts.FPS,
Nickname = opts.Nickname,
}
end
local wmVisibleState = true
local wmVisSeq = 0
local function doSetVisible(a, b)
local v
if a == wmHandle then v = b else v = a end
local vis = v and true or false
if vis == wmVisibleState and holder.Visible == vis then return end
wmVisibleState = vis
wmVisSeq = wmVisSeq + 1
local seq = wmVisSeq
local dx = (holder.AnchorPoint.X > 0.5) and S(18) or -S(18)
local offPos = UDim2.new(wmTargetPos.X.Scale, wmTargetPos.X.Offset + dx, wmTargetPos.Y.Scale, wmTargetPos.Y.Offset)
if vis then
holder.Visible = true
if animationsEnabled then
holder.Position = offPos
tweenTimed(holder, { Position = wmTargetPos }, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
else
holder.Position = wmTargetPos
end
if rec.needsLoop() then startFpsLoop() end
else
stopWmDrag()
if animationsEnabled then
tweenTimed(holder, { Position = offPos }, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
task.delay(0.17, function()
if wmVisSeq == seq and not wmVisibleState and holder and holder.Parent then
holder.Visible = false
end
end)
else
holder.Visible = false
end
end
end
local function doDestroy()
stopWmDrag()
badges[holder] = nil
if holder and holder.Parent then holder:Destroy() end
end
wmHandle.setText = doSetText
wmHandle.SetText = doSetText
wmHandle.setOptions = doSetOptions
wmHandle.SetOptions = doSetOptions
wmHandle.getOptions = doGetOptions
wmHandle.GetOptions = doGetOptions
wmHandle.setVisible = doSetVisible
wmHandle.SetVisible = doSetVisible
wmHandle.Destroy = doDestroy
wmHandle.destroy = doDestroy
return wmHandle
end
function P:KeybindsList(cfg)
cfg = cfg or {}
local screen = self._screen
if not screen then return nil end
local stage = cfg.Parent or screen
local titleText = cfg.Title or "keybinds"
local width = cfg.Width or 210
local headH = L.smallHead
local iconSz = 17
local padL, gap = 10, 7
local rowH = 24
local padV = 6
local holder, body, shadeHolder, bar = smallFrame(stage, 0, 0, width, headH + padV * 2, width)
body.Size = UDim2.new(1, 0, 1, 0)
body.ClipsDescendants = true
bar.Size = UDim2.new(1, 0, 0, headH)
if shadeHolder then shadeHolder.Size = UDim2.new(1, 0, 1, 0) end
local kbScale = mk("UIScale", { Scale = (viewportSize().X < 640) and 0.84 or 1 }, holder)
local bodyStroke = body:FindFirstChildOfClass("UIStroke")
local defaultY = math.max(S(102), math.floor(cachedGuiInset.Y + 50))
local targetPos = UDim2.new(0, S(cfg.X or 14), 0, (cfg.Y ~= nil) and S(cfg.Y) or defaultY)
holder.AnchorPoint = Vector2.new(0, 0)
holder.Position = targetPos
local kbIcon = buildIcon("keyboard", body, C.accent, 0, iconSz)
if kbIcon and kbIcon.frame then
kbIcon.setPosition(padL, (headH - iconSz) * 0.5)
kbIcon.frame.ZIndex = 23
end
label(body, titleText, padL + iconSz + gap, 0, width - (padL + iconSz + gap + 10), headH, {
alpha = A.headText,
yAlign = Enum.TextYAlignment.Center,
z = 23,
})
local kbGlow = headGlow(body, width, headH, L.smallRound, HEAD_GLOW_SMALL_SCALE, 24)
if kbGlow then kbGlow.Size = UDim2.new(1, 0, 0, headH) end
mk("Frame", {
BackgroundColor3 = C.border,
BackgroundTransparency = 0.45,
BorderSizePixel = 0,
Position = off(8, headH),
Size = UDim2.new(1, -16, 0, 1),
ZIndex = 23,
}, body)
local rowsHolder = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(0, headH + 4),
Size = UDim2.new(1, 0, 0, 0),
ZIndex = 22,
}, body)
local rowPool = {}
local kbVisible = (cfg.Visible ~= nil) and (cfg.Visible == true) or (not isMobileOnly())
local kbDestroyed = false
local function clampKbPos(px_, py_)
local vp = viewportSize()
local pad = S(6)
local minY = math.max(pad, math.floor(cachedGuiInset.Y + 4))
local sc = (kbScale and kbScale.Scale) or 1
local curW = holder.AbsoluteSize.X > 0 and holder.AbsoluteSize.X or (S(width) * sc)
local curH = holder.AbsoluteSize.Y > 0 and holder.AbsoluteSize.Y or (S(headH + 40) * sc)
local x = clamp(px_, pad, math.max(pad, vp.X - curW - pad))
local y = clamp(py_, minY, math.max(minY, vp.Y - curH - pad))
return math.floor(x + 0.5), math.floor(y + 0.5)
end
local dragging = false
local kbTouch = nil
local kbC1, kbC2 = nil, nil
local function stopKbDrag()
dragging = false
kbTouch = nil
if kbC1 then pcall(kbC1.Disconnect, kbC1); kbC1 = nil end
if kbC2 then pcall(kbC2.Disconnect, kbC2); kbC2 = nil end
end
local dragHit = hitArea(body, 0, 0, width, headH, 26)
dragHit.Size = UDim2.new(1, 0, 0, headH)
local dragBeginConn = dragHit.InputBegan:Connect(function(inp)
local ut = inp.UserInputType
if ut ~= Enum.UserInputType.MouseButton1 and ut ~= Enum.UserInputType.Touch then return end
stopKbDrag()
dragging = true
local startPtr = (ut == Enum.UserInputType.Touch)
and Vector2.new(inp.Position.X, inp.Position.Y)
or UserInput:GetMouseLocation()
if ut == Enum.UserInputType.Touch then kbTouch = inp end
local startPos = holder.Position
kbC1 = UserInput.InputChanged:Connect( function(ch)
if not dragging or not holder.Parent then stopKbDrag() return end
local nowPtr
if kbTouch then
if ch.UserInputType ~= Enum.UserInputType.Touch or ch ~= kbTouch then return end
nowPtr = Vector2.new(ch.Position.X, ch.Position.Y)
elseif ch.UserInputType == Enum.UserInputType.MouseMovement then
nowPtr = UserInput:GetMouseLocation()
else
return
end
local cx, cy = clampKbPos(startPos.X.Offset + (nowPtr.X - startPtr.X), startPos.Y.Offset + (nowPtr.Y - startPtr.Y))
targetPos = UDim2.fromOffset(cx, cy)
holder.Position = targetPos
end)
kbC2 = UserInput.InputEnded:Connect(function(en)
if not dragging then stopKbDrag() return end
if kbTouch then
if en.UserInputType == Enum.UserInputType.Touch and en == kbTouch then
stopKbDrag()
end
elseif en.UserInputType == Enum.UserInputType.MouseButton1 then
stopKbDrag()
end
end)
end)
if bodyStroke then
hoverBind(dragHit, function()
tween(bodyStroke, { Color = C.accent, Transparency = 0.20 }, L.motionColour)
end, function()
tween(bodyStroke, { Color = C.border, Transparency = 0.38 }, L.motionColour)
end)
end
local function ensureRow(idx)
local r = rowPool[idx]
if r then return r end
local f = mk("Frame", {
BackgroundColor3 = C.pill,
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(6, (idx - 1) * rowH),
Size = UDim2.new(1, -12, 0, rowH - 2),
ZIndex = 22,
}, rowsHolder)
corner(f, 5)
local dot = mk("Frame", {
BackgroundColor3 = C.accent,
BorderSizePixel = 0,
Position = off(6, (rowH - 2 - 6) * 0.5),
Size = size2(6, 6),
ZIndex = 23,
}, f)
corner(dot, 3)
local nameLbl = label(f, "", 17, 0, width - 78, rowH - 2, {
alpha = A.text,
size = 11,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 23,
})
local keyPill = mk("Frame", {
BackgroundColor3 = C.field,
BorderSizePixel = 0,
Position = off(width - 56, 2),
Size = size2(38, rowH - 6),
ZIndex = 23,
}, f)
corner(keyPill, 4)
local pillStroke = stroke(keyPill, C.border, 1, 0.45)
local keyLbl = label(keyPill, "-", 0, -1, 38, rowH - 5, {
alpha = A.textOn,
size = 10,
xAlign = Enum.TextXAlignment.Center,
yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd,
z = 24,
})
r = {
frame = f,
dot = dot,
name = nameLbl,
pill = keyPill,
pillStroke = pillStroke,
key = keyLbl,
}
rowPool[idx] = r
return r
end
local function refresh()
if kbDestroyed or not holder.Parent then return end
local activeCount = 0
for i = 1, #keybindRegistry do
local item = keybindRegistry[i]
local okK, kVal = pcall(item.getKey)
if okK and kVal ~= nil then
activeCount += 1
local row = ensureRow(activeCount)
local okS, isOn = pcall(item.get)
isOn = okS and isOn == true
row.frame.Visible = true
row.frame.BackgroundTransparency = isOn and 0.35 or 1
row.name.Text = item.title
row.name.TextTransparency = isOn and A.textOn or 0.42
row.dot.BackgroundColor3 = isOn and C.accent or C.border
row.dot.BackgroundTransparency = isOn and 0 or 0.35
row.key.Text = prettyKeyName(kVal)
row.key.TextTransparency = isOn and A.textOn or 0.28
row.pill.BackgroundColor3 = isOn and C.pill or C.field
if row.pillStroke then
row.pillStroke.Color = isOn and C.accent or C.border
row.pillStroke.Transparency = isOn and 0.25 or 0.5
end
end
end
for i = activeCount + 1, #rowPool do
rowPool[i].frame.Visible = false
end
local listH = activeCount * rowH
rowsHolder.Size = UDim2.new(1, 0, 0, listH)
local totalH = headH + (activeCount > 0 and (listH + padV + 2) or padV)
holder.Size = size2(width, totalH)
holder.Visible = kbVisible and (activeCount > 0)
if kbScale and kbScale.Parent then
kbScale.Scale = (viewportSize().X < 640) and 0.84 or 1
end
end
keybindListeners[#keybindListeners + 1] = refresh
if self._activeWindow and self._activeWindow._trackAccent then
self._activeWindow._trackAccent(function(col)
if not holder.Parent then return end
if kbIcon and kbIcon.setTint then
kbIcon.setTint(col, 0, false)
end
headGlowRecolor(kbGlow, col)
refresh()
end)
end
refresh()
local kbHandle = { frame = holder }
local function doSetVisible(a, b)
local v
if a == kbHandle then v = b else v = a end
kbVisible = v and true or false
refresh()
end
local function doDestroy()
if kbDestroyed then return end
kbDestroyed = true
stopKbDrag()
if dragBeginConn then
pcall(dragBeginConn.Disconnect, dragBeginConn)
dragBeginConn = nil
end
for i = #keybindListeners, 1, -1 do
if keybindListeners[i] == refresh then
table.remove(keybindListeners, i)
end
end
if holder and holder.Parent then holder:Destroy() end
end
kbHandle.SetVisible = doSetVisible
kbHandle.setVisible = doSetVisible
kbHandle.Refresh = refresh
kbHandle.Destroy = doDestroy
kbHandle.destroy = doDestroy
return kbHandle
end
local notifLayer     = nil
local notifStack     = {}
local NOTIF_MAX      = 5
local NOTIF_MIN_W    = 96
local NOTIF_MAX_W    = 340
local NOTIF_H        = 30
local NOTIF_GAP      = 6
local NOTIF_GREEN    = Color3.fromRGB(78, 168, 108)
local NOTIF_RED      = Color3.fromRGB(206, 86, 82)
local function notifDelay(t, fn)
task.delay(t, fn)
end
uiDestroyHooks[#uiDestroyHooks + 1] = function()
if notifLayer and notifLayer.Parent then
pcall(notifLayer.Destroy, notifLayer)
end
notifLayer = nil
table.clear(notifStack)
end
local function notifHost()
if notifLayer and notifLayer.Parent then return notifLayer end
local host = getGuiParent()
if not host then return nil end
local existing = host:FindFirstChild("LatteNotifs")
if existing and existing:IsA("ScreenGui") then
notifLayer = existing
return existing
end
local gui = Instance.new("ScreenGui")
gui.Name           = "LatteNotifs"
gui.ResetOnSpawn   = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder   = 1000000
gui.Parent         = host
notifLayer = gui
return gui
end
local function notifBottomClearance()
local hintUp = P._activeWindow and P._activeWindow._isHintShown and P._activeWindow._isHintShown()
return hintUp and S(66) or S(20)
end
local function notifRelayout(animate)
local layer = notifLayer
if not layer or not layer.Parent then return end
local live = {}
for _, e in ipairs(notifStack) do
if e.frame and e.frame.Parent then live[#live + 1] = e end
end
notifStack = live
local n = #live
if n == 0 then return end
local gapPx = S(NOTIF_GAP)
local curBottom = notifBottomClearance()
for i = n, 1, -1 do
local e = live[i]
local target = UDim2.new(0.5, 0, 1, -math.floor(curBottom))
if animate then
tweenTimed(e.frame, { Position = target }, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
else
e.frame.Position = target
end
curBottom = curBottom + S(e.height or NOTIF_H) + gapPx
end
end
function P:Notify(opts)
opts = opts or {}
local title    = tostring(opts.Title or "")
local content  = tostring(opts.Content or "")
local duration = clamp(tonumber(opts.Duration) or 2.4, 0.8, 15)
local kind     = string.lower(tostring(opts.Type or "info"))
local dedupKey = opts.Key
local layer = notifHost()
if not layer then return nil end
if dedupKey ~= nil then
for i = #notifStack, 1, -1 do
local prev = notifStack[i]
if prev and prev.key == dedupKey and prev.dismiss then
prev.dismiss(true)
end
end
end
while #notifStack >= NOTIF_MAX do
local oldest = notifStack[1]
if oldest and oldest.dismiss then
oldest.dismiss(true)
else
table.remove(notifStack, 1)
end
end
local msgText
if title ~= "" and title ~= "latte.cc" and content ~= "" then
msgText = title .. " · " .. content
elseif content ~= "" then
msgText = content
elseif title ~= "" then
msgText = title
else
msgText = "latte.cc"
end
local vp = viewportSize()
local maxAllowedW = math.max(140, math.min(NOTIF_MAX_W, math.floor((vp.X - 28) / SCALE)))
local leftPad = 8
local badgeD = 18
local textGap = 7
local rightPad = 12
local iconZoneW = leftPad + badgeD + textGap
local textMeasureW = math.ceil(measure(msgText, 12, false) / SCALE)
local pillW = clamp(iconZoneW + textMeasureW + rightPad, NOTIF_MIN_W, maxAllowedW)
local textAreaW = math.max(40, pillW - iconZoneW - rightPad)
local isWrapped = (textMeasureW > textAreaW)
local pillH = NOTIF_H
if isWrapped then
local h2 = descHeight(msgText, textAreaW, 11.5)
pillH = clamp(h2 + 10, NOTIF_H, 54)
end
local isRed = (kind == "error" or kind == "err" or kind == "danger"
or kind == "red" or kind == "off" or kind == "warn" or kind == "warning")
local accentCol = isRed and NOTIF_RED or NOTIF_GREEN
local iconName  = isRed and "xmark15" or "check15"
local startBottom = notifBottomClearance() - S(14)
local card = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel        = 0,
AnchorPoint            = Vector2.new(0.5, 1),
Position               = UDim2.new(0.5, 0, 1, -math.floor(startBottom)),
Size                   = size2(pillW, pillH),
ZIndex                 = 1000,
}, layer)
shadow(card, 0, 0, pillW, pillH, 9, SHADOW_SMALL, C.black, 1, 999)
local cardBg = mk("Frame", {
BackgroundColor3       = C.panel,
BackgroundTransparency = 0.02,
BorderSizePixel        = 0,
Size                   = size2(pillW, pillH),
ZIndex                 = 1000,
}, card)
corner(cardBg, 9)
stroke(cardBg, C.border, 1, 0.34)
local progInset = 10
local progMaxW = math.max(16, pillW - progInset * 2)
local progH = math.max(2, S(2))
local progBar = mk("Frame", {
BackgroundColor3       = accentCol,
BackgroundTransparency = 0.25,
BorderSizePixel        = 0,
Position               = UDim2.new(0, S(progInset), 1, -progH),
Size                   = UDim2.new(0, S(progMaxW), 0, progH),
ZIndex                 = 1004,
}, cardBg)
cornerFull(progBar)
tweenTimed(progBar, { Size = UDim2.new(0, 0, 0, progH) }, duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out)
local badge = mk("Frame", {
BackgroundColor3       = mixCol(accentCol, C.panel, 0.85),
BorderSizePixel        = 0,
AnchorPoint            = Vector2.new(0, 0.5),
Position               = UDim2.new(0, S(leftPad), 0.5, -S(0.5)),
Size                   = size2(badgeD, badgeD),
ZIndex                 = 1002,
}, cardBg)
cornerFull(badge)
stroke(badge, accentCol, 1, 0.54)
local ic = buildIcon(iconName, badge, accentCol, 0.04, 11)
if ic then
ic.frame.AnchorPoint = Vector2.new(0.5, 0.5)
ic.frame.Position = UDim2.new(0.5, 0, 0.5, 0)
ic.frame.ZIndex = 1003
end
label(cardBg, msgText, iconZoneW, isWrapped and 4 or -0.5, textAreaW + 2, isWrapped and (pillH - 8) or pillH, {
alpha    = A.textOn,
size     = isWrapped and 11.5 or 12,
yAlign   = Enum.TextYAlignment.Center,
wrap     = isWrapped,
truncate = isWrapped and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd,
z        = 1003,
})
local alive = true
local entry
local function dismiss(immediate)
if not alive then return end
alive = false
for i, e in ipairs(notifStack) do
if e == entry then table.remove(notifStack, i) break end
end
if not (card and card.Parent) then
notifRelayout(true)
return
end
if immediate or not animationsEnabled then
card:Destroy()
notifRelayout(true)
return
end
fadeOutSubtree(card, 0.16)
local curY = card.Position.Y
tweenTimed(card, {
Position = UDim2.new(0.5, 0, curY.Scale, curY.Offset + S(10)),
}, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
notifRelayout(true)
notifDelay(0.18, function()
if card and card.Parent then card:Destroy() end
end)
end
local dismissHit = hitArea(cardBg, 0, 0, pillW, pillH, 1005)
dismissHit.Activated:Connect(function()
dismiss(false)
end)
entry = { frame = card, height = pillH, key = dedupKey, dismiss = dismiss }
notifStack[#notifStack + 1] = entry
notifRelayout(true)
notifDelay(duration, function()
dismiss(false)
end)
return {
Destroy = function() dismiss(true) end,
dismiss = function() dismiss(false) end,
}
end
do
local function verifyKeyInput(raw, opts)
if type(raw) ~= "string" then return false end
local cleaned = string.lower((raw:gsub("^%s*(.-)%s*$", "%1")))
if cleaned == "" then return false end
if type(opts) == "table" then
if type(opts.Verify) == "function" then
local ok, res = pcall(opts.Verify, cleaned, raw)
return ok and res == true
end
if type(opts.Key) == "string" and opts.Key ~= "" then
return cleaned == string.lower((opts.Key:gsub("^%s*(.-)%s*$", "%1")))
end
end
return false
end
local function copyClipboard(text)
if type(setclipboard) == "function" then
if pcall(setclipboard, text) then return true end
end
if type(toclipboard) == "function" then
if pcall(toclipboard, text) then return true end
end
return false
end
local function loadKittenAssetOnce(fileName)
return resolveSharedKittenAsset(fileName or "kitten.png")
end
local TGC_BANNER_B64 = table.concat({
"/9j/4AAQSkZJRgABAQEAYABgAAD/2wCEAAQEBAQEBAUFBQUHBwYHBwoJCAgJCg8KCwoLCg8WDhAODhAOFhQYExITGBQjHBgYHCMpIiAiKTEsLDE+Oz5RUW0B",
"BAQEBAQEBQUFBQcHBgcHCgkICAkKDwoLCgsKDxYOEA4OEA4WFBgTEhMYFCMcGBgcIykiICIpMSwsMT47PlFRbf/CABEIALoBqwMBEQACEQEDEQH/xAA0AAEA",
"AQUBAQEAAAAAAAAAAAAABQIEBgcIAwkBAQEBAQEBAQAAAAAAAAAAAAAAAQIEAwX/2gAMAwEAAhADEAAAAOU/o8XpYAAAAAAAAAAAAAAAAAAAAAAAABSQ/l6T",
"Xr5gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAfhE+HrR5emRSz2plHrjWft40gAAAAAAAAAAAAAAAAAAAAAA9c6gu",
"LqksagCFBthch9MYF2ctesgAAAAAAAAAAAAAAAAAAAAD2l9eHs3e9ttzHztzm3KQbqtwXWJTu5K7AAAAAAAAAAAAAAAAAAAAAPzm9+yfDq3nv35w9N6N5uPO",
"C6II2zbyBJ79XO6PAAAAAAAAAAAAAAAAAAAAAC94Oz6Q+fplUc06R8TZihzAzhddIW4PvGMd3GAAAAAAAAAAAAAAAAAAAABPfN7+5pa4za3YstwVpiKau9HL",
"0mh5Lv6XCAAAAAAAAAAAAAAAAAAAAB0d87u7rxrUpNVpKrkyBcuMnznVVfPjWZL6PEAAAAAAAAAAAAAAAAAAAAB3Fw9fVnj66FresfHOy7Lwy2vqFm44cw+3",
"lx73cgAAAAAAAAAAAAAAAAAAAAG0PL06v4u2Qk3bHyRs1zJSZPX1wm7ZOCe/j1D6+YAAAAAAAAAAAAAAAAAAAAA6K5unp/m6PnqzqNM/y6utvzrteMOnw5U6",
"uYAAAAAAAAAAAAAAAAAAAAAAbG8fbXnN763xemZfopN4tvHHfVzaE9/EAAAAAAAAAAAAAAAAAAAAAAAC1xrwlkLKt5/AAAAAAAAAAAAAAAAAAAAAD2l87KQA",
"AAAAAAAAAAAAAAAAAAAAAAAC6l6T+T9KPs0F9X53RdxA83TKY3ivdxZRw92pvbyzfeJ3F8Sf8PWG9sRXv55N4yD8OrVXT4Yr6eYAAAAAAAAAAAAAAAAE1m9I",
"fO7MSrTH0uLNoo8PaT1MB6ebJOXqxn0xmNzal34+sH088hz9MX0eM3jNh5+0dqYt6eYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAn9+Ua9chz",
"K9ZY1FakhZ5S+9griKWSs9FtY97IzGoNQAAAAAAAAAAAAAAAAAPazympG5pWiTwW71LxPyW0PEolubPIrKzwltAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAACmI7OgAAALuy41BaZtvKAAAP0kt5FMR2dAAAAXdlxqC0zbeUAAAfpJbyAP/8QALBAAAQQCAgEDAwQCAwAAAAAABQID",
"BAYBBwATEQgUUBASFRYhMTIYcCAkYP/aAAgBAQABCABtptlOEt/JrQhzHhbgdClqyj/QalJTjOVPmI7fnDcR8sTd64qAxNTeEYgUW4TcoRGJ6iuo2C3K4pCk",
"KylXxyUIw2p9+wMsPGnYgasg2H4xae9NPkX2UM8U++v+7EiRFdS8xWd57IrakoRcLpnZ7zU+K2vDjaF4+MjsOSXktIzUyBW1oAxkaeI1u3CWRZGmj6Rre2gI",
"spXleOYz5/jOf38fTV9YJWZdmyNemkAzahLrTiXW0uI+LYmstTcR3tU68bL2hJyTJ1Ww7heWtgbXrNIKTQmK/tuh1SHESOa9XB9jGEMf5VxSOOs2VtXp5uqc",
"Jken0CMCwbqoNbGics6YkvSQZOrTGRhP4sBAckP++5SiYwRAsByWzWg8BUBETcfp+qU0qSsqdWelEdgdghfK7o7XFgsVnEyqnoHWuyIRWUO2hrE7q+wKGkQx",
"goGnNSx0DYr4GaCs57ZFvDmighsV8XrmIsueGj2a/KDPU+TXCUENU35+G2K6WEG7CSlTVEIiEKcWh1Ck4UnLmOW+qi7gL9lNFGgghModOvIWZFvbRblt/TbK",
"4zAr4vSgSNkU20NEgxoUXEGRGYg4vt02NlXGpQBAKUYB7Ksf6noTmOWPeItkjXcVmNeXje2YcQBNts8tLcFV9Ud6rVaQ+C2TpR6+Q1LE2IJOq5Jyskvi/SoL",
"Bs104SaUrCU5VmkLalbKKF+SY7cuO9Hdes1yqlwnuto23sRhDzTadv21kA+GgU7d9zaegV1LKWkQEoxJwoFSsqx6rasHdbrloR8Xqi8IpVkw5LjbRDFYzjtd",
"rcVdeKUtEh0yOZ/ncSI7W1bh7filYTyh5Rm9VbKohByfIaFsbPmJiUkwjm5r9+urRjEb4z0+XAOGISq8W2PEjQA8mfy0bv2cUceiPYcdfccfe11rqx7OOZFh",
"Eei+FlnHaD9HsUSYhT1ihUABEU1H9QO1oJz7qwF+OZ2QenBYFbObWeFkrjLKiPuz48Y9N23QOtiBaAcG20MYioljrVtarVRpeSGxt8WC4JegDPkXIMN391/i",
"R/8APIeMj/u9pnOc585+LjsLkupabWjLa1Iz8nBgyyUtmHDKa7s1aFhnw8KklbEJL5LlIaB5CRFRWkjBpHWVfc16DHxyNosE+nDGwOzJtJn0S1qN3YNAm1R+",
"NYbzZor94XMyQjIlF5w3XYqtQodXqAu50NBB+iuNWuXd5w1wAFzaQjRCpVYGIqJdosdMM1ar0b2MtY0Zu9VdZhKFljNuKkrFa12JqO2v4OunJVbNQi0WVuuv",
"HoCGJMrZgYfGWiAsmmaaUSKL2NlV7E2dMnZZhoLFGA4+1XE2UHYpVWN/pqxCjPK3eI4SxHSsk7MATHmlBo97CTQ4wfZ2dgSB4OKNEv7BgZXalxKHa26XYmS7",
"rGwp+TlkMTrDafzwytweTth+92QxdOBLw+GsBYlyxFKuQQwkJ/5qsyFMGYeEw223iMdt1+U9MZLpmTZiSSnpuJzuJg4k6uNiIwIzKcmwx8FU6TjECE3P7cvx",
"R8dRB7H42LL+3LORYv8A6mEMJhEES0p/DMZwlpCBQtTw5lCoEKK7NwuJAHPrYkqMR4jbcN6N8LHfdivtvs+c+fPHy0+QlKXJBOZJa6lySEqU2lpz3D3t/bcS",
"Wnpedd42ckNxpXmeZdmsNJw0WIMeMttT5bHR1SZTsteFuNFiDHjLbM+WxhrDbZSc11fbgvPxI9xyVNkzPs7v9Aq/rnmXF+edjnOxznY5zsc52Oc7HOdjnOxz",
"kdSs4z5+khSsZx47HOdjnOxznY5zsc52Oc7HOdjnErX5xzH0V/XPMuL887HOdjnOxznY5zsc52Oc7HOdjnI6lZxnz9JClYzjx2Oc7HOdjnOxznY5zsc52Oc7",
"HOJWvzjmP+H/xAA/EAACAgEDAQUGAgYHCQAAAAABAgMEEQAFEhMhIjFBkQYUUFFScTJhEBUjQmKBByAkM3CCoWCSk5SisrPC0v/aAAgBAQAJPwBAo+KKCPkd",
"ScVPgMZx/gIQAPEnQMh9BqEZ/IZIGrERlb6njXj/ACONbZZss3g8cJMf++OwDVL3nl+OKuHkePAyS2BjSkMPEHsPw9jHWjZBLLx5ceZ7AB5sfIauyblTLD3Z",
"1heJnDDODGe3kPA6rmyaO3zWUjOelzjIA58cHGmVIwMhUQKoP8KjsX+Q1M7fdidTPHIpyHRirA/ca3mS7X8DBd/tKEf5+8NVK9HcadSV56Sx92wkQMkkiTfU",
"oBPBvU6x3kDY5AkA+GceHw3xOST5KqjJY/kAMnVh5hNarxVwQUUvYC4LLk4K8u9qQX1NpZqE6DpdYVj1HSTPYjoBkjzGoTc3Lc6V6cxVkwY4AhCs/I/gT6jr",
"wx/UUmxX2OYR4QuS1phCQAPNkLDVKtA9ewwsYjUzvIhIIaQ8iAvhhcDRyrDI+GbdBehkTEsUpZcDIIKMhBVhjx0TBOa77mQO3pC8ZIYUTP0gMcnW/wC5Ry84",
"5I2xCRFLC3JJEAQdo8PzBI1uMu73hM6bpJHCY5DP+EhueEKqO6oU4XX9G1GzdjhQS2703WZpAO8wDo2Ney21RR/SpfXsLt1qM+OZMj0eN9ezNrYLbeNimFEY",
"P2j/APjW7xbj1LEEFayo4vwSHqAsh+Rl1Xsu/vUnWlcFyX5EEsy5HaRpVSxNTitiPPejWYZCv8mx4j4ZwMBs9OaQMD0FBADSDxVT5HwJ0xirybpBQrcVLkx1",
"0jrxxqFGSTKW1vV2tHS3WazJELfMWJ7YJMM/U5Erl8qmt1v1rd+fqvCAkqNNJ5RrgHLaDy2p0BTbopCggB+t08X1/R9ue2VNrlSOtfltz8Luc5MYOqPtFsfu",
"V6SqFtOo6nD94c1bSmSrLl6dsDCTxj/2HmNXZ6tiM5WWFyjL/Maed7cmyWIpatMR1/eeUrLF1vpHHvggaigsQRVK5O4yhjfcuCXjsOCFYoTjw+GU+DvYAkvR",
"TSQzLE576kg4II7PDVTdIYqW62eG4UoXnQTxWTZSWJog5BQkZ5DAII17emapJuVfc71Gw0bWZ7lUq6OXPExrlFJQLqdJNzoTMkNfxSrC2Qksf1NKvi/3XU8a",
"oO1izBQB+edEEEZBByD+iKMyRSCarM0ayGCZfBwG7CPIjzGtqG37vS7lkw7dNJWRmGUkEsScODjvLkjUtXdIt0gsmlamELxTWBCcLw7RjPdGqscVpJJWsmGd",
"rEQDY4Rh27HZMHLIAvwxc+0e4zvBFKe8KlcDL2MeQQerYGoQK9aMIme1j5lmPmzHtJ8zqtFNBBs9VuLoHHJ3cnx1AlTcNuieeFo0CqwUZaNwoGUYDtGq0gej",
"uNGfeKCd93qRyBpOP1IfEHV1be1RWI5d8swx846tRyIkD/SSW1vJubRDscj7kIZepWSUv+xIIyBJqXnIjFLV5u9BW+ar9cv8PgPPVSS1O6dexalcGaY/vS9o",
"PN8fgHhrd4RBuLi1/aYQ4hnK5EsJh4cRIOx8g62ta25VLPGzKzF3kJPd4eAEZUgj5/DG57pLe6U/LxjhCAoF/JtHAAyToDqbjDfTP5UpYYgPsDnQzHLGyOPm",
"rDB1vFn9YbfYmpF5WMoKwsUKFXyCvZ4a3OEQzZ6sQp1hG+fqThg6rbbtqzNmWxQrLVkb/h4Gq1Bo7UkdOJ0i6Dx9Y8MgRkLoARrFxA+QUY0cGjQV/wDl15Y/",
"00yJuPVNR1854eJkB/yH4Y5XbbiiG1jJ4fTJgfTqPcd1B5opr15FiZx+6Xl4LpwZeFipPJ5NJLAZ5G/m0ROpwfyUZ1/dS7nLN/ObEh/T5bvU/wDKuhnB6th/",
"oi8gfzY9g0wDTwiqv3tMIR/q2pOW2bbGa1T5P9cv+c/DbC1q9+cTVpm7EE5AQoT5c9Wlp/q/jbinK8whhHbkZGQy5UjW4HblBKvFWTouPuxy41I0kjsWZ3JZ",
"mJ8SSfE6jUCJQ9m1LkQwIfNvv5DXtlP1vPFMcf8Av17Yzt7rPHMgjqKjZjPLxZ21nvHnLLIeUkr/AFO3mf8AQDsGpurFHOHuWFPcJj8Il+H25bWyRXK8kwxy",
"navA3IwBiRlDos9O5FFLngV4OBwZW/Pu68NRmOpupgIuKM9F4eQAcfQeerle1A4yskModT6a3GvHMB2QI3VnP2RddShtrZDdv7eZT9RH4R+Q+JQIT9sag/6j",
"pmh5DDcGIz8NxzbwHzOsZBwcHPxSFprEzhI418WJ0NkrRvShNl5oura954jq5dlYceXhjSbXYlSIGrJSgENkSBgTlsRqRjTswjbHfXi4yM8WAJww8DrYtnsD",
"daa2b0lmjDPNILErlO+6k+A1sS7lSpXUpQ0/d+uhaxPhyEwf7qMHWz7VbpRS3JEe1RhnmZBCZYj1HUnGtg9nnr3bkEEyDaqwHDP7vd7DrZdgRNt2vdPdFajX",
"hrq8TgI82VCnj9R0Ng5CDIOzCv0cEn8ZrdnPXs/tN+5f2uHcblrcKwtljYyVijDdiqo1UrVeG/3LNtqsKiw1WGDqGvXH4j/CuvZbbHng2yL9V0DTinSLjIFH",
"Y47zkfic62bbK+7yez25S7rt8EcZrwzRxOYW6Y5KkmNUILO+bj7P3NyiWZA5o1YkxEy58JJCc62PY5Hu7UZrEtnboLEjuJSuSzqTrYdlbbbl+ijwyUIJAivE",
"mRHle5rY9rar7MQWHrUq1WOrHPI03Tj64hA5outl2eiYnZudCotVnDfuvx8QPgiq01aTkFbwYEcWU/cHSzVCB2xvGZAp/gZNTWZ2IOI0i6MZPzdnJJ9NQmys",
"tkzWYlfpGQM2WUNg8c62tUrbYsEVWgsxwkFdeKp1Cvqcae1tGLtq3amrWnR7MlhsjlwCYCAY1tZsX6O1tSsyGzg3CUaNZWJQ4YBtV+v7lajn6XPhz4HOOWDj",
"W1Nag3Wtcry11sdEolxsnD8G8NbTPQjVCJElte9F2+YPCPGvZkbrJtsXQqWY7j05BB4iKTirhwNVDRkqb6+6Vp0mL9MMnAQ4IyQB5k9utgWr+vqKQTRpP+zi",
"mDh3ljXh+Fvo1t4vRpDNE9cydIOJkKHJ4tquLM+8bdZpkB+msCzgBePYcqgGAuqfR/VFI1ufU59bLl+WMDjrbOHTs15/c+tnPQVVx1OPnx+WqMVmnuonju0J",
"WPCWCw3IpzGCCPJtezr7WUZzKz3XtmQHwXvKgAX/AGbVCZJo15EZKgt28dfgedVb7FsHTFkrSoYlPhF+048EHkMeWr9uxVhspJJVmHEKjtgcO+wOPDW4C0iS",
"RmAcXHS5N+EcwOPZ+6vZqnFPIbXTzI0gAXhn9xl1UR1SSvHHCzPwXqx8ySQwY+HZ26hzWFH3oxMxwpZO6pIIOORGqMTCOtUkSJmk4K0wXl4MD5/PVNUeTbeq",
"kaM5HVMvAEciTpS4jjtGdlY/tmrqGwPkM9moK9afpp0R1WRCQ3e7ZWIzj5nUQkmbbeoODlgZjLwyCDg6UOCLSTScjh3iTPIY8ADqv1BSrq2GYgTs7AczxP4O",
"92Y1BHHHLTnkMTtIY0eEkZ7p58dJGFlR+TQlzEWVsd0S98EeefgzcZI2DIcA4I++vHUoOHDkhFUsy+DOQAWP300axlgxWOJIgxHm3ADOmQRqchI40iXPzIQA",
"E6b9l1OpxwPxYxnUis0gUOHRHRggwMqwI7NcXsTyoXaSKORTGgPdw4OMHGBrCyNCI7JEaIH4OSmOI8hganKkQGAEAZEZOcevnqUr0WZo8Adhfx++caEYIGBw",
"jSIeiADU5UiAwAgDIjJzj189SYEXU4dgOOqMN6jUv92hjUFVYcG7SrZB5L+R1InPpmLBjQoEPioQjiBplwgIRURY1XPacKgA/wAA3Prp29dO3rp29dO3rp29",
"dO3rp29dO3rok/pJGnb107eunb107eunb107eunb107eumPr/Uc+unb107eunb107eunb107eunb107euiT+kkadvXTt66dvXTt66dvXTt66dvXTt66Y+v8A",
"V//EADgRAAIBAgQDBQYDCAMAAAAAAAECEQADBBIhMRBBYRMiUFGxBRQgcYGhI2KCMjNCUnBzksFgkdH/2gAIAQIBAT8AAA28UgGjaHn/AEEJApr6jQa0b79B",
"XbXPOhffoaW8p308QZwgk07s512qPhW4yUjhxI8NJABJp2Ltrz2p7b22hhBo8/iRyjSKBDAEeGX22Wg2Qg1dxFy8QW3FWrtpbbqUMsN/hHCw0SvhjmXY0TwA",
"qampqeANI0Op6+H6/CCDR8NYQSOBOgocYqI4TS6kDwy+If5/BNTU1M8bCy8+Xhl1M69RUUeB4xR4WUyLrufDb1o/tL9RQ4Rwmp4WbUd5vp4e9lWMjQ0yMu44",
"GopbbvsKt2Qup1PiRRDuorsrf8tBEGyjw0mPFSQBJq9duu5y3DlnQDSrN66jjM5K+RpTIBojtcfik2S1h1gDT8QWsxrC/iezcCjuQ+LyWzcnVAEzM08uWtC6",
"9z2Tib7GL2Hwzbad9Ggk1Zsq2dSW0S6+/MJp9NKsl29lHEZ/xHTDkknQSdY8pmrUF3I7TkO9Maa6VdJbGYizsmHYW4GhZoBYk+WulXyuEOEuNmdLeCuFhOrt",
"2oUFj6tVxbyYF3zZrrYqznI0ADE5gvksVfYDDe2TZdjbTBoyPMlbhIzhT0rHMVt3LdswbL2u1Yb53dQE+izmoKLvtf3cki32WFMDTW4NawA7a1dVyTkbEkGd",
"e7Ma+QirNx09mJipm9d93t97VVN2ZYDzoW4cNnY92IJ0+fgjqHUqdjTYO8D3SCKTB3Ce+QKQKggiQFIGvTSrOa3cxF1zne+bjOdhLrl0HQUljIuGQtKWMOtl",
"V6jUsfn9quWVdPaCJCLi7YWANEbSSOhjarb5CxiZR1/zUrVuwEwAwhMgLbGbb93BpQ4YlnBECBEQauLnum8ulxlAfmGyiASPOhnF3C3GYMbOHe00jS5nbMSa",
"Nge7HDKxCDEW7qTqVW2ZCdaJmzftwPxEyyeXeDf6oWAMI2HzElnR2c7llbOSfnSHJj/e/wAllcv9nr1rCr7sLgnNn7bpHaz6TVqyqYJMI/fRVt6jQ5rezClW",
"4Hk3JXLERGvn/wAbXZx+R/sprDgNctA6gkaVZebdi88lu0STzIIJPpSQjWnfvgOASd5Ov+qIIt28xzPnAL+fdM0SAtvQd4vP6csetOAhIiZu3FE8ghogJ2/P",
"JlCz5vETHMTTAJ2giYv5BPlDf+UyfvQu4NqOmeJ9aJXvOolRaDKDzlykn1qJUkb5h/jBmmWe1C8jZj9WWaIVs5UwvYFlJ8wWGY/9TRIAdsuzhAp5byT10qAv",
"af20YTyzPl5U2jxyKg+o06aeDAkT1BH0OlDSI0ipOYHTQyNNJPSp1HQyByo6mTR1jpMfWJ9KzHvdWLH5nnRbuqB/MzNOskxB9ac5mJ5HKf1AEE/eiSQ4P8QA",
"PUARWYzP5cv01MffgSSHB/iAB6gCKJJBB5pk/SZ0+9ZjJ6gA9Y2oEjN+aJnXatzP9AjtUmpNSak1JqTUmpNSaHE71JqTUmpNSak1JqTUnidqk1JqTUmpNSak",
"1JqTQ4nepNSak1JqTUmpNSak/D//xAA5EQACAQIEAwYEAwYHAAAAAAABAhEAAwQSITEQQVETIlBhcYEFIEKhMpLRFCNwc5GxJDBAUmBiwf/aAAgBAwEBPwAk",
"nxUP/AVbTHfShaWuyTpRsqaaww218QVSxgUqBdvlmnRXFMpUwfDQCTApVy90Vcs3LThHWDR0+UCadQwiiCDB8Msr9VIxRlboZrEYq7iSC8SNqs37VuzcRkl3",
"ETU1NTwHC8uzeGIIUDjAoCtK0NHi4lT4YKHDnxijQjw4GVngDwNTU8DwOgPhlkyvp801NRwvGF9fDLT5G12NenE/KautmbTYeG2boHdNEVPGKihV659K+Hpd",
"I0OooMrbHgDHBnRdzT3i2g0HiQdhzrtH60XY8z4aBPioBJgVZSyqgMktzNXrdpl7iwaIgxUm3gbN3d7mKdTOvcFwIIrFCPiGMyL3cOLtwIB+JpKoscxTW0X4",
"jh0UfusTfQgHkjjYelXrrIEYBZL2k25M4B/vV5UHxOzh8v7oYp1IUakQdPPanns0/Bu20Ty3q2AMLbunV7rOR0VVaAAOumtWs2KOJRQqPcxNpUMaICjEx+nO",
"kNpsbbtgEWlwt7KDuSsZS3Uk1ZVjf+EC6gDvjHVliM1sKcuYVglDXrF19Vus6W1OxVVJL/1ECrOmAS7u5v4hSTrojaViXKW8JdUDNct4YNpp32AJjqZq9bV/",
"iLYWMtq2b9w5dGYWvpmjclSuRdSDMaiOXgisVIIpcRb5yKbEL9INPmaSDBmrwW5aw9pBlWyEC8ycjZzJ6k094M+JcLDXr5uE8wOSikuspwTPLNhrpcEnVlmQ",
"vtO9XE7QKJiHRvyMGp7zNjlxaiCt5rgXfedPvTFCoAUgyZM0jFLfZHVA5ZRzUtvB6GmyFMUgXKt66jrB1TICAAffeheP7QmIYA3OwuWnI0zNcEZqg9tYuAkG",
"0+YflK/+0b3+KtXgoCWpCWxsFylQPaaU5cKlj/bcuvm/mmY9qvDtrWHTbsltCevZEH7xV26z4tsUnccu56iH3U9RRa2VICQxIMzsOn/G734CaxRK9uRuM1Ou",
"W5ctpoMjR0lSADRHddE7p7PSPKBQIzsFGVchOXpBFCSz6nQL95/SkJeOUWkYxzLUDmFrkWJmOiEz/allhaMxNpmPqGApX7qM22a4D6KDFDMcqHRjdyny0Bip",
"hgDtB189IpWhULHdrk+igkUCwAzDvdsqsB0OXT70JJtrP4lLyPIbCpJy/wAxlMc4XNzpTK+YYj7DwYgMINMcxJPPegAAR1Ee1DSfOgMogVtPnE+1ZR3fIQPS",
"sveJ/wCoVY0gDelECOhIHkpgx/UUABlj6WLD1NZRBHUz71yigAMsfSxYepoAD8wb3EfpUCPefQmiAcvkSRGm9bCP4GHiP9MeI/zv/9k=",
})
local B64_MAP = {}
do
local alpha = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
for i = 1, #alpha do
B64_MAP[string.byte(alpha, i)] = i - 1
end
end
local function b64Decode(str)
local out = {}
local n = 0
local acc, bits = 0, 0
local sbyte = string.byte
local schar = string.char
local mfloor = math.floor
local map = B64_MAP
for i = 1, #str do
local v = map[sbyte(str, i)]
if v ~= nil then
acc = acc * 64 + v
bits = bits + 6
if bits >= 8 then
bits = bits - 8
local p2 = (bits == 0) and 1 or (bits == 2 and 4 or (bits == 4 and 16 or 64))
local byte = mfloor(acc / p2) % 256
n = n + 1
out[n] = schar(byte)
acc = acc % p2
end
end
end
return table.concat(out)
end
local function loadTgcBannerAsset(customFile)
if not (getcustomasset and isfile and writefile) then return nil end
local dstPath = "latte_tgc_banner.jpg"
if not safeIsFile(dstPath) then
local jpg = nil
if readfile then
local f = customFile or "photo_2026-12-23_13-38-53.jpg"
for _, p in ipairs({
"latte.cc/NEW UI TEST/" .. f,
"NEW UI TEST/" .. f,
"assets/" .. f,
f,
}) do
if safeIsFile(p) then
local okRd, data = pcall(readfile, p)
if okRd and type(data) == "string" and #data > 64 then
jpg = data
break
end
end
end
end
if not jpg then
jpg = b64Decode(TGC_BANNER_B64)
end
if jpg and #jpg > 64 then
pcall(writefile, dstPath, jpg)
end
end
if safeIsFile(dstPath) then
local okId, id = pcall(getcustomasset, dstPath)
if okId and type(id) == "string" and id ~= "" then
return id
end
end
return nil
end
function P:KeyGate(opts)
opts = opts or {}
SCALE = computeScale()
local host = getGuiParent()
if not host then return false end
local oldGate = host:FindFirstChild("LatteKeyGate")
if oldGate then pcall(function() oldGate:Destroy() end) end
local titleText = opts.Title or "latte.cc"
local tgLink    = opts.Telegram or "https://t.me/lattescripts"
local tgHandle  = opts.Handle   or "t.me/lattescripts"
local lang      = (opts.Lang == "en") and "en" or ((opts.Lang == "ua" or opts.Lang == "uk") and "ua" or CURRENT_LANG)
P:SetLanguage(lang)
local STR = {
ru = {
subtitle    = "Ключ-система | Telegram",
placeholder = "Ключ",
submit      = "Проверить ключ",
getKey      = "Скопировать ссылку",
copied      = "Скопировано!",
copiedHint  = "Ссылка скопирована: " .. tgHandle,
hint        = tgHandle,
wrong       = "Неверный ключ",
empty       = "Введите ключ",
cooldown    = "Подождите %d с",
success     = "Ключ принят!",
},
ua = {
subtitle    = "Ключ-система | Telegram",
placeholder = "Ключ",
submit      = "Перевірити ключ",
getKey      = "Скопіювати посилання",
copied      = "Скопійовано!",
copiedHint  = "Посилання скопійовано: " .. tgHandle,
hint        = tgHandle,
wrong       = "Неправильний ключ",
empty       = "Введіть ключ",
cooldown    = "Зачекайте %d с",
success     = "Ключ прийнято!",
},
en = {
subtitle    = "Key System | Telegram",
placeholder = "Key",
submit      = "Verify Key",
getKey      = "Copy Link",
copied      = "Copied!",
copiedHint  = "Link copied: " .. tgHandle,
hint        = tgHandle,
wrong       = "Invalid key",
empty       = "Enter a key",
cooldown    = "Wait %ds",
success     = "Key accepted!",
},
}
local gui = mk("ScreenGui", {
Name = "LatteKeyGate",
ResetOnSpawn = false,
IgnoreGuiInset = true,
DisplayOrder = 100000,
ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, host)
local CURSOR_BIND = "LatteGateFreeCursor"
local prevMouseIcon = UserInput.MouseIconEnabled
local cursorBound = false
local modalBtn = nil
if not isMobileOnly() then
modalBtn = mk("TextButton", {
Name = "CursorUnlock",
BackgroundTransparency = 1,
Modal = true,
Size = UDim2.new(0, 0, 0, 0),
Text = "",
ZIndex = -10,
}, gui)
end
local function releaseCursor()
if cursorBound then
cursorBound = false
pcall(function() RunService:UnbindFromRenderStep(CURSOR_BIND) end)
end
if modalBtn and modalBtn.Parent then
pcall(function() modalBtn.Modal = false end)
end
if not isMobileOnly() then
pcall(function() UserInput.MouseIconEnabled = prevMouseIcon end)
end
end
if not isMobileOnly() then
pcall(function()
RunService:BindToRenderStep(CURSOR_BIND, Enum.RenderPriority.Last.Value + 1, function()
if not gui.Parent then
releaseCursor()
return
end
UserInput.MouseBehavior = Enum.MouseBehavior.Default
UserInput.MouseIconEnabled = true
end)
cursorBound = true
end)
end
local BLUR_TARGET = tonumber(opts.BlurSize) or 14
local gateBlur = nil
if Lighting and opts.Blur ~= false then
pcall(function()
local old = Lighting:FindFirstChild("LatteUIBlur")
if old then old:Destroy() end
local b = Instance.new("BlurEffect")
b.Name = "LatteUIBlur"
b.Size = 0
b.Enabled = true
b.Parent = Lighting
gateBlur = b
end)
end
local dim = mk("Frame", {
BackgroundColor3 = Color3.fromRGB(28, 21, 16),
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
Active = false,
ZIndex = 1,
}, gui)
local wrap = mk("Frame", {
Name = "GateWrap",
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 2,
}, gui)
local GW, GH = 368, 368
local gateVpScale = computeViewportFitScale(GW, GH, 16, 20)
local cardAnchorY = 0.5
local cardAnchor = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.new(0.5, 0, 0, -S(GH * 0.7)),
Size = size2(GW, GH),
ZIndex = 3,
}, wrap)
local cardScale = mk("UIScale", { Scale = gateVpScale }, cardAnchor)
local gateVpConn, gateCamConn = nil, nil
local function disconnectGateViewport()
if gateVpConn then pcall(gateVpConn.Disconnect, gateVpConn); gateVpConn = nil end
if gateCamConn then pcall(gateCamConn.Disconnect, gateCamConn); gateCamConn = nil end
end
local function syncGateScale()
if not (cardScale and cardScale.Parent) then return end
refreshGuiInset()
gateVpScale = computeViewportFitScale(GW, GH, 16, 20)
cardScale.Scale = gateVpScale
end
local function bindGateCam()
if gateVpConn then pcall(gateVpConn.Disconnect, gateVpConn); gateVpConn = nil end
local cam = Workspace.CurrentCamera
if cam then
gateVpConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(syncGateScale)
end
end
bindGateCam()
gateCamConn = Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindGateCam)
shadow(cardAnchor, 0, 0, GW, GH, 16, SHADOW_MENU, C.black, 1, 2)
local card = mk("Frame", {
BackgroundColor3 = C.panel,
BorderSizePixel = 0,
Active = true,
Size = size2(GW, GH),
ClipsDescendants = true,
ZIndex = 3,
}, cardAnchor)
corner(card, 16)
stroke(card, C.border, 1, 0.30)
local rim = mk("Frame", {
BackgroundColor3 = C.accent,
BackgroundTransparency = 0.42,
BorderSizePixel = 0,
Position = off(36, 0),
Size = UDim2.new(0, S(GW - 72), 0, math.max(1, S(2))),
ZIndex = 6,
}, card)
local rimG = Instance.new("UIGradient")
rimG.Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0, 1),
NumberSequenceKeypoint.new(0.5, 0),
NumberSequenceKeypoint.new(1, 1),
})
rimG.Parent = rim
if opts.Kitten ~= false then
task.spawn(function()
local kAsset = loadKittenAssetOnce("kitten.png")
if not kAsset or not (cardAnchor and cardAnchor.Parent) then return end
local kPx = math.max(54, math.floor(S(GH) * 0.21 + 0.5))
local kBtn = mk("ImageButton", {
Name = "LatteGateKitten",
BackgroundTransparency = 1,
BorderSizePixel = 0,
AutoButtonColor = false,
Image = kAsset,
AnchorPoint = Vector2.new(0, 1),
Position = UDim2.fromOffset(math.floor(-kPx * 0.24 + 0.5), 0),
Size = UDim2.fromOffset(kPx, kPx),
ScaleType = Enum.ScaleType.Fit,
ZIndex = 12,
}, cardAnchor)
kBtn.Activated:Connect(function() playSfx("meow") end)
end)
end
local PAD_X = 20
local FIELD_W = GW - PAD_X * 2
local emblem = mk("Frame", {
BackgroundColor3 = C.accent,
BackgroundTransparency = 0.86,
BorderSizePixel = 0,
Position = off(PAD_X, 16),
Size = size2(34, 34),
ZIndex = 5,
}, card)
cornerFull(emblem)
stroke(emblem, C.accent, 1, 0.52)
local gateLogo = buildLogo(emblem, 0, 0, 0.90)
if gateLogo then
gateLogo.AnchorPoint = Vector2.new(0.5, 0.5)
gateLogo.Position = UDim2.new(0.5, 0, 0.5, -S(0.5))
gateLogo.ZIndex = 6
for _, ch in ipairs(gateLogo:GetChildren()) do
if ch:IsA("GuiObject") then ch.ZIndex = 7 end
end
end
label(card, titleText, PAD_X + 44, 15, GW - 108, 19, {
alpha = A.mainTitle, title = true, size = 16,
yAlign = Enum.TextYAlignment.Center, z = 6,
})
local subLbl = label(card, STR[lang].subtitle, PAD_X + 44, 35, GW - 108, 15, {
alpha = A.dim, size = 11.5,
yAlign = Enum.TextYAlignment.Center, z = 6,
})
local closePill = mk("Frame", {
BackgroundColor3 = C.red,
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(GW - 40, 17),
Size = size2(26, 26),
ZIndex = 6,
}, card)
corner(closePill, 7)
local closeIcon = buildIcon("xmark15", closePill, C.icon, A.iconOff, 14)
if closeIcon then
closeIcon.frame.AnchorPoint = Vector2.new(0.5, 0.5)
closeIcon.frame.Position = UDim2.new(0.5, 0, 0.5, 0)
closeIcon.frame.ZIndex = 7
end
local gateClosePad = isTouchEnabled() and 4 or 0
local closeBtn = hitArea(card, GW - 40 - gateClosePad, 17 - gateClosePad, 26 + gateClosePad * 2, 26 + gateClosePad * 2, 9)
local BANNER_H = 124
local bannerFrame = mk("Frame", {
BackgroundColor3 = Color3.fromRGB(32, 44, 58),
BorderSizePixel = 0,
Position = off(PAD_X, 62),
Size = size2(FIELD_W, BANNER_H),
ClipsDescendants = true,
ZIndex = 4,
}, card)
corner(bannerFrame, 10)
local bannerStroke = stroke(bannerFrame, C.border, 1, 0.35)
local bannerImg = mk("ImageLabel", {
Name = "TgcBanner",
BackgroundTransparency = 1,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
Image = "",
ScaleType = Enum.ScaleType.Fit,
ZIndex = 5,
}, bannerFrame)
local bannerHit = hitArea(bannerFrame, 0, 0, FIELD_W, BANNER_H, 7)
task.spawn(function()
local bAsset = loadTgcBannerAsset(opts.BannerFile)
if bAsset and bannerImg and bannerImg.Parent then
bannerImg.Image = bAsset
end
end)
local fieldBg = mk("Frame", {
BackgroundColor3 = C.field,
BorderSizePixel = 0,
Position = off(PAD_X, 196),
Size = size2(FIELD_W, 38),
ZIndex = 4,
}, card)
corner(fieldBg, 9)
local fieldStroke = stroke(fieldBg, C.border, 1, 0.35)
local lockIcon = buildIcon("lock15", fieldBg, C.icon, A.iconOff, 15)
if lockIcon then
lockIcon.frame.AnchorPoint = Vector2.new(0, 0.5)
lockIcon.frame.Position = UDim2.new(0, S(12), 0.5, 0)
lockIcon.frame.ZIndex = 5
end
local input = mk("TextBox", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(34, 0),
Size = size2(FIELD_W - 44, 38),
Text = "",
PlaceholderText = STR[lang].placeholder,
PlaceholderColor3 = mixCol(C.cream, C.field, 0.48),
TextColor3 = C.cream,
TextTransparency = A.textOn,
ClearTextOnFocus = false,
TextXAlignment = Enum.TextXAlignment.Left,
TextYAlignment = Enum.TextYAlignment.Center,
ZIndex = 6,
}, fieldBg)
applyFont(input, FACE_TEXT, FONT_ENUM, S(13.5), false)
input.Focused:Connect(function()
tween(fieldStroke, { Color = C.accent, Transparency = 0.20 }, L.motionColour)
tween(fieldBg, { BackgroundColor3 = C.panel }, L.motionColour)
if lockIcon then lockIcon.setTint(C.accent, 0.08, true) end
if isTouchEnabled() and cardAnchor and cardAnchor.Parent then
local vp = viewportSize()
local halfCard = (S(GH) * gateVpScale) * 0.5
local minAnchorY = clamp((cachedGuiInset.Y + halfCard + 10) / math.max(vp.Y, 1), 0.28, 0.48)
cardAnchorY = math.max(0.34, minAnchorY)
tweenTimed(cardAnchor, { Position = UDim2.new(0.5, 0, cardAnchorY, 0) }, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
end
end)
input.FocusLost:Connect(function()
tween(fieldStroke, { Color = C.border, Transparency = 0.35 }, L.motionColour)
tween(fieldBg, { BackgroundColor3 = C.field }, L.motionColour)
if lockIcon then lockIcon.setTint(C.icon, A.iconOff, true) end
if isTouchEnabled() and cardAnchor and cardAnchor.Parent then
cardAnchorY = 0.5
tweenTimed(cardAnchor, { Position = UDim2.new(0.5, 0, cardAnchorY, 0) }, 0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
end
end)
local BTN_GAP = 8
local BTN_W = (FIELD_W - BTN_GAP) * 0.5
local BTN_H = 36
local BTN_Y = 244
local SOFT_COPY_BG  = C.field
local SOFT_COPY_HOT = C.fieldHot
local SOFT_OK_BG    = C.accent
local SOFT_OK_HOT   = Color3.fromRGB(205, 162, 120)
local SOFT_OK_EDGE  = Color3.fromRGB(192, 150, 110)
local tgWrap = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = off(PAD_X + BTN_W * 0.5, BTN_Y + BTN_H * 0.5),
Size = size2(BTN_W, BTN_H),
ZIndex = 4,
}, card)
local tgScale = mk("UIScale", { Scale = 1 }, tgWrap)
local tgBg = mk("Frame", {
BackgroundColor3 = SOFT_COPY_BG,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 4,
}, tgWrap)
corner(tgBg, 9)
local tgStroke = stroke(tgBg, C.border, 1, 0.32)
local tgLbl = label(tgBg, STR[lang].getKey, 6, 0, BTN_W - 12, BTN_H, {
alpha = A.text, title = true, size = 11.5,
xAlign = Enum.TextXAlignment.Center, yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd, z = 5,
})
local tgHit = hitArea(tgBg, 0, 0, BTN_W, BTN_H, 7)
local submitWrap = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = off(PAD_X + BTN_W + BTN_GAP + BTN_W * 0.5, BTN_Y + BTN_H * 0.5),
Size = size2(BTN_W, BTN_H),
ZIndex = 4,
}, card)
local submitScale = mk("UIScale", { Scale = 1 }, submitWrap)
local submitBg = mk("Frame", {
BackgroundColor3 = SOFT_OK_BG,
BorderSizePixel = 0,
Size = UDim2.new(1, 0, 1, 0),
ZIndex = 4,
}, submitWrap)
corner(submitBg, 9)
local submitStroke = stroke(submitBg, SOFT_OK_EDGE, 1, 0.42)
local submitLbl = label(submitBg, STR[lang].submit, 6, 0, BTN_W - 12, BTN_H, {
colour = C.cream, alpha = A.textOn, title = true, size = 11.5,
xAlign = Enum.TextXAlignment.Center, yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd, z = 5,
})
local submitHit = hitArea(submitBg, 0, 0, BTN_W, BTN_H, 7)
local statusLbl = label(card, STR[lang].hint, PAD_X, 290, FIELD_W, 18, {
alpha = A.dim, size = 11.5,
xAlign = Enum.TextXAlignment.Center, yAlign = Enum.TextYAlignment.Center,
truncate = Enum.TextTruncate.AtEnd, z = 5,
})
mk("Frame", {
BackgroundColor3 = C.border,
BackgroundTransparency = 0.60,
BorderSizePixel = 0,
Position = off(PAD_X, 318),
Size = UDim2.new(0, S(FIELD_W), 0, 1),
ZIndex = 4,
}, card)
local LANG_ORDER = { "ru", "ua", "en" }
local LANG_SLOT_W = 36
local LANG_CAP_W = LANG_SLOT_W * 3 + 4
local LANG_CAP_H = 26
local function langSlotX(code)
if code == "ua" then return 2 + LANG_SLOT_W end
if code == "en" then return 2 + LANG_SLOT_W * 2 end
return 2
end
local langCap = mk("Frame", {
BackgroundColor3 = C.pill,
BorderSizePixel = 0,
Position = off((GW - LANG_CAP_W) * 0.5, 329),
Size = size2(LANG_CAP_W, LANG_CAP_H),
ZIndex = 5,
}, card)
corner(langCap, 8)
stroke(langCap, C.border, 1, 0.42)
local langActivePill = mk("Frame", {
BackgroundColor3 = C.panel,
BorderSizePixel = 0,
Position = off(langSlotX(lang), 2),
Size = size2(LANG_SLOT_W, LANG_CAP_H - 4),
ZIndex = 6,
}, langCap)
corner(langActivePill, 6)
stroke(langActivePill, C.accent, 1, 0.32)
local FLAG_W, FLAG_H = 22, 14
local FLAG_WHITE = Color3.fromRGB(248, 245, 240)
local FLAG_RU_BLUE = Color3.fromRGB(47, 99, 176)
local FLAG_RU_RED  = Color3.fromRGB(206, 67, 64)
local FLAG_UA_BLUE = Color3.fromRGB(46, 120, 201)
local FLAG_UA_GOLD = Color3.fromRGB(233, 191, 62)
local FLAG_EN_NAVY = Color3.fromRGB(33, 61, 120)
local FLAG_EN_RED  = Color3.fromRGB(201, 61, 66)
local function buildFlagGraphic(parentSlot, code, isActive)
local wrap = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
Size = size2(FLAG_W, FLAG_H),
ZIndex = 7,
}, parentSlot)
local flagScale = mk("UIScale", { Scale = isActive and 1.0 or 0.90 }, wrap)
local baseBg = (code == "ru" and FLAG_WHITE) or (code == "ua" and FLAG_UA_BLUE) or FLAG_EN_NAVY
local body = mk("Frame", {
BackgroundColor3 = baseBg,
BorderSizePixel = 0,
Size = UDim2.fromScale(1, 1),
ClipsDescendants = true,
ZIndex = 7,
}, wrap)
corner(body, 3)
local flagStroke = stroke(body, isActive and C.accent or C.border, 1, isActive and 0.28 or 0.52)
local function addBand(sz, pos, col, rot, z)
return mk("Frame", {
BackgroundColor3 = col,
BorderSizePixel = 0,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = pos,
Size = sz,
Rotation = rot or 0,
ZIndex = z or 8,
}, body)
end
if code == "ru" then
addBand(UDim2.fromScale(1.04, 0.35), UDim2.fromScale(0.5, 0.5), FLAG_RU_BLUE, 0, 8)
addBand(UDim2.fromScale(1.04, 0.35), UDim2.fromScale(0.5, 0.84), FLAG_RU_RED, 0, 8)
elseif code == "ua" then
addBand(UDim2.fromScale(1.04, 0.52), UDim2.fromScale(0.5, 0.75), FLAG_UA_GOLD, 0, 8)
else
local angle = math.deg(math.atan2(FLAG_H, FLAG_W))
local center = UDim2.fromScale(0.5, 0.5)
addBand(UDim2.fromScale(1.45, 0.21), center, FLAG_WHITE, angle, 8)
addBand(UDim2.fromScale(1.45, 0.21), center, FLAG_WHITE, -angle, 8)
addBand(UDim2.fromScale(1.45, 0.095), center, FLAG_EN_RED, angle, 9)
addBand(UDim2.fromScale(1.45, 0.095), center, FLAG_EN_RED, -angle, 9)
addBand(UDim2.fromScale(1.04, 0.34), center, FLAG_WHITE, 0, 10)
addBand(UDim2.fromScale(0.24, 1.04), center, FLAG_WHITE, 0, 10)
addBand(UDim2.fromScale(1.04, 0.19), center, FLAG_EN_RED, 0, 11)
addBand(UDim2.fromScale(0.13, 1.04), center, FLAG_EN_RED, 0, 11)
end
local veil = mk("Frame", {
BackgroundColor3 = C.pill,
BackgroundTransparency = isActive and 1 or 0.44,
BorderSizePixel = 0,
Size = UDim2.fromScale(1, 1),
ZIndex = 12,
}, body)
corner(veil, 3)
return { scale = flagScale, stroke = flagStroke, veil = veil }
end
local langFlags = {}
local langHits = {}
for idx, code in ipairs(LANG_ORDER) do
local sx = 2 + (idx - 1) * LANG_SLOT_W
local slot = mk("Frame", {
BackgroundTransparency = 1,
BorderSizePixel = 0,
Position = off(sx, 0),
Size = size2(LANG_SLOT_W, LANG_CAP_H),
ZIndex = 7,
}, langCap)
langFlags[code] = buildFlagGraphic(slot, code, lang == code)
langHits[code] = hitArea(langCap, sx, 0, LANG_SLOT_W, LANG_CAP_H, 14)
end
local done = false
local closing = false
local accepted = false
local failedCount = 0
local lockUntil = 0
local copyStamp = 0
local function setStatus(msg, col, alpha)
statusLbl.Text = msg
statusLbl.TextColor3 = col or C.cream
statusLbl.TextTransparency = alpha or A.dim
end
local function shakeCard()
task.spawn(function()
local offsets = { -9, 9, -6, 6, -3, 3, 0 }
for _, dx in ipairs(offsets) do
if not (cardAnchor and cardAnchor.Parent) then return end
tweenTimed(cardAnchor, { Position = UDim2.new(0.5, S(dx), cardAnchorY, 0) }, 0.04, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
task.wait(0.04)
end
end)
end
local function applyLang(newLang)
if newLang == lang or not STR[newLang] then return end
lang = newLang
P:SetLanguage(lang)
playSfx("tab")
local s = STR[lang]
subLbl.Text = s.subtitle
input.PlaceholderText = s.placeholder
submitLbl.Text = s.submit
if os.clock() > copyStamp then
tgLbl.Text = s.getKey
end
if not done then
setStatus(s.hint, C.cream, A.dim)
end
tween(langActivePill, { Position = off(langSlotX(lang), 2) }, L.motionTab, Enum.EasingStyle.Quint)
for _, code in ipairs(LANG_ORDER) do
local fl = langFlags[code]
if fl then
local act = (lang == code)
tween(fl.scale, { Scale = act and 1.0 or 0.90 }, L.motionCheck, Enum.EasingStyle.Quint)
tween(fl.veil, { BackgroundTransparency = act and 1 or 0.44 }, L.motionColour)
tween(fl.stroke, { Color = act and C.accent or C.border, Transparency = act and 0.28 or 0.52 }, L.motionColour)
end
end
end
for _, code in ipairs(LANG_ORDER) do
langHits[code].Activated:Connect(function() applyLang(code) end)
hoverBind(langHits[code], function()
local fl = langFlags[code]
if fl and lang ~= code then
tween(fl.scale, { Scale = 0.97 }, L.motionCheck, Enum.EasingStyle.Quad)
tween(fl.veil, { BackgroundTransparency = 0.18 }, L.motionColour)
end
end, function()
local fl = langFlags[code]
if fl and lang ~= code then
tween(fl.scale, { Scale = 0.90 }, L.motionCheck, Enum.EasingStyle.Quad)
tween(fl.veil, { BackgroundTransparency = 0.44 }, L.motionColour)
end
end)
end
hoverBind(closeBtn, function()
playSfx("hover")
tween(closePill, { BackgroundTransparency = 0.84 }, L.motionColour)
if closeIcon then closeIcon.setTint(C.red, 0.05, true) end
end, function()
tween(closePill, { BackgroundTransparency = 1 }, L.motionColour)
if closeIcon then closeIcon.setTint(C.icon, A.iconOff, true) end
end)
hoverBind(submitHit, function()
playSfx("hover")
tween(submitBg, { BackgroundColor3 = SOFT_OK_HOT }, L.motionColour)
tween(submitStroke, { Color = C.accent, Transparency = 0.25 }, L.motionColour)
tween(submitScale, { Scale = 1.012 }, L.motionCheck, Enum.EasingStyle.Quad)
end, function()
tween(submitBg, { BackgroundColor3 = SOFT_OK_BG }, L.motionColour)
tween(submitStroke, { Color = SOFT_OK_EDGE, Transparency = 0.25 }, L.motionColour)
tween(submitScale, { Scale = 1 }, L.motionCheck, Enum.EasingStyle.Quad)
end)
submitHit.InputBegan:Connect(function(inp)
local ut = inp.UserInputType
if ut == Enum.UserInputType.MouseButton1 or ut == Enum.UserInputType.Touch then
tween(submitScale, { Scale = 0.98 }, L.motionCheck, Enum.EasingStyle.Quad)
end
end)
submitHit.InputEnded:Connect(function(inp)
local ut = inp.UserInputType
if ut == Enum.UserInputType.MouseButton1 or ut == Enum.UserInputType.Touch then
tween(submitScale, { Scale = 1 }, L.motionCheck, Enum.EasingStyle.Back)
end
end)
local function doCopyLink()
playSfx("click")
copyClipboard(tgLink)
copyStamp = os.clock() + 2.2
tgLbl.Text = STR[lang].copied
setStatus(STR[lang].copiedHint, C.green, 0.06)
tween(tgScale, { Scale = 0.97 }, L.motionCheck, Enum.EasingStyle.Quad)
task.delay(0.08, function()
if tgScale and tgScale.Parent then
tween(tgScale, { Scale = 1 }, L.motionCheck, Enum.EasingStyle.Back)
end
end)
task.delay(2.2, function()
if os.clock() >= copyStamp - 0.05 and tgLbl and tgLbl.Parent then
tgLbl.Text = STR[lang].getKey
if not closing and not done then
setStatus(STR[lang].hint, C.cream, A.dim)
end
end
end)
end
hoverBind(tgHit, function()
playSfx("hover")
tween(tgBg, { BackgroundColor3 = SOFT_COPY_HOT }, L.motionColour)
tween(tgStroke, { Color = SOFT_OK_EDGE, Transparency = 0.20 }, L.motionColour)
tween(tgLbl, { TextTransparency = A.textOn }, L.motionColour)
end, function()
tween(tgBg, { BackgroundColor3 = SOFT_COPY_BG }, L.motionColour)
tween(tgStroke, { Color = C.border, Transparency = 0.35 }, L.motionColour)
tween(tgLbl, { TextTransparency = A.text }, L.motionColour)
end)
tgHit.Activated:Connect(doCopyLink)
hoverBind(bannerHit, function()
playSfx("hover")
tween(bannerStroke, { Color = C.accent, Transparency = 0.22 }, L.motionColour)
end, function()
tween(bannerStroke, { Color = C.border, Transparency = 0.35 }, L.motionColour)
end)
bannerHit.Activated:Connect(doCopyLink)
local doneSignal = Instance.new("BindableEvent")
local function releaseGateWait()
if not done then
done = true
pcall(doneSignal.Fire, doneSignal)
end
end
local ancConn = gui.AncestryChanged:Connect(function(_, newParent)
if not newParent then
releaseGateWait()
end
end)
local function finish(okResult)
if closing then return end
closing = true
accepted = okResult
disconnectGateViewport()
releaseCursor()
if okResult then
pcall(fadeOutSubtree, cardAnchor, 0.20)
pcall(tweenTimed, cardAnchor, { Position = UDim2.new(0.5, 0, cardAnchorY, S(16)) }, 0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
task.wait(0.24)
if gui and gui.Parent then pcall(gui.Destroy, gui) end
else
pcall(fadeOutSubtree, cardAnchor, 0.18)
pcall(tweenTimed, cardAnchor, { Position = UDim2.new(0.5, 0, cardAnchorY, S(14)) }, 0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
pcall(tweenTimed, dim, { BackgroundTransparency = 1 }, 0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
if gateBlur and gateBlur.Parent then
pcall(function()
tweenTimed(gateBlur, { Size = 0 }, 0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end)
end
task.wait(0.22)
if gateBlur and gateBlur.Parent then pcall(gateBlur.Destroy, gateBlur) end
if gui and gui.Parent then pcall(gui.Destroy, gui) end
end
releaseGateWait()
end
local function trySubmit()
if closing or done then return end
local now = os.clock()
if now < lockUntil then
local rem = math.max(1, math.ceil(lockUntil - now))
playSfx("close")
setStatus(string.format(STR[lang].cooldown, rem), C.red, 0.08)
shakeCard()
return
end
local raw = input.Text or ""
local trimmed = raw:gsub("^%s*(.-)%s*$", "%1")
if trimmed == "" then
playSfx("close")
setStatus(STR[lang].empty, C.red, 0.08)
shakeCard()
return
end
if verifyKeyInput(trimmed, opts) then
closing = true
input.Text = ""
playSfx("meow")
setStatus(STR[lang].success, C.green, 0.04)
tween(fieldStroke, { Color = C.green, Transparency = 0.15 }, L.motionColour)
tween(submitBg, { BackgroundColor3 = C.green }, L.motionColour)
tween(submitStroke, { Color = C.green, Transparency = 0.15 }, L.motionColour)
task.delay(0.38, function()
closing = false
finish(true)
end)
else
failedCount = failedCount + 1
playSfx("close")
if failedCount >= 5 then
local waitSec = math.min(15, (failedCount - 4) * 3)
lockUntil = os.clock() + waitSec
setStatus(string.format(STR[lang].cooldown, waitSec), C.red, 0.08)
else
setStatus(STR[lang].wrong, C.red, 0.08)
end
tween(fieldStroke, { Color = C.red, Transparency = 0.15 }, L.motionColour)
shakeCard()
task.delay(0.45, function()
if not done and fieldStroke and fieldStroke.Parent then
tween(fieldStroke, { Color = C.border, Transparency = 0.35 }, L.motionColour)
end
end)
end
end
submitHit.Activated:Connect(trySubmit)
input.FocusLost:Connect(function(enterPressed)
if enterPressed then trySubmit() end
end)
closeBtn.Activated:Connect(function()
playSfx("close")
finish(false)
end)
playSfx("open")
tweenTimed(cardAnchor, { Position = UDim2.new(0.5, 0, cardAnchorY, 0) }, 0.48, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
tweenTimed(dim, { BackgroundTransparency = 0.87 }, 0.36, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
if gateBlur and gateBlur.Parent then
pcall(function()
tweenTimed(gateBlur, { Size = BLUR_TARGET }, 0.36, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
end)
end
if not done and gui.Parent then
doneSignal.Event:Wait()
end
if ancConn then pcall(ancConn.Disconnect, ancConn) end
pcall(doneSignal.Destroy, doneSignal)
disconnectGateViewport()
releaseCursor()
return accepted
end
end
function P:IsTouchEnabled()
return isTouchEnabled()
end
function P:IsTouchPreferred()
return isTouchPreferred()
end
function P:IsMobileOnly()
return isMobileOnly()
end
P._version = "3.4.0"
P._brand = "latte.cc"
P._iconMode = ICON_MODE
P._scale = function() return SCALE end
P._colours = C
P._defaultAccent = DEFAULT_ACCENT
return P
end)()
return Latte
