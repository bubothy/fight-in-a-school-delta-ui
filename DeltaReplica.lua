--[[
	DeltaReplica.lua  ·  Delta window replica (v2.748.1527)
	One file. No assets. Icons drawn with thin Frames.
	Design canvas: 1280 x 591, the size of the reference image.
]]
local ENV = (getgenv and getgenv()) or _G
local NAME = "DeltaReplica"
pcall(function()
	local old = ENV.DeltaReplica
	if type(old) == "table" and type(old.Destroy) == "function" then old:Destroy() end
end)
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")
local LP = Players.LocalPlayer
local TOUCH = UIS.TouchEnabled == true
local MONO = Enum.Font.Code
local FONT = Enum.Font.Gotham
local FB = Enum.Font.GothamBold

local function mk(c, p, par)
	local i = Instance.new(c)
	if p then
		for k, v in pairs(p) do
			if k ~= "Parent" then i[k] = v end
		end
	end
	if par then i.Parent = par end
	return i
end
local function rnd(i, r)
	return mk("UICorner", { CornerRadius = UDim.new(0, r or 8) }, i)
end
local function edge(i, c, t, tr)
	return mk("UIStroke", { Color = c, Thickness = t or 1, Transparency = tr or 0 }, i)
end
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local function touch(inp)
	return inp.UserInputType == Enum.UserInputType.MouseButton1
		or inp.UserInputType == Enum.UserInputType.Touch
end

-- Colours read from the reference image (not from the old palette).
local PAL = {
	win = rgb(21, 23, 27),
	pill = rgb(11, 12, 14),
	small = rgb(13, 14, 17),
	btn = rgb(35, 38, 44),
	btnDark = rgb(25, 27, 31),
	blue = rgb(32, 124, 247),
	text = rgb(231, 233, 237),
	dim = rgb(150, 155, 163),
	code = rgb(230, 232, 236),
	num = rgb(112, 117, 124),
	white = rgb(255, 255, 255),
}
local A = { win = 0.16, pill = 0.06, small = 0.3, btn = 0.12, btnDark = 0.1 }

local R = { Version = "2.748.1527", _tabs = {}, _logs = {}, _panel = nil, _collapsed = false }
ENV.DeltaReplica = R

local function bar(p, x, y, w, h, rot, c, round)
	local f = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h), Rotation = rot or 0,
		BackgroundColor3 = c, BorderSizePixel = 0,
	}, p)
	if round ~= false then rnd(f, 1) end
	return f
end
local function ring(p, x, y, w, h, c, t, r)
	local f = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h), BackgroundTransparency = 1,
	}, p)
	rnd(f, r or 999)
	edge(f, c, t or 1.6)
	return f
end

