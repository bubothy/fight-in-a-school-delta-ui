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

local function bottomBtn(par, w, label, iconName, onClick)
	local h = TOUCH and 46 or 38
	local b = mk("Frame", { Name = "Btn_" .. label, BackgroundColor3 = C.surf, BackgroundTransparency = 0.05, Size = UDim2.fromOffset(w, h), BorderSizePixel = 0 }, par)
	rnd(b, 10)
	local holder = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(h, h) }, b)
	glyph(holder, iconName, 16, C.text)
	mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -(h + 2), 1, 0), Position = UDim2.fromOffset(h - 2, 0),
		Font = FONT, Text = label, TextColor3 = C.text, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
	}, b)
	b.InputBegan:Connect(function(inp)
		if touch(inp) then pcall(onClick) end
	end)
	return b
end

local parent = nil
pcall(function()
	if type(gethui) == "function" then parent = gethui() end
end)
if not parent then
	pcall(function() parent = game:GetService("CoreGui") end)
end
if not parent and LP then
	pcall(function() parent = LP:WaitForChild("PlayerGui", 5) end)
end
local gui = mk("ScreenGui", { Name = NAME, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1000000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
pcall(function() gui.Parent = parent end)
R._gui = gui

local blur = nil
pcall(function()
	local L = game:GetService("Lighting")
	blur = Instance.new("BlurEffect")
	blur.Size = 14
	blur.Parent = L
end)

local stage = mk("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
local scaleObj = mk("UIScale", { Scale = 1 }, stage)

local dim = mk("Frame", { Name = "Backdrop", BackgroundColor3 = rgb(0, 0, 0), BackgroundTransparency = 0.4, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 1 }, stage)
pcall(function()
	local g = mk("UIGradient", {}, dim)
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.45, 0.66), NumberSequenceKeypoint.new(1, 0.2),
	})
end)

local TH = TOUCH and 48 or 44
local NAV = TOUCH and 44 or 36
local TBH = TOUCH and 44 or 34
local ADDS = TOUCH and 44 or 38
local NAVW = NAV * 4 + 12

local top = mk("Frame", { Name = "TopRow", BackgroundTransparency = 1, Size = UDim2.fromOffset(44 + 8 + TH + 8 + NAVW, TH), ZIndex = 8 }, stage)
local closePill = pill(top, TH, TH, 0.06)
closePill.Name = "ClosePill"
local closeBtn = mk("Frame", { Name = "CloseUi", BackgroundTransparency = 1, Size = UDim2.fromOffset(TH, TH) }, closePill)
glyph(closeBtn, "x", 16, C.text)
local homeBtn = mk("Frame", { Name = "HomeBtn", BackgroundColor3 = C.accent, Size = UDim2.fromOffset(TH, TH), BorderSizePixel = 0 }, top)
rnd(homeBtn, TH / 2)
glyph(homeBtn, "home", 20, rgb(255, 255, 255))
local navPill = pill(top, NAVW, TH, 0.06)
navPill.Name = "NavPill"
local navIcons = {}
local navNames = { "terminal", "gamepad", "cloud", "gear" }
local navPanels = { "console", "gamepad", "cloud", "gear" }
for i = 1, 4 do
	local btn = iconBtn(navPill, NAV, "Nav_" .. navPanels[i], navNames[i], function()
		pcall(function() R._showPanel(navPanels[i]) end)
	end)
	navIcons[navPanels[i]] = btn
end

local leftPills = mk("Frame", { Name = "LeftPills", BackgroundTransparency = 1, Size = UDim2.fromOffset(214, 26), ZIndex = 8 }, stage)
local leftPill = pill(leftPills, 108, 26, 0.25)
local wifiIcon = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(22, 26) }, leftPill)
glyph(wifiIcon, "wifi", 12, C.dim)
local pingLabel = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -30, 1, 0), Position = UDim2.fromOffset(26, 0), Font = FONT, Text = "-- ms", TextColor3 = C.dim, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left }, leftPill)
local fpsPill = pill(leftPills, 96, 26, 0.25)
fpsPill.Position = UDim2.fromOffset(116, 0)
local boltIcon = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(22, 26) }, fpsPill)
glyph(boltIcon, "bolt", 12, C.dim)
local fpsLabel = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -30, 1, 0), Position = UDim2.fromOffset(24, 0), Font = FONT, Text = "-- FPS", TextColor3 = C.dim, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left }, fpsPill)

