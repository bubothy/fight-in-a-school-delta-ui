-- Delta replica window (v2.748.1527) for Roblox. Frames only, no images.
-- Load with a loadstring line; see README.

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

-- Icon parts are drawn in a unit square, so one glyph fits any size.
local function part(h, x, y, w, hh, rot, c, r)
	return mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, hh), Rotation = rot or 0,
		BackgroundColor3 = c, BorderSizePixel = 0,
	}, h) and rnd(mk and h:GetChildren()[#h:GetChildren()] or h, r or 999)
end
