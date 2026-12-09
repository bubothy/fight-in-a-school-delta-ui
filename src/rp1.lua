-- Delta replica window (v2.748.1527) for Roblox. Frames only, no images.

local R = { Version = "2.748.1527", _tabs = {}, _logs = {}, _conns = {}, _rects = {} }
local ENV = getgenv and getgenv() or _G
if ENV.DeltaReplica then
	pcall(function() ENV.DeltaReplica:Destroy() end)
end
ENV.DeltaReplica = R

local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer
local FONT = Enum.Font.Gotham
local FB = Enum.Font.GothamBold
local MONO = Enum.Font.Code
local TOUCH = UIS.TouchEnabled and not UIS.KeyboardEnabled

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Colours measured from the reference image (8x8 averages).
local PAL = {
	win = rgb(26, 32, 38),
	bar = rgb(20, 26, 32),
	nav = rgb(44, 51, 57),
	btn = rgb(56, 66, 79),
	btnDark = rgb(25, 27, 31),
	blue = rgb(0, 113, 244),
	text = rgb(231, 233, 237),
	dim = rgb(150, 155, 163),
	code = rgb(238, 240, 244),
	num = rgb(112, 117, 124),
	white = rgb(255, 255, 255),
}
-- A = BackgroundTransparency, so 0.12 means alpha 0.88.
local A = { win = 0.12, bar = 0.10, nav = 0.12, btn = 0.16, btnDark = 0.06, small = 0.90 }

local gui = Instance.new("ScreenGui")
gui.Name = "DeltaReplica"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 120
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local blur
pcall(function()
	blur = Instance.new("BlurEffect")
	blur.Size = 16
	blur.Parent = game:GetService("Lighting")
end)

local function mk(cls, props, par)
	local o = Instance.new(cls)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	if par then o.Parent = par end
	return o
end
local function rnd(o, r)
	mk("UICorner", { CornerRadius = UDim.new(0, r or 999) }, o)
	return o
end
local function edge(o, c, t)
	mk("UIStroke", { Color = c, Thickness = t or 1.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	return o
end

-- Icon parts live in a unit square, so one glyph fits any size.
local function part(h, x, y, w, hh, rot, c, r)
	local f = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, hh), Rotation = rot or 0,
		BackgroundColor3 = c, BorderSizePixel = 0,
	}, h)
	rnd(f, r or 999)
	return f
end
local function ring(h, x, y, w, hh, c, t, r)
	local f = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, hh), BackgroundTransparency = 1,
	}, h)
	rnd(f, r or 999)
	edge(f, c, t or 1.6)
	return f
end

local GLYPH = {}
GLYPH.x = function(h, c)
	part(h, 0.5, 0.5, 0.68, 0.10, 45, c)
	part(h, 0.5, 0.5, 0.68, 0.10, -45, c)
end
GLYPH.home = function(h, c)
	part(h, 0.5, 0.30, 0.54, 0.10, 42, c)
	part(h, 0.5, 0.30, 0.54, 0.10, -42, c)
	ring(h, 0.5, 0.62, 0.46, 0.40, c, 1.6, 3)
end
GLYPH.terminal = function(h, c)
	ring(h, 0.5, 0.5, 0.88, 0.74, c, 1.6, 4)
	part(h, 0.34, 0.44, 0.24, 0.09, 45, c)
	part(h, 0.34, 0.58, 0.24, 0.09, -45, c)
	part(h, 0.64, 0.66, 0.22, 0.09, 0, c)
end
GLYPH.gamepad = function(h, c)
	ring(h, 0.5, 0.44, 0.90, 0.52, c, 1.6, 8)
	part(h, 0.24, 0.76, 0.18, 0.26, 0, c, 6)
	part(h, 0.76, 0.76, 0.18, 0.26, 0, c, 6)
end
GLYPH.cloud = function(h, c)
	ring(h, 0.5, 0.60, 0.66, 0.34, c, 1.5, 999)
	ring(h, 0.36, 0.44, 0.30, 0.30, c, 1.5, 999)
	ring(h, 0.60, 0.40, 0.34, 0.34, c, 1.5, 999)