local rightPills = mk("Frame", { Name = "RightPills", BackgroundTransparency = 1, Size = UDim2.fromOffset(192, 26), ZIndex = 8 }, stage)
local keyless = pill(rightPills, 92, 26, 0.25)
keyless.Name = "Keyless"
local keyIcon = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(22, 26) }, keyless)
glyph(keyIcon, "key", 12, C.dim)
mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -28, 1, 0), Position = UDim2.fromOffset(24, 0), Font = FONT, Text = "Keyless", TextColor3 = C.dim, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left }, keyless)
local clockPill = pill(rightPills, 74, 26, 0.25)
clockPill.Position = UDim2.fromOffset(100, 0)
local clockIcon = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(22, 26) }, clockPill)
glyph(clockIcon, "clock", 12, C.dim)
local clockLabel = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -26, 1, 0), Position = UDim2.fromOffset(24, 0), Font = FONT, Text = "--:--", TextColor3 = C.dim, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left }, clockPill)

local win = mk("Frame", { Name = "Window", BackgroundColor3 = C.card, BackgroundTransparency = 0.12, Size = UDim2.fromOffset(900, 400), BorderSizePixel = 0, ZIndex = 4 }, stage)
rnd(win, 18)
R._win = win

local strip = mk("ScrollingFrame", { Name = "Tabs", BackgroundTransparency = 1, Size = UDim2.new(1, -72, 0, TBH), Position = UDim2.fromOffset(12, 10), CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 0, ClipsDescendants = true, ZIndex = 6 }, win)
mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6) }, strip)

local addTab = mk("Frame", { Name = "AddTab", BackgroundColor3 = C.pill, BackgroundTransparency = 0.05, Size = UDim2.fromOffset(ADDS, ADDS), BorderSizePixel = 0, ZIndex = 7 }, win)
rnd(addTab, ADDS / 2)
glyph(addTab, "docplus", 16, C.dim)

local GUT = 46
local codeY = 10 + TBH + 8
local code = mk("ScrollingFrame", { Name = "Code", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, -24, 1, -(codeY + 62)), Position = UDim2.fromOffset(12, codeY), ScrollBarThickness = 3, ScrollBarImageColor3 = C.line, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ClipsDescendants = true, ZIndex = 5 }, win)
local body = mk("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, code)
local gutter = mk("TextLabel", { Name = "Gutter", BackgroundTransparency = 1, Size = UDim2.fromOffset(GUT, 0), Position = UDim2.fromOffset(4, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = MONO, Text = "1", TextColor3 = C.line, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top }, body)
local box = mk("TextBox", { Name = "Editor", BackgroundTransparency = 1, ClearTextOnFocus = false, MultiLine = true, TextWrapped = false, Font = MONO, TextSize = 14, TextColor3 = C.text, Text = "", PlaceholderText = "-- Write Lua here", PlaceholderColor3 = C.line, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -(GUT + 14), 0, 40), Position = UDim2.fromOffset(GUT + 8, 0), ZIndex = 6 }, body)

local status = mk("TextLabel", { Name = "Status", BackgroundTransparency = 1, Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 14, 1, -74), Font = FONT, Text = "Ready.", TextColor3 = C.dim, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 }, win)