local DRAW = {
	x = function(h, c)
		bar(h, 0.5, 0.5, 0.82, 0.1, 45, c)
		bar(h, 0.5, 0.5, 0.82, 0.1, -45, c)
	end,
	plus = function(h, c)
		bar(h, 0.5, 0.5, 0.66, 0.1, 0, c)
		bar(h, 0.5, 0.5, 0.1, 0.66, 0, c)
	end,
	home = function(h, c)
		bar(h, 0.5, 0.3, 0.48, 0.1, 40, c)
		bar(h, 0.5, 0.3, 0.48, 0.1, -40, c)
		ring(h, 0.5, 0.64, 0.5, 0.4, c, 1.7, 2)
	end,
	terminal = function(h, c)
		ring(h, 0.5, 0.52, 0.94, 0.78, c, 1.6, 3)
		bar(h, 0.33, 0.42, 0.24, 0.1, 40, c)
		bar(h, 0.33, 0.6, 0.24, 0.1, -40, c)
		bar(h, 0.62, 0.66, 0.26, 0.1, 0, c)
	end,
	gamepad = function(h, c)
		ring(h, 0.5, 0.56, 0.96, 0.56, c, 1.6, 6)
		ring(h, 0.3, 0.24, 0.26, 0.26, c, 1.6, 4)
		ring(h, 0.7, 0.24, 0.26, 0.26, c, 1.6, 4)
		bar(h, 0.34, 0.56, 0.1, 0.26, 0, c)
		bar(h, 0.34, 0.56, 0.26, 0.1, 0, c)
		bar(h, 0.68, 0.48, 0.09, 0.09, 0, c)
		bar(h, 0.76, 0.64, 0.09, 0.09, 0, c)
	end,
	cloud = function(h, c)
		ring(h, 0.4, 0.58, 0.42, 0.42, c, 1.6, 999)
		ring(h, 0.62, 0.52, 0.34, 0.34, c, 1.6, 999)
		ring(h, 0.5, 0.44, 0.3, 0.3, c, 1.6, 999)
		bar(h, 0.5, 0.74, 0.66, 0.06, 0, c)
	end,
	gear = function(h, c)
		ring(h, 0.5, 0.5, 0.52, 0.52, c, 1.6, 999)
		for i = 0, 7 do
			local a = i * math.pi / 4
			bar(h, 0.5 + math.cos(a) * 0.34, 0.5 + math.sin(a) * 0.34, 0.13, 0.16, -math.deg(a), c)
		end
		ring(h, 0.5, 0.5, 0.2, 0.2, c, 1.6, 999)
	end,
	wifi = function(h, c)
		bar(h, 0.5, 0.78, 0.1, 0.1, 0, c)
		for k = 1, 2 do
			local spread = 0.22 + k * 0.12
			local y = 0.6 - k * 0.14
			bar(h, 0.5 - spread * 0.5, y, 0.3, 0.09, 34, c)
			bar(h, 0.5 + spread * 0.5, y, 0.3, 0.09, -34, c)
		end
	end,
	bolt = function(h, c)
		bar(h, 0.58, 0.3, 0.15, 0.38, 26, c)
		bar(h, 0.42, 0.68, 0.15, 0.38, 26, c)
	end,
	clock = function(h, c)
		ring(h, 0.5, 0.5, 0.74, 0.74, c, 1.6, 999)
		bar(h, 0.5, 0.4, 0.07, 0.24, 0, c)
		bar(h, 0.6, 0.54, 0.07, 0.18, 70, c)
	end,
	key = function(h, c)
		ring(h, 0.3, 0.36, 0.3, 0.3, c, 1.6, 999)
		bar(h, 0.6, 0.62, 0.38, 0.08, 45, c)
		bar(h, 0.78, 0.46, 0.08, 0.16, 45, c)
	end,
	file = function(h, c)
		ring(h, 0.5, 0.52, 0.6, 0.76, c, 1.6, 2)
		bar(h, 0.66, 0.24, 0.26, 0.09, 45, c)
		bar(h, 0.5, 0.44, 0.26, 0.08, 0, c)
		bar(h, 0.5, 0.6, 0.26, 0.08, 0, c)
	end,
	docplus = function(h, c)
		ring(h, 0.46, 0.5, 0.54, 0.72, c, 1.6, 2)
		bar(h, 0.62, 0.24, 0.22, 0.09, 45, c)
		bar(h, 0.46, 0.42, 0.22, 0.08, 0, c)
		bar(h, 0.46, 0.58, 0.22, 0.08, 0, c)
		bar(h, 0.84, 0.8, 0.18, 0.08, 0, c)
		bar(h, 0.84, 0.8, 0.08, 0.18, 0, c)
	end,
	chevron = function(h, c)
		bar(h, 0.4, 0.34, 0.46, 0.1, 42, c)
		bar(h, 0.4, 0.66, 0.46, 0.1, -42, c)
	end,
	play = function(h, c)
		bar(h, 0.36, 0.32, 0.48, 0.11, 52, c)
		bar(h, 0.36, 0.68, 0.48, 0.11, -52, c)
		bar(h, 0.62, 0.5, 0.1, 0.5, 0, c)
	end,
	clip = function(h, c)
		ring(h, 0.5, 0.56, 0.56, 0.66, c, 1.6, 2)
		local t = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.27), Size = UDim2.fromScale(0.3, 0.14), BackgroundColor3 = c, BorderSizePixel = 0 }, h)
		rnd(t, 2)
	end,
	delta = function(h, c)
		bar(h, 0.5, 0.5, 0.5, 0.12, 62, c)
		bar(h, 0.42, 0.5, 0.5, 0.12, -62, c)
		bar(h, 0.5, 0.68, 0.44, 0.1, 0, c)
	end,
}

local function glyph(p, name, size, c)
	local holder = mk("Frame", {
		Name = "Icon", BackgroundTransparency = 1,
		Size = UDim2.fromOffset(size, size),
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	}, p)
	holder:SetAttribute("Glyph", name)
	local f = DRAW[name]
	if f then pcall(f, holder, c) else bar(holder, 0.5, 0.5, 0.5, 0.5, 0, c) end
	return holder
end

local function iconBtn(par, size, name, iconName, onClick)
	local b = mk("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size) }, par)
	rnd(b, size / 2)
	local hl = mk("Frame", { Name = "Active", BackgroundColor3 = PAL.blue, BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), BorderSizePixel = 0 }, b)
	rnd(hl, size / 2)
	glyph(b, iconName, math.floor(size * 0.48), PAL.dim)
	b.InputBegan:Connect(function(inp)
		if touch(inp) then pcall(onClick) end
	end)
	return { frame = b, hl = hl }
end

local function pill(par, w, h, kind)
	local f = mk("Frame", {
		BackgroundColor3 = (kind == "small") and PAL.small or PAL.pill,
		BackgroundTransparency = (kind == "small") and A.small or A.pill,
		Size = UDim2.fromOffset(w, h), BorderSizePixel = 0,
	}, par)
	rnd(f, h / 2)
	return f
end
