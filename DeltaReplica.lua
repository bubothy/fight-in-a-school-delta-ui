--[[
	DeltaReplica.lua  ·  Delta interface replica (v2.748.1527)
	One file. No assets. Every icon is drawn with Frames.
	Load:  loadstring(game:HttpGet("<repo>/DeltaReplica.lua"))()
]]
local ENV = (getgenv and getgenv()) or _G
local NAME = "DeltaReplica"
local function purgeOld()
	local old = ENV.DeltaReplica
	if type(old) == "table" and type(old.Destroy) == "function" then
		pcall(function()
			old:Destroy()
		end)
	end
	local holders = {}
	pcall(function()
		if type(gethui) == "function" then
			table.insert(holders, gethui())
		end
	end)
	pcall(function()
		table.insert(holders, game:GetService("CoreGui"))
	end)
	pcall(function()
		local pl = game:GetService("Players").LocalPlayer
		local pg = pl and pl:FindFirstChildOfClass("PlayerGui")
		if pg then table.insert(holders, pg) end
	end)
	for _, h in ipairs(holders) do
		pcall(function()
			for _, c in ipairs(h:GetChildren()) do
				if c.Name == NAME then c:Destroy() end
			end
		end)
	end
end
purgeOld()

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local LP = Players.LocalPlayer
local TOUCH = UIS.TouchEnabled == true
local MONO = Enum.Font.Code
local FONT = Enum.Font.Gotham
local FB = Enum.Font.GothamBold
local LH = 19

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
local function txt_(p, s, size, color, font)
	return mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Font = font or FONT,
		Text = s or "", TextColor3 = color, TextSize = size, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, p)
end

local C = {
	bg = rgb(12, 13, 16), card = rgb(16, 17, 20), pill = rgb(23, 24, 28),
	surf = rgb(31, 32, 37), line = rgb(58, 60, 68), text = rgb(233, 235, 239),
	dim = rgb(140, 145, 154), accent = rgb(47, 127, 246), violet = rgb(139, 92, 246),
	err = rgb(240, 82, 82), ok = rgb(52, 199, 89),
}
local R = { Version = "2.748.1527", _tabs = {}, _logs = {}, _panel = nil, _collapsed = false }
ENV.DeltaReplica = R

local function touch(inp)
	return inp.UserInputType == Enum.UserInputType.MouseButton1
		or inp.UserInputType == Enum.UserInputType.Touch
end

local function bar(p, x, y, w, h, rot, c, round)
	local f = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h), Rotation = rot or 0, BackgroundColor3 = c, BorderSizePixel = 0,
	}, p)
	if round ~= false then rnd(f, 1) end
	return f
end
local function ring(p, x, y, w, h, c, t)
	local f = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h), BackgroundTransparency = 1,
	}, p)
	rnd(f, 999)
	edge(f, c, t or 1.5)
	return f
end