local bottom = mk("Frame", { Name = "Bottom", BackgroundTransparency = 1, Size = UDim2.new(1, -24, 0, 44), Position = UDim2.new(0, 12, 1, -52), ZIndex = 6 }, win)
local runBtn = bottomBtn(bottom, TOUCH and 118 or 104, "Execute", "play", function() R._run(box.Text, "Execute") end)
rnd(runBtn, 10)
local clearBtn = bottomBtn(bottom, TOUCH and 96 or 86, "Clear", "x", function() R._clear() end)
clearBtn.Position = UDim2.fromOffset(TOUCH and 126 or 112, 0)
local pasteBtn = bottomBtn(bottom, TOUCH and 96 or 86, "Paste", "clip", function() R._paste() end)
pasteBtn.Position = UDim2.fromOffset(TOUCH and 230 or 206, 0)
local clipRun = bottomBtn(bottom, TOUCH and 158 or 148, "Execute clipboard", "docplus", function() R._runClip() end)
clipRun.AnchorPoint = Vector2.new(1, 0)
clipRun.Position = UDim2.new(1, 0, 0, 0)

local rail = mk("Frame", { Name = "Rail", BackgroundColor3 = C.pill, BackgroundTransparency = 0.06, Size = UDim2.fromOffset(40, 150), BorderSizePixel = 0, ZIndex = 7 }, stage)
rnd(rail, 14)
local railAdd = iconBtn(rail, 40, "RailAdd", "docplus", function() R._addTab() end)
railAdd.frame.Position = UDim2.fromOffset(0, 0)
local railChev = iconBtn(rail, 40, "RailChevron", "chevron", function() R._collapse(true) end)
railChev.frame.Position = UDim2.fromOffset(0, 62)

local fab = mk("Frame", { Name = "Fab", BackgroundColor3 = C.accent, Size = UDim2.fromOffset(52, 52), BorderSizePixel = 0, Visible = false, ZIndex = 9 }, stage)
rnd(fab, 26)
glyph(fab, "delta", 26, rgb(255, 255, 255))

local panel = mk("ScrollingFrame", { Name = "Panel", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, -24, 1, -(codeY + 62)), Position = UDim2.fromOffset(12, codeY), CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = C.line, Visible = false, ZIndex = 5 }, win)
mk("UIListLayout", { Padding = UDim.new(0, 8) }, panel)

local AC = C.accent
local numCache = {}
local function nums(n)
	local s = numCache[n]
	if not s then
		local t = {}
		for i = 1, n do t[i] = tostring(i) end
		s = table.concat(t, "\n")
		numCache[n] = s
	end
	return s
end
local function countLines(t)
	local n = 1
	for _ in t:gmatch("\n") do n = n + 1 end
	return n
end
local function refresh()
	local n = math.max(1, math.min(countLines(box.Text or ""), 2000))
	gutter.Text = nums(n)
	box.Size = UDim2.new(1, -(GUT + 14), 0, n * LH + 10)
end

R._tabs = { { name = "New tab", text = "" } }
R._active = 1
R._conns = {}
local function save()
	local t = R._tabs[R._active]
	if t then t.text = box.Text end
end
local function st(msg, bad)
	status.Text = tostring(msg)
	status.TextColor3 = bad and C.err or C.dim
end
local function rebuild()
	for _, c in ipairs(strip:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	for i, t in ipairs(R._tabs) do
		local active = i == R._active
		local xw = TOUCH and 44 or 22
		local tw = math.clamp(70 + #t.name * 7 + (active and xw or 0), 100, 210)
		local f = mk("Frame", {
			Name = "Tab" .. i, BackgroundColor3 = active and AC or C.surf, BackgroundTransparency = active and 0 or 0.1,
			Size = UDim2.fromOffset(tw, TBH), BorderSizePixel = 0, LayoutOrder = i, ClipsDescendants = true,
		}, strip)
		rnd(f, TBH / 2)
		local ih = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(24, TBH) }, f)
		glyph(ih, "file", 13, active and rgb(255, 255, 255) or C.dim)
		mk("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.new(1, -(26 + (active and xw or 0)), 1, 0), Position = UDim2.fromOffset(22, 0),
			Font = FONT, Text = t.name, TextColor3 = active and rgb(255, 255, 255) or C.dim, TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		}, f)
		f.InputBegan:Connect(function(inp)
			if touch(inp) then pcall(function() R._select(i) end) end
		end)
		if active then
			local xb = mk("Frame", { Name = "CloseTab", BackgroundTransparency = 1, Size = UDim2.fromOffset(xw, TBH), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -2, 0.5, 0) }, f)
			glyph(xb, "x", 9, rgb(255, 255, 255))
			xb.InputBegan:Connect(function(inp)
				if touch(inp) then pcall(function() R._close(i) end) end
			end)
		end
	end
