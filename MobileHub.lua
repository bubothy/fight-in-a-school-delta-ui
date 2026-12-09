--[[ MobileHub.lua - Fight In A School mobile hub.
	One file, one ScreenGui, fixed offsets only: no UIScale, no AutomaticSize,
	no pages, no AbsoluteSize maths. All card maths is in layoutChunks().
	Every icon is drawn from Frames: no image id, no emoji, no texture.
	load.lua downloads this file and calls MobileHub.Run().
	MobileHub.Build(width) is the same build with a forced root width (tests). ]]

local VERSION = "1.2.0"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Lighting = game:GetService("Lighting")
local LP = Players.LocalPlayer
local Stats, LogService, CoreGuiService = nil, nil, nil
pcall(function() Stats = game:GetService("Stats") end)
pcall(function() LogService = game:GetService("LogService") end)
pcall(function() CoreGuiService = game:GetService("CoreGui") end)

local HEADER_H, SEARCH_H = 56, 42
local TABBAR_H, TAB_H = 62, 62
local CARD_TOP, CARD_PAD, ROW_H = 40, 12, 56
local GAP, PAD, TOAST_H = 8, 8, 34
local COLUMN_GAP = 10
local TWO_COLUMN_MIN = 860
local BOTTOM_PAD = 12
local C = {
	top = Color3.fromRGB(18, 22, 29),
	bottom = Color3.fromRGB(11, 14, 19),
	body = Color3.fromRGB(16, 19, 25),
	card = Color3.fromRGB(23, 28, 36),
	cardHead = Color3.fromRGB(27, 32, 40),
	hover = Color3.fromRGB(30, 36, 46),
	text = Color3.fromRGB(236, 239, 243),
	sub = Color3.fromRGB(138, 148, 163),
	white = Color3.fromRGB(255, 255, 255),
	red = Color3.fromRGB(255, 92, 92),
	trackOff = Color3.fromRGB(42, 47, 56),
	black = Color3.fromRGB(0, 0, 0),
}
local ACCENTS = {
	Combat = Color3.fromRGB(59, 130, 246),
	Player = Color3.fromRGB(34, 197, 94),
	Visuals = Color3.fromRGB(168, 85, 247),
	Utility = Color3.fromRGB(245, 158, 11),
	Settings = Color3.fromRGB(100, 116, 139),
}
local H = {
	version = VERSION, errors = {}, logs = {}, tabs = {}, rows = {},
	connections = {}, flags = {}, tints = {}, search = "",
	active = 1, canvas = 0, rootWidth = 0, twoColumns = false,
	accent = ACCENTS.Combat,
}

local function clamp(value, low, high)
	if value < low then return low end
	if value > high then return high end
	return value
end

local function udim(x, y) return UDim2.fromOffset(x, y) end

local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in pairs(props) do inst[key] = value end
	inst.Parent = parent
	return inst
end

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = inst
end

local function outline(inst, transparency, thickness, color)
	local s = Instance.new("UIStroke")
	s.Color = color or C.white
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0.92
	s.Parent = inst
	return s
end

local function gradient(inst, fromColor, toColor, rotation)
	local g = Instance.new("UIGradient")
	g.Rotation = rotation or 90
	if fromColor and toColor then
		g.Color = NumberSequence.new({ NumberSequenceKeypoint.new(0, fromColor), NumberSequenceKeypoint.new(1, toColor) })
	end
	g.Parent = inst
	return g
end

local function transparencyGradient(inst, top, bottom, rotation)
	local g = Instance.new("UIGradient")
	g.Rotation = rotation or 90
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, top), NumberSequenceKeypoint.new(1, bottom) })
	g.Parent = inst
	return g
end

local function label(parent, text, size, position, color, textSize)
	return new("TextLabel", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Text = text or "",
		TextSize = textSize or 13, Font = Enum.Font.GothamMedium,
		TextColor3 = color or C.text, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd, Size = size, Position = position,
	}, parent)
end