local DRAW = {
	x = function(h, c)
		bar(h, 0.5, 0.5, 0.92, 0.12, 45, c)
		bar(h, 0.5, 0.5, 0.92, 0.12, -45, c)
	end,
	plus = function(h, c)
		bar(h, 0.5, 0.5, 0.78, 0.12, 0, c)
		bar(h, 0.5, 0.5, 0.12, 0.78, 0, c)
	end,
	home = function(h, c)
		bar(h, 0.5, 0.3, 0.5, 0.11, 38, c)
		bar(h, 0.5, 0.3, 0.5, 0.11, -38, c)
		bar(h, 0.5, 0.63, 0.56, 0.42, 0, c)
		bar(h, 0.5, 0.72, 0.17, 0.26, 0, rgb(24, 25, 29))
	end,
	terminal = function(h, c)
		local f = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.78), BackgroundTransparency = 1 }, h)
		rnd(f, 2)
		edge(f, c, 1.4)
		bar(h, 0.36, 0.4, 0.24, 0.09, 40, c)
		bar(h, 0.36, 0.6, 0.24, 0.09, -40, c)
		bar(h, 0.64, 0.62, 0.2, 0.09, 0, c)
	end,
	gamepad = function(h, c)
		local f = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.96, 0.62), BackgroundTransparency = 1 }, h)
		rnd(f, 6)
		edge(f, c, 1.4)
		bar(h, 0.32, 0.48, 0.12, 0.28, 0, c)
		bar(h, 0.32, 0.48, 0.28, 0.12, 0, c)
		bar(h, 0.7, 0.4, 0.1, 0.1, 0, c)
		bar(h, 0.78, 0.58, 0.1, 0.1, 0, c)
	end,
	cloud = function(h, c)
		ring(h, 0.4, 0.56, 0.44, 0.44, c, 1.4)
		ring(h, 0.62, 0.5, 0.36, 0.36, c, 1.4)
		ring(h, 0.5, 0.42, 0.34, 0.34, c, 1.4)
		bar(h, 0.53, 0.66, 0.6, 0.28, 0, rgb(23, 24, 28))
		bar(h, 0.53, 0.55, 0.84, 0.1, 0, c)
	end,
	gear = function(h, c)
		ring(h, 0.5, 0.5, 0.54, 0.54, c, 1.5)
		bar(h, 0.5, 0.14, 0.14, 0.14, 0, c)
		bar(h, 0.5, 0.86, 0.14, 0.14, 0, c)
		bar(h, 0.14, 0.5, 0.14, 0.14, 0, c)
		bar(h, 0.86, 0.5, 0.14, 0.14, 0, c)
		bar(h, 0.5, 0.5, 0.18, 0.18, 0, c)
	end,
	wifi = function(h, c)
		bar(h, 0.5, 0.78, 0.1, 0.1, 0, c)
		bar(h, 0.36, 0.58, 0.26, 0.09, 42, c)
		bar(h, 0.64, 0.58, 0.26, 0.09, -42, c)
		bar(h, 0.24, 0.38, 0.3, 0.09, 42, c)
		bar(h, 0.76, 0.38, 0.3, 0.09, -42, c)
	end,
	bolt = function(h, c)
		bar(h, 0.58, 0.32, 0.16, 0.4, 26, c)
		bar(h, 0.42, 0.68, 0.16, 0.4, 26, c)
	end,
	clock = function(h, c)
		ring(h, 0.5, 0.5, 0.76, 0.76, c, 1.4)
		bar(h, 0.5, 0.42, 0.06, 0.26, 0, c)
		bar(h, 0.6, 0.55, 0.06, 0.2, 70, c)
	end,
	key = function(h, c)
		ring(h, 0.3, 0.36, 0.32, 0.32, c, 1.5)
		bar(h, 0.62, 0.62, 0.4, 0.08, 45, c)
		bar(h, 0.8, 0.48, 0.08, 0.18, 45, c)
	end,
	file = function(h, c)
		local f = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.62, 0.78), BackgroundTransparency = 1 }, h)
		rnd(f, 2)
		edge(f, c, 1.4)
		bar(h, 0.5, 0.42, 0.3, 0.08, 0, c)
		bar(h, 0.5, 0.58, 0.3, 0.08, 0, c)
	end,
	docplus = function(h, c)
		local f = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.46, 0.5), Size = UDim2.fromScale(0.56, 0.74), BackgroundTransparency = 1 }, h)
		rnd(f, 2)
		edge(f, c, 1.4)
		bar(h, 0.5, 0.36, 0.26, 0.07, 0, c)
		bar(h, 0.5, 0.52, 0.26, 0.07, 0, c)
		bar(h, 0.84, 0.78, 0.2, 0.07, 0, c)
		bar(h, 0.84, 0.78, 0.07, 0.2, 0, c)
	end,
	chevron = function(h, c)
		bar(h, 0.42, 0.36, 0.46, 0.11, 45, c)
		bar(h, 0.42, 0.64, 0.46, 0.11, -45, c)
	end,
	play = function(h, c)
		bar(h, 0.38, 0.32, 0.5, 0.12, 50, c)
		bar(h, 0.38, 0.68, 0.5, 0.12, -50, c)
		bar(h, 0.62, 0.5, 0.12, 0.52, 0, c)
	end,
	clip = function(h, c)
		local f = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.56), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromScale(0.56, 0.66), BackgroundTransparency = 1 }, h)
		rnd(f, 2)
		edge(f, c, 1.4)
		local t = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromScale(0.34, 0.14), BackgroundColor3 = c }, h)
		rnd(t, 2)
	end,
	delta = function(h, c)
		bar(h, 0.5, 0.5, 0.5, 0.12, 62, c)
		bar(h, 0.42, 0.5, 0.5, 0.12, -62, c)
		bar(h, 0.5, 0.66, 0.44, 0.1, 0, c)
	end,
}

local function glyph(p, name, size, c)
	local h = mk("Frame", { Name = "Icon", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, p)
	h:SetAttribute("Glyph", name)
	local f = DRAW[name]
	if f then pcall(f, h, c) else bar(h, 0.5, 0.5, 0.5, 0.5, 0, c) end
	return h
end

local function iconBtn(par, size, name, iconName, onClick)
	local b = mk("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size) }, par)
	rnd(b, size / 2)
	local hl = mk("Frame", { Name = "Active", BackgroundColor3 = C.accent, BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), BorderSizePixel = 0 }, b)
	rnd(hl, size / 2)
	glyph(b, iconName, math.floor(size * 0.46), C.dim)
	b.InputBegan:Connect(function(inp)
		if touch(inp) then
			pcall(onClick)
		end
	end)
	return { frame = b, hl = hl }
end

local function pill(par, w, h, alpha)
	local f = mk("Frame", { BackgroundColor3 = C.pill, BackgroundTransparency = alpha or 0.06, Size = UDim2.fromOffset(w, h), BorderSizePixel = 0 }, par)
	rnd(f, h / 2)
	return f
end

local BTN = TOUCH and 0 or 0
local ICON_MIN = TOUCH and 44 or 36

local function smallBtn(par, w, label, iconName, onClick)
	local h = TOUCH and 46 or 38
	local b = mk("Frame", { Name = "Btn_" .. label, BackgroundColor3 = C.surf, BackgroundTransparency = 0.05, Size = UDim2.fromOffset(w, h), BorderSizePixel = 0 }, par)
	rnd(b, 10)
	glyph(b, iconName, 16, C.text, UDim2.new(0, 20, 0.5, 0))
	local l = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -34, 1, 0), Position = UDim2.fromOffset(30, 0), Font = FONT, Text = label, TextColor3 = C.text, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }, b)
	b.InputBegan:Connect(function(inp)
		if touch(inp) then pcall(onClick) end
	end)
	return b, l
end