end

R._select = function(i)
	save()
	R._active = math.clamp(i, 1, #R._tabs)
	box.Text = R._tabs[R._active].text or ""
	refresh()
	rebuild()
end
R._addTab = function()
	save()
	table.insert(R._tabs, { name = "New tab", text = "" })
	R._select(#R._tabs)
	st("New tab opened.", false)
end
R._close = function(i)
	save()
	if #R._tabs <= 1 then
		R._tabs = { { name = "New tab", text = "" } }
		R._active = 1
		box.Text = ""
	else
		table.remove(R._tabs, i)
		if R._active > #R._tabs then R._active = #R._tabs end
		box.Text = R._tabs[R._active].text or ""
	end
	refresh()
	rebuild()
	st("Tab closed.", false)
end

local function clearPanel()
	for _, c in ipairs(panel:GetChildren()) do
		if not c:IsA("UIListLayout") then c:Destroy() end
	end
end
local function h1(s)
	return mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Font = FB, Text = s, TextColor3 = C.text, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left }, panel)
end
local function para(s, col)
	return mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = FONT,
		Text = s, TextColor3 = col or C.dim, TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
end
local function row(title, sub)
	local r = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46) }, panel)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Font = FONT, Text = title, TextColor3 = C.text, TextSize = 13 }, r)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 22), Font = FONT, Text = sub, TextColor3 = C.dim, TextSize = 11 }, r)
	return r
end
local function switchRow(title, sub, get, flip)
	local r = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52) }, panel)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -60, 0, 22), Font = FONT, Text = title, TextColor3 = C.text, TextSize = 13 }, r)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -60, 0, 18), Position = UDim2.fromOffset(0, 22), Font = FONT, Text = sub, TextColor3 = C.dim, TextSize = 11 }, r)
	local sw = mk("Frame", { Name = "Switch", BackgroundColor3 = C.surf, BackgroundTransparency = 0.05, Size = UDim2.fromOffset(48, 28), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BorderSizePixel = 0 }, r)
	rnd(sw, 14)
	local kn = mk("Frame", { BackgroundColor3 = rgb(236, 239, 243), Size = UDim2.fromOffset(22, 22), BorderSizePixel = 0 }, sw)
	rnd(kn, 11)
	local function render()
		local on = get()
		sw.BackgroundColor3 = on and AC or C.surf
		kn.Position = UDim2.fromOffset(on and 23 or 3, 3)
	end
	render()
	local function hit(inp)
		if touch(inp) then
			pcall(flip)
			render()
		end
	end
	r.InputBegan:Connect(hit)
	sw.InputBegan:Connect(hit)
	kn.InputBegan:Connect(hit)
end

local BUILDERS = {}
BUILDERS.home = function()
	h1("Delta")
	para("Version 2.748.1527, released 1 December 2026.")
	para("This is a copy of the Delta window: tabbed editor, console, clipboard buttons and a settings panel. It runs no game code of its own.")
	para("RightShift, the X at the top, or the side chevron collapses the window to the round button.")
	para("Icons are drawn with frames. No images, no links.")
end
BUILDERS.console = function()
	h1("Console")
	if #R._logs == 0 then
		para("Nothing yet. Press Execute to run the code.")
	end
	for i = #R._logs, math.max(1, #R._logs - 40), -1 do
		local e = R._logs[i]
		para(e.text, e.bad and C.err or C.dim)
	end
end
BUILDERS.gamepad = function()
	h1("Gamepad")
	para("Placeholder list. No controller is connected in this build.")
	row("Wireless controller 1", "Not connected")
	row("Wireless controller 2", "Not connected")
	row("Deadzone", "0.12")
end
BUILDERS.cloud = function()
	h1("Cloud")
	para("Placeholder list. No scripts are saved to the cloud in this build.")
	row("Saved scripts", "0 files")
	row("Last sync", "Never")
	row("Account", LP and LP.Name or "Local")