end
GLYPH.gear = function(h, c)
	ring(h, 0.5, 0.5, 0.48, 0.48, c, 1.6, 999)
	for i = 0, 7 do
		local a = math.rad(i * 45)
		part(h, 0.5 + math.cos(a) * 0.33, 0.5 + math.sin(a) * 0.33, 0.20, 0.09, i * 45, c)
	end
end
GLYPH.file = function(h, c)
	ring(h, 0.5, 0.5, 0.62, 0.82, c, 1.5, 3)
	part(h, 0.66, 0.27, 0.20, 0.07, 45, c)
end
GLYPH.docplus = function(h, c)
	ring(h, 0.46, 0.48, 0.54, 0.76, c, 1.5, 3)
	part(h, 0.60, 0.26, 0.18, 0.06, 45, c)
	part(h, 0.70, 0.72, 0.26, 0.08, 0, c)
	part(h, 0.70, 0.72, 0.08, 0.26, 0, c)
end
GLYPH.clipboard = function(h, c)
	ring(h, 0.5, 0.56, 0.60, 0.72, c, 1.5, 3)
	part(h, 0.5, 0.21, 0.34, 0.13, 0, c, 3)
end
GLYPH.wifi = function(h, c)
	part(h, 0.5, 0.32, 0.70, 0.09, 0, c)
	part(h, 0.5, 0.50, 0.46, 0.09, 0, c)
	part(h, 0.5, 0.66, 0.22, 0.09, 0, c)
	part(h, 0.5, 0.82, 0.10, 0.10, 0, c)
end
GLYPH.bolt = function(h, c)
	part(h, 0.42, 0.36, 0.44, 0.11, 38, c)
	part(h, 0.58, 0.64, 0.44, 0.11, 38, c)
end
GLYPH.chevron = function(h, c)
	part(h, 0.45, 0.39, 0.30, 0.10, 40, c)
	part(h, 0.45, 0.61, 0.30, 0.10, -40, c)
end
GLYPH.play = function(h, c)
	part(h, 0.33, 0.50, 0.10, 0.40, 0, c)
	part(h, 0.50, 0.33, 0.36, 0.10, -30, c)
	part(h, 0.50, 0.67, 0.36, 0.10, 30, c)
end
GLYPH.clock = function(h, c)
	ring(h, 0.5, 0.5, 0.86, 0.86, c, 1.6, 999)
	part(h, 0.5, 0.41, 0.06, 0.22, 0, c)
	part(h, 0.58, 0.55, 0.18, 0.06, 0, c)
end
GLYPH.key = function(h, c)
	ring(h, 0.34, 0.42, 0.36, 0.36, c, 1.6, 999)
	part(h, 0.62, 0.60, 0.40, 0.09, -38, c)
	part(h, 0.74, 0.74, 0.09, 0.16, -38, c)
end
GLYPH.delta = function(h, c)
	part(h, 0.5, 0.28, 0.66, 0.10, 30, c)
	part(h, 0.5, 0.28, 0.66, 0.10, -30, c)
	part(h, 0.5, 0.72, 0.58, 0.10, 0, c)
end

local function glyph(par, name, size, color)
	local h = mk("Frame", {
		Name = "Glyph", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size),
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	}, par)
	local fn = GLYPH[name]
	if fn then fn(h, color or PAL.text) end
	return h
end

local function tw(text, size, bold)
	local ok, v = pcall(function()
		local svc = game:GetService("TextService")
		return svc:GetTextSize(tostring(text), size, bold and FB or FONT, Vector2.new(4000, 200))
	end)
	if ok and v then return math.ceil(v.X) end
	return math.ceil(#tostring(text) * size * 0.56)
end

local function pill(par, h, kind, name)
	local f = mk("Frame", {
		Name = name or "Pill",
		BackgroundColor3 = (kind == "small") and PAL.white or ((kind == "nav") and PAL.nav or PAL.bar),
		BackgroundTransparency = (kind == "small") and A.small or ((kind == "nav") and A.nav or A.bar),
		Size = UDim2.fromOffset(h * 2, h), BorderSizePixel = 0,
	}, par)
	return rnd(f, h / 2)
end

pcall(function() game:GetService("CoreGui") end)