-- Icons: every one is drawn from 2 to 5 Frames. No image, no emoji, no texture.
local function drawIcon(parent, kind, size, color)
	local holder = new("Frame", {
		Name = "Icon", BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = udim(size, size),
	}, parent)
	local mid = math.floor(size / 2)
	local pieces = {}
	local strokes = {}

	local function shape(x, y, w, h, radius, rotation)
		local f = new("Frame", {
			Name = "Piece", BackgroundColor3 = color, BorderSizePixel = 0,
			Position = udim(x, y), Size = udim(w, h),
		}, holder)
		if radius and radius > 0 then corner(f, radius) end
		if rotation then f.Rotation = rotation end
		pieces[#pieces + 1] = f
		return f
	end

	local function ring(x, y, w, h)
		local f = new("Frame", {
			Name = "Ring", BackgroundTransparency = 1, BorderSizePixel = 0,
			Position = udim(x, y), Size = udim(w, h),
		}, holder)
		corner(f, math.floor(math.min(w, h) / 2))
		local stroke = Instance.new("UIStroke")
		stroke.Color = color
		stroke.Thickness = 2
		stroke.Parent = f
		strokes[#strokes + 1] = stroke
		return f
	end

	if kind == "combat" then
		local d = math.floor(size * 0.6)
		ring(math.floor((size - d) / 2), math.floor((size - d) / 2), d, d)
		shape(mid - 1, 0, 2, size, 1)
		shape(0, mid - 1, size, 2, 1)
	elseif kind == "player" then
		local head = math.max(6, math.floor(size * 0.36))
		shape(math.floor((size - head) / 2), math.floor(size * 0.08), head, head, math.floor(head / 2))
		shape(math.floor(size * 0.18), math.floor(size * 0.6), math.floor(size * 0.64), math.max(4, math.floor(size * 0.26)), 3)
	elseif kind == "visuals" then
		local h = math.max(8, math.floor(size * 0.56))
		ring(0, math.floor((size - h) / 2), size, h)
		local pupil = math.max(4, math.floor(size * 0.22))
		shape(math.floor((size - pupil) / 2), math.floor((size - pupil) / 2), pupil, pupil, math.floor(pupil / 2))
	elseif kind == "utility" then
		shape(mid - 1, math.floor(size * 0.2), 3, math.max(8, math.floor(size * 0.6)), 1)
		local head = math.max(5, math.floor(size * 0.3))
		shape(mid - math.floor(head / 2), 1, head, head, math.floor(head / 2))
		shape(mid - math.floor(head / 2), size - head - 1, head, head, math.floor(head / 2))
	elseif kind == "settings" then
		local d = math.floor(size * 0.52)
		ring(math.floor((size - d) / 2), math.floor((size - d) / 2), d, d)
		shape(mid - 1, 0, 2, size, 1)
		shape(0, mid - 1, size, 2, 1)
		shape(mid - 1, 0, 2, size, 1, 45)
		shape(mid - 1, 0, 2, size, 1, -45)
	elseif kind == "search" then
		local d = math.max(8, math.floor(size * 0.6))
		ring(0, 0, d, d)
		shape(d - 3, d - 3, 2, math.max(4, size - d + 1), 1, 45)
	elseif kind == "close" then
		shape(mid - 1, 2, 2, math.max(6, size - 4), 1, 45)
		shape(mid - 1, 2, 2, math.max(6, size - 4), 1, -45)
	elseif kind == "minimize" then
		shape(math.floor(size * 0.15), mid - 1, math.max(4, math.floor(size * 0.32)), 2, 1)
		shape(math.floor(size * 0.53), mid - 1, math.max(4, math.floor(size * 0.32)), 2, 1)
	elseif kind == "chevron" then
		shape(mid - 4, mid - 4, 2, math.max(4, math.floor(size * 0.42)), 1, -45)
		shape(mid + 2, mid - 4, 2, math.max(4, math.floor(size * 0.42)), 1, 45)
	else
		local dot = math.max(3, math.floor(size * 0.22))
		local gap = math.max(2, math.floor(size * 0.12))
		local start = math.floor((size - dot * 2 - gap) / 2)
		shape(start, start, dot, dot, 1)
		shape(start + dot + gap, start, dot, dot, 1)
		shape(start, start + dot + gap, dot, dot, 1)
		shape(start + dot + gap, start + dot + gap, dot, dot, 1)
	end
	return holder, function(newColor)
		for _, piece in ipairs(pieces) do piece.BackgroundColor3 = newColor end
		for _, stroke in ipairs(strokes) do stroke.Color = newColor end
	end
end

local function tween(inst, time, props)
	local ok, t = pcall(function()
		return TweenService:Create(inst, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	end)
	if ok and t then t:Play() end
end

local function addTint(fn)
	H.tints[#H.tints + 1] = fn
end

local base = setmetatable({}, { __mode = "k" })

local function flash(btn)
	local from = base[btn]
	if from == nil then from = 0 end
	btn.BackgroundTransparency = clamp(from + 0.45, 0, 0.95)
	tween(btn, 0.15, { BackgroundTransparency = from })
end

local function button(parent, position, size, color, radius, transparency)
	local b = new("TextButton", {
		AutoButtonColor = false, Text = "", BackgroundColor3 = color or C.card,
		BackgroundTransparency = transparency or 0, BorderSizePixel = 0,
		Position = position, Size = size,
	}, parent)
	corner(b, radius or 8)
	base[b] = transparency or 0
	b.Activated:Connect(function() flash(b) end)
	return b
end

local function track(connection)
	H.connections[#H.connections + 1] = connection
	return connection
end