end
BUILDERS.gear = function()
	h1("Settings")
	switchRow("Theme", "Blue accent or violet accent", function()
		return AC == C.violet
	end, function()
		AC = (AC == C.violet) and C.accent or C.violet
		homeBtn.BackgroundColor3 = AC
		fab.BackgroundColor3 = AC
		for _, b in pairs(navIcons) do b.hl.BackgroundColor3 = AC end
		rebuild()
		st("Theme changed.", false)
	end)
	switchRow("UI scale", "Full size or 90 percent", function()
		return R._scale == 1
	end, function()
		R._scale = (R._scale == 1) and 0.9 or 1
		scaleObj.Scale = R._scale
		st("UI scale set to " .. tostring(R._scale), false)
	end)
	para("Smaller screens scale the window down automatically.")
end

local function highlight()
	for k, b in pairs(navIcons) do
		b.hl.BackgroundTransparency = (R._panel == k) and 0 or 1
	end
end
R._showPanel = function(name)
	if R._panel == name then
		R._panel = nil
		panel.Visible = false
		code.Visible = true
		highlight()
		return
	end
	R._panel = name
	clearPanel()
	local b = BUILDERS[name]
	if b then pcall(b) end
	panel.Visible = true
	code.Visible = false
	highlight()
end

local function clipboard()
	if type(getclipboard) ~= "function" then return nil, "This executor has no getclipboard." end
	local ok, v = pcall(getclipboard)
	if not ok or type(v) ~= "string" or v == "" then return nil, "The clipboard is empty or blocked." end
	return v
end
R._run = function(src, label)
	local ok, err = pcall(function()
		local loader = loadstring or load
		if type(loader) ~= "function" then error("This executor has no loadstring.") end
		local fn, e = loader(src)
		if not fn then error(e or "Syntax error") end
		return fn()
	end)
	local bad = not ok
	local msg = bad and ("Error: " .. tostring(err)) or ((label or "Code") .. " finished with no error.")
	table.insert(R._logs, { text = msg, bad = bad })
	if #R._logs > 200 then table.remove(R._logs, 1) end
	st(msg, bad)
	if R._panel == "console" then
		clearPanel()
		pcall(BUILDERS.console)
	end
end
R._clear = function()
	box.Text = ""
	refresh()
	st("Editor cleared.", false)
end
R._paste = function()
	if type(getclipboard) ~= "function" then
		st("This executor has no getclipboard. Paste by hand.", true)
		return
	end
	local v, e = clipboard()
	if not v then
		st(e, true)
		return
	end
	box.Text = v
	refresh()
	st("Pasted " .. tostring(#v) .. " characters.", false)
end
R._runClip = function()
	if type(getclipboard) ~= "function" then
		st("This executor has no getclipboard. Paste by hand.", true)
		return
	end
	local v, e = clipboard()
	if not v then
		st(e, true)
		return
	end
	R._run(v, "Clipboard")
end
R._collapse = function(v)
	R._collapsed = v and true or false
	local hide = R._collapsed
	win.Visible = not hide
	rail.Visible = not hide
	top.Visible = not hide
	leftPills.Visible = not hide
	rightPills.Visible = not hide
	dim.Visible = not hide
	fab.Visible = hide
	pcall(function() if blur then blur.Enabled = not hide end end)
end

local function layout()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local W = math.clamp(math.floor(vp.X * 0.8), math.min(320, vp.X - 20), vp.X - 20)
	local H = math.clamp(math.floor(vp.Y * 0.72), 220, math.max(240, vp.Y - 140))
	local x = math.floor((vp.X - W) / 2)
	local y = math.floor((vp.Y - H) / 2 + 12)
	win.Position = UDim2.fromOffset(x, y)
	win.Size = UDim2.fromOffset(W, H)
	addTab.Position = UDim2.new(1, -(ADDS + 12), 0, 10)
	strip.Size = UDim2.new(1, -(ADDS + 24), 0, TBH)
	code.Size = UDim2.new(1, -24, 1, -(codeY + 82))
	panel.Size = UDim2.new(1, -24, 1, -(codeY + 82))
	bottom.Position = UDim2.new(0, 12, 1, -52)
	status.Position = UDim2.new(0, 14, 1, -74)
	local rw = TOUCH and 44 or 40
	rail.Size = UDim2.fromOffset(rw, 150)
	rail.Position = UDim2.fromOffset(x + W + 8, y + 30)
	local topW = 44 + 8 + TH + 8 + NAVW
	top.Size = UDim2.fromOffset(topW, TH)
	top.Position = UDim2.fromOffset(math.floor((vp.X - topW) / 2), math.max(6, y - TH - 20))
	closePill.Position = UDim2.fromOffset(0, 0)
	homeBtn.Position = UDim2.fromOffset(52, 0)
	navPill.Position = UDim2.fromOffset(52 + TH + 8, 0)
	for i, k in ipairs(navPanels) do
		navIcons[k].frame.Position = UDim2.fromOffset(6 + (i - 1) * NAV, (TH - NAV) / 2)
	end
	leftPills.Position = UDim2.fromOffset(x, math.max(0, y - 32))
	rightPills.Position = UDim2.fromOffset(x + W - 192, math.max(0, y - 32))
	fab.Position = UDim2.fromOffset(14, vp.Y - 66)
end

layout()
pcall(function()
	table.insert(R._conns, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		pcall(layout)
	end))
end)
box:GetPropertyChangedSignal("Text"):Connect(function()
	pcall(refresh)
end)
addTab.InputBegan:Connect(function(inp)
	if touch(inp) then pcall(function() R._addTab() end) end
end)
closeBtn.InputBegan:Connect(function(inp)
	if touch(inp) then pcall(function() R._collapse(true) end) end
end)
homeBtn.InputBegan:Connect(function(inp)
	if touch(inp) then pcall(function() R._showPanel("home") end) end
end)
fab.InputBegan:Connect(function(inp)
	if touch(inp) then pcall(function() R._collapse(false) end) end
end)

refresh()
rebuild()
R._panel = nil
R._scale = 1
R._destroyed = false
R._ui = { gui = gui, win = win, box = box, gutter = gutter, strip = strip, addTab = addTab, status = status, fab = fab, rail = rail, home = homeBtn, nav = navIcons }

pcall(function()
	task.spawn(function()
		while not R._destroyed do
			pcall(function()
				local ok, s = pcall(function() return os.date("%H:%M") end)
				if ok and type(s) == "string" then clockLabel.Text = s end
			end)
			task.wait(1)
		end
	end)
end)
pcall(function()
	task.spawn(function()
		local frames, acc = 0, 0
		local conn = RS.Heartbeat:Connect(function(dt)
			frames = frames + 1
			acc = acc + dt
		end)
		while not R._destroyed do
			if acc >= 0.5 then
				pcall(function() fpsLabel.Text = tostring(math.floor(frames / acc + 0.5)) .. " FPS" end)
				frames, acc = 0, 0
			end
			pcall(function()
				local stats = game:GetService("Stats")
				local item = stats.Network and stats.Network.ServerStatsItem and stats.Network.ServerStatsItem["Data Ping"]
				if item then pingLabel.Text = tostring(math.floor(item:GetValue() + 0.5)) .. " ms" end
			end)
			task.wait(0.5)
		end
		pcall(function() conn:Disconnect() end)
	end)
end)
local keyConn = UIS.InputBegan:Connect(function(inp, busy)
	if busy then return end
	if inp.KeyCode == Enum.KeyCode.RightShift then
		pcall(function() R._collapse(not R._collapsed) end)
	end
end)
table.insert(R._conns, keyConn)

function R:Destroy()
	if self._destroyed then return end
	self._destroyed = true
	for _, c in ipairs(self._conns) do
		pcall(function() c:Disconnect() end)
	end
	self._conns = {}
	pcall(function() gui:Destroy() end)
	pcall(function() if blur then blur:Destroy() end end)
	if ENV.DeltaReplica == self then ENV.DeltaReplica = nil end
end

return R
