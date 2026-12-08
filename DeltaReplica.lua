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
	win = rgb(26, 32, 38),
	pill = rgb(20, 26, 32),
	small = rgb(255, 255, 255),
	btn = rgb(255, 255, 255),
	btnDark = rgb(25, 27, 31),
	blue = rgb(0, 113, 244),
	text = rgb(231, 233, 237),
	dim = rgb(150, 155, 163),
	code = rgb(230, 232, 236),
	num = rgb(112, 117, 124),
	white = rgb(255, 255, 255),
}
local A = { win = 0.12, pill = 0.1, small = 0.9, btn = 0.08, btnDark = 0.06 }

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
	blur = Instance.new("BlurEffect")
	blur.Size = 16
	blur.Parent = game:GetService("Lighting")
end)

local stage = mk("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
local dim = mk("Frame", { Name = "Backdrop", BackgroundColor3 = rgb(0, 0, 0), BackgroundTransparency = 0.28, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 1 }, stage)
pcall(function()
	local g = mk("UIGradient", {}, dim)
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.5, 0.48), NumberSequenceKeypoint.new(1, 0.1),
	})
end)

local top = mk("Frame", { Name = "TopRow", BackgroundTransparency = 1, ZIndex = 8 }, stage)
local closePill = pill(top, 60, 60)
closePill.Name = "ClosePill"
local closeBtn = mk("Frame", { Name = "CloseUi", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, closePill)
glyph(closeBtn, "x", 20, PAL.text)
local homeBtn = mk("Frame", { Name = "HomeBtn", BackgroundColor3 = PAL.blue, BorderSizePixel = 0 }, top)
local homeIcon = glyph(homeBtn, "home", 26, PAL.white)
local navPill = pill(top, 284, 60)
navPill.Name = "NavPill"
navPill.BackgroundColor3 = rgb(44, 51, 57)
navPill.BackgroundTransparency = 0.12
local navIcons = {}
local navNames = { "terminal", "gamepad", "cloud", "gear" }
local navPanels = { "console", "gamepad", "cloud", "gear" }
for i = 1, 4 do
	navIcons[navPanels[i]] = iconBtn(navPill, 44, "Nav_" .. navPanels[i], navNames[i], function()
		pcall(function() R._showPanel(navPanels[i]) end)
	end)
end

local function statusPill(par, iconName, text, name)
	local p = pill(par, 100, 26, "small")
	p.Name = name
	local ic = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(24, 26) }, p)
	glyph(ic, iconName, 14, PAL.dim)
	local l = mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -30, 1, 0), Position = UDim2.fromOffset(26, 0),
		Font = FONT, Text = text, TextColor3 = PAL.text, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, p)
	return p, l
end

local leftPills = mk("Frame", { Name = "LeftPills", BackgroundTransparency = 1, ZIndex = 8 }, stage)
local pingPill, pingLabel = statusPill(leftPills, "wifi", "-- ms", "PingPill")
local fpsPill, fpsLabel = statusPill(leftPills, "bolt", "-- FPS", "FpsPill")
local rightPills = mk("Frame", { Name = "RightPills", BackgroundTransparency = 1, ZIndex = 8 }, stage)
local clockPill, clockLabel = statusPill(rightPills, "clock", "--:-- --", "ClockPill")
local keyPill, keyLabel = statusPill(rightPills, "key", "Keyless", "Keyless")
keyLabel.TextColor3 = PAL.text

local win = mk("Frame", { Name = "Window", BackgroundColor3 = PAL.win, BackgroundTransparency = A.win, BorderSizePixel = 0, ZIndex = 4 }, stage)
rnd(win, 18)
R._win = win

local strip = mk("ScrollingFrame", {
	Name = "Tabs", BackgroundTransparency = 1, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X,
	ScrollBarThickness = 0, ClipsDescendants = true, ZIndex = 6,
}, win)
mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6) }, strip)

local addTab = mk("Frame", { Name = "AddTab", BackgroundColor3 = PAL.pill, BackgroundTransparency = A.pill, BorderSizePixel = 0, ZIndex = 7 }, win)
rnd(addTab, 15)
glyph(addTab, "docplus", 20, PAL.text)

local codeY, codeH, GUT = 84, 0, 46
local code = mk("ScrollingFrame", {
	Name = "Code", BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 3, ScrollBarImageColor3 = PAL.num, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
	ClipsDescendants = true, ZIndex = 5,
}, win)
local body = mk("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, code)
local gutter = mk("TextLabel", {
	Name = "Gutter", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y,
	Font = MONO, Text = "1", TextColor3 = PAL.num, TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top,
}, body)
local box = mk("TextBox", {
	Name = "Editor", BackgroundTransparency = 1, ClearTextOnFocus = false, MultiLine = true,
	TextWrapped = false, Font = MONO, TextSize = 15, TextColor3 = PAL.code,
	Text = "", PlaceholderText = "", PlaceholderColor3 = PAL.num,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 6,
}, body)

local status = mk("TextLabel", {
	Name = "Status", BackgroundTransparency = 1, Font = FONT, Text = "Ready.",
	TextColor3 = PAL.dim, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6,
}, win)

local function bottomBtn(par, name, label, iconName, bg, onClick)
	local b = mk("Frame", { Name = name, BackgroundColor3 = bg, BackgroundTransparency = A.btn, BorderSizePixel = 0 }, par)
	rnd(b, 12)
	local ic = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(26, 26) }, b)
	glyph(ic, iconName, 17, PAL.text)
	local l = mk("TextLabel", {
		BackgroundTransparency = 1, Font = FONT, Text = label, TextColor3 = PAL.text, TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, b)
	b.InputBegan:Connect(function(inp)
		if touch(inp) then pcall(onClick) end
	end)
	return b, ic, l
end

local bottom = mk("Frame", { Name = "Bottom", BackgroundTransparency = 1, ZIndex = 6 }, win)
local execBtn = bottomBtn(bottom, "Btn_Execute", "Execute", "play", PAL.btn, function() R._run(box.Text, "Execute") end)
local clearBtn = bottomBtn(bottom, "Btn_Clear", "Clear", "x", PAL.btn, function() R._clear() end)
local pasteBtn = bottomBtn(bottom, "Btn_Paste", "Paste", "clip", PAL.btn, function() R._paste() end)
local clipBtn = bottomBtn(bottom, "Btn_Execute clipboard", "Execute clipboard", "docplus", PAL.btnDark, function() R._runClip() end)

local rail = mk("Frame", { Name = "Rail", BackgroundColor3 = PAL.pill, BackgroundTransparency = A.pill, BorderSizePixel = 0, ZIndex = 7 }, stage)
rnd(rail, 18)
local railAdd = iconBtn(rail, 44, "RailAdd", "docplus", function() R._addTab() end)
local railChev = iconBtn(rail, 44, "RailChevron", "chevron", function() R._collapse(true) end)

local fab = mk("Frame", { Name = "Fab", BackgroundColor3 = PAL.blue, BorderSizePixel = 0, Visible = false, ZIndex = 9 }, stage)
local fabScale = mk("UIScale", { Scale = 1 }, fab)
glyph(fab, "delta", 24, PAL.white)

local panel = mk("ScrollingFrame", {
	Name = "Panel", BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = PAL.num,
	Visible = false, ZIndex = 5,
}, win)
mk("UIListLayout", { Padding = UDim.new(0, 8) }, panel)

pcall(function()
	rnd(homeBtn, 999)
	rnd(fab, 999)
end)

local AC = PAL.blue
local DW, DH = 1280, 591
local SC, OFFX, OFFY = 1, 0, 0
local TABH, TABW = 54, 187
local LH = 19
local GUTW = 46
local function d(n)
	return math.floor(n * SC + 0.5)
end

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
	box.Size = UDim2.new(1, -(GUTW + 12), 0, n * LH + 8)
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
	status.TextColor3 = bad and rgb(240, 82, 82) or PAL.dim
end
local function rebuild()
	for _, c in ipairs(strip:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	for i, t in ipairs(R._tabs) do
		local active = i == R._active
		local xw = math.max(d(22), 22)
		local tw = math.max(d(130), d(100 + #t.name * 8 + (active and 30 or 0)))
		local f = mk("Frame", {
			Name = "Tab" .. i, BackgroundColor3 = active and AC or PAL.btn,
			BackgroundTransparency = active and 0 or 0.92,
			Size = UDim2.fromOffset(tw, TABH), BorderSizePixel = 0, LayoutOrder = i, ClipsDescendants = true,
		}, strip)
		rnd(f, 999)
		local ih = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(d(28), TABH) }, f)
		glyph(ih, "file", 18, active and PAL.white or PAL.dim)
		mk("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.new(1, -(d(30) + (active and xw or 0)), 1, 0),
			Position = UDim2.fromOffset(d(26), 0), Font = FONT, Text = t.name,
			TextColor3 = active and PAL.white or PAL.text, TextSize = math.max(11, d(16)),
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		}, f)
		f.InputBegan:Connect(function(inp)
			if touch(inp) then pcall(function() R._select(i) end) end
		end)
		if active then
			local xb = mk("Frame", { Name = "CloseTab", BackgroundTransparency = 1, Size = UDim2.fromOffset(xw, TABH), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -d(6), 0.5, 0) }, f)
			glyph(xb, "x", 11, PAL.white)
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
	return mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Font = FB, Text = s, TextColor3 = PAL.text, TextSize = math.max(13, d(16)), TextXAlignment = Enum.TextXAlignment.Left }, panel)
end
local function para(s, col)
	return mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = FONT,
		Text = s, TextColor3 = col or PAL.dim, TextSize = math.max(11, d(13)), TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
end
local function row(title, sub)
	local r = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46) }, panel)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Font = FONT, Text = title, TextColor3 = PAL.text, TextSize = math.max(11, d(13)) }, r)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 22), Font = FONT, Text = sub, TextColor3 = PAL.dim, TextSize = math.max(10, d(11)) }, r)
	return r
end
local function switchRow(title, sub, get, flip)
	local r = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52) }, panel)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -60, 0, 22), Font = FONT, Text = title, TextColor3 = PAL.text, TextSize = math.max(11, d(13)) }, r)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -60, 0, 18), Position = UDim2.fromOffset(0, 22), Font = FONT, Text = sub, TextColor3 = PAL.dim, TextSize = math.max(10, d(11)) }, r)
	local sw = mk("Frame", { Name = "Switch", BackgroundColor3 = PAL.btn, BackgroundTransparency = A.btn, Size = UDim2.fromOffset(48, 28), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BorderSizePixel = 0 }, r)
	rnd(sw, 14)
	local kn = mk("Frame", { BackgroundColor3 = PAL.white, Size = UDim2.fromOffset(22, 22), BorderSizePixel = 0 }, sw)
	rnd(kn, 11)
	local function render()
		local on = get()
		sw.BackgroundColor3 = on and AC or PAL.btn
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
	para("Copy of the Delta window: tabbed editor, console, clipboard buttons and settings. It runs no game code.")
	para("RightShift, the top X, or the rail chevron collapses the window to the round button.")
end
BUILDERS.console = function()
	h1("Console")
	if #R._logs == 0 then para("Nothing yet. Press Execute to run the code.") end
	for i = #R._logs, math.max(1, #R._logs - 40), -1 do
		local e = R._logs[i]
		para(e.text, e.bad and rgb(240, 82, 82) or PAL.dim)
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
		return AC == rgb(139, 92, 246)
	end, function()
		AC = (AC == rgb(139, 92, 246)) and PAL.blue or rgb(139, 92, 246)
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
		layout()
		st("UI scale set to " .. tostring(R._scale), false)
	end)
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
	if not v then st(e, true) return end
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
	if not v then st(e, true) return end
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

R._scale = 1

local function fitBtn(b, w, h)
	b.Size = UDim2.fromOffset(w, h)
	local ic, lbl
	for _, c in ipairs(b:GetChildren()) do
		if c.Name == "Icon" then
			ic = c
		elseif c:IsA("TextLabel") then
			lbl = c
		end
	end
	local isz = math.floor(h * 0.58)
	if ic then
		ic.Size = UDim2.fromOffset(isz, isz)
		ic.Position = UDim2.fromOffset(d(12), math.floor((h - isz) / 2))
	end
	if lbl then
		lbl.Position = UDim2.fromOffset(d(12) + isz + d(5), 0)
		lbl.Size = UDim2.new(1, -(d(24) + isz + d(5)), 1, 0)
		lbl.TextSize = math.max(10, d(15))
	end
end

local function doLayout()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(DW, DH)
	local compact = vp.X < 760
	SC = math.min(vp.X / DW, vp.Y / DH) * (R._scale or 1)
	if SC <= 0 then SC = 1 end
	OFFX = math.floor((vp.X - DW * SC) / 2)
	OFFY = math.floor((vp.Y - DH * SC) / 2)

	local m
	if compact then
		local pad = math.floor(vp.X * 0.03)
		local ww = vp.X - pad * 2
		local wh = math.min(math.floor(vp.Y * 0.6), 430)
		local topH = 44
		local bh = 44
		m = {
			ww = ww, wh = wh, wx = pad, wy = math.floor((vp.Y - wh) / 2 + 16),
			topY = 30, topH = topH, xd = 40, hd = 44, gap = 8, nw = math.min(200, ww - 40 - 44 - 16 - 8),
			py = 0, ph = 24, pingW = 108, fpsW = 84,
			clockW = 88, keyW = 88, tabH = 42, addSz = 40,
			gutter = 30, codeFont = 12, bh = bh, twoRows = true, clipW = ww - 26,
			btn = { 100, 78, 80 },
		}
		m.py = m.wy - 62
		m.wx2 = m.wx
		m.row2y = m.wy - 34
	else
		m = {
			ww = d(1030), wh = d(415), wx = OFFX + d(90), wy = OFFY + d(160),
			topY = OFFY + d(14), topH = d(62), xd = d(60), hd = d(68), gap = d(8), nw = d(284),
			py = OFFY + d(120), ph = d(26), pingW = d(189), fpsW = d(98),
			clockW = d(92), keyW = d(94),
			TABH = math.max(d(54), 20), addSz = d(44), gutter = math.max(d(46), 30), codeFont = math.max(10, d(15)),
			bh = math.max(d(45), 20), twoRows = false,
			btn = { d(146), d(115), d(128) }, clipW = d(219),
		}
	end
	if m.TABH then TABH = m.TABH else TABH = m.tabH end
	local wx, wy, ww, wh = m.wx, m.wy, m.ww, m.wh
	local rw = compact and 44 or d(70)
	local rx = compact and (wx + ww - rw - 6) or (wx + ww + d(8))

	win.Position = UDim2.fromOffset(wx, wy)
	win.Size = UDim2.fromOffset(ww, wh)

	local total = m.xd + m.gap + m.hd + m.gap + m.nw
	top.Position = UDim2.fromOffset(math.floor((vp.X - total) / 2), m.topY)
	top.Size = UDim2.fromOffset(total, m.topH)
	closePill.Position = UDim2.fromOffset(0, 0)
	closePill.Size = UDim2.fromOffset(m.xd, m.topH)
	closeBtn.Size = UDim2.fromOffset(m.xd, m.topH)
	homeBtn.Position = UDim2.fromOffset(m.xd + m.gap, 0)
	homeBtn.Size = UDim2.fromOffset(m.hd, m.topH)
	homeIcon.Size = UDim2.fromOffset(compact and 20 or d(26), compact and 20 or d(26))
	navPill.Position = UDim2.fromOffset(m.xd + m.gap + m.hd + m.gap, 0)
	navPill.Size = UDim2.fromOffset(m.nw, m.topH)
	local step = math.floor(m.nw / 4)
	local isz = math.min(step, m.topH) - (compact and 4 or d(6))
	for i, k in ipairs(navPanels) do
		navIcons[k].frame.Position = UDim2.fromOffset((i - 1) * step + math.floor((step - isz) / 2), math.floor((m.topH - isz) / 2))
		navIcons[k].frame.Size = UDim2.fromOffset(isz, isz)
	end

	leftPills.Position = UDim2.fromOffset(0, 0)
	leftPills.Size = UDim2.fromScale(1, 1)
	rightPills.Position = UDim2.fromOffset(0, 0)
	rightPills.Size = UDim2.fromScale(1, 1)
	local ps = compact and 11 or math.max(10, d(12))
	pingPill.Position = UDim2.fromOffset(wx, m.py)
	pingPill.Size = UDim2.fromOffset(m.pingW, m.ph)
	fpsPill.Position = UDim2.fromOffset(wx + m.pingW + d(8), m.py)
	fpsPill.Size = UDim2.fromOffset(m.fpsW, m.ph)
	clockPill.Position = UDim2.fromOffset(compact and (wx + ww - m.clockW - m.keyW - d(8)) or (wx + ww - d(35) - m.clockW), compact and m.row2y or m.py)
	clockPill.Size = UDim2.fromOffset(m.clockW, m.ph)
	keyPill.Position = UDim2.fromOffset(compact and (wx + ww - m.keyW) or (rx + rw - m.keyW), compact and m.row2y or m.py)
	keyPill.Size = UDim2.fromOffset(m.keyW, m.ph)
	pingLabel.TextSize = ps
	fpsLabel.TextSize = ps
	keyLabel.TextSize = ps
	clockLabel.TextSize = ps

	addTab.Size = UDim2.fromOffset(m.addSz, m.addSz)
	addTab.Position = UDim2.fromOffset(ww - m.addSz - d(12), compact and 8 or d(16))
	strip.Position = UDim2.fromOffset(d(10), compact and 8 or d(13))
	strip.Size = UDim2.fromOffset(ww - d(10) - (m.addSz + d(26)), TABH)

	GUTW = m.gutter
	box.TextSize = m.codeFont
	gutter.TextSize = m.codeFont
	LH = m.codeFont + 4
	local codeY = compact and (8 + TABH + 10) or d(84)
	local bottomH = m.twoRows and (m.bh * 2 + d(6)) or m.bh
	local codeH = wh - codeY - bottomH - d(34)
	if codeH < 40 then codeH = 40 end
	code.Position = UDim2.fromOffset(d(14), codeY)
	code.Size = UDim2.fromOffset(ww - d(28), codeH)
	panel.Position = UDim2.fromOffset(d(14), codeY)
	panel.Size = UDim2.fromOffset(ww - d(28), codeH)
	gutter.Size = UDim2.fromOffset(GUTW, 0)
	gutter.Position = UDim2.fromOffset(d(4), 0)
	box.Position = UDim2.fromOffset(GUTW + d(8), 0)
	refresh()

	status.Position = UDim2.fromOffset(d(14), wh - bottomH - d(30))
	status.Size = UDim2.fromOffset(ww - d(28), d(16))
	status.TextSize = compact and 10 or math.max(10, d(12))

	bottom.Position = UDim2.fromOffset(d(13), wh - d(12) - bottomH)
	bottom.Size = UDim2.fromOffset(ww - d(26), bottomH)
	fitBtn(execBtn, m.btn[1], m.bh)
	fitBtn(clearBtn, m.btn[2], m.bh)
	clearBtn.Position = UDim2.fromOffset(m.btn[1] + d(13), 0)
	fitBtn(pasteBtn, m.btn[3], m.bh)
	pasteBtn.Position = UDim2.fromOffset(m.btn[1] + m.btn[2] + d(26), 0)
	fitBtn(clipBtn, m.clipW, m.bh)
	if m.twoRows then
		clipBtn.Position = UDim2.fromOffset(0, m.bh + d(6))
	else
		clipBtn.Position = UDim2.fromOffset((ww - d(26)) - d(30) - m.clipW, 0)
	end
	clipBtn.BackgroundTransparency = A.btnDark

	rail.Position = UDim2.fromOffset(rx, wy)
	rail.Size = UDim2.fromOffset(rw, wh)
	railAdd.frame.Position = UDim2.fromOffset(math.floor((rw - m.addSz) / 2), d(14))
	railAdd.frame.Size = UDim2.fromOffset(m.addSz, m.addSz)
	railChev.frame.Position = UDim2.fromOffset(math.floor((rw - m.addSz) / 2), math.floor(wh / 2 - m.addSz / 2))
	railChev.frame.Size = UDim2.fromOffset(m.addSz, m.addSz)

	local fs = compact and 52 or d(56)
	fab.Size = UDim2.fromOffset(fs, fs)
	fab.Position = UDim2.fromOffset(OFFX + d(18), math.min(vp.Y - fs - 14, OFFY + DH * SC - d(84)))

	rebuild()

	R._bounds = { x = wx, y = wy, w = ww, h = wh, railX = rx, railW = rw, tabH = TABH, btnH = m.bh, compact = compact }
	print(string.format("[DeltaReplica] viewport %dx%d -> window %dx%d at %d,%d | rail %dx%d at %d | tab h=%d | buttons h=%d",
		math.floor(vp.X), math.floor(vp.Y), ww, wh, wx, wy, rw, wh, rx, TABH, m.bh))
end

layout = doLayout

pcall(function()
	table.insert(R._conns, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		pcall(doLayout)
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

R._panel = nil
R._destroyed = false
R._ui = { gui = gui, win = win, box = box, gutter = gutter, strip = strip, addTab = addTab, status = status, fab = fab, rail = rail, home = homeBtn, nav = navIcons }
doLayout()

pcall(function()
	task.spawn(function()
		while not R._destroyed do
			pcall(function()
				local ok, s = pcall(function() return os.date("%I:%M %p") end)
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
				pcall(function() fpsLabel.Text = string.format("%d FPS", math.floor(frames / acc + 0.5)) end)
				frames, acc = 0, 0
			end
			pcall(function()
				local stats = game:GetService("Stats")
				local item = stats.Network and stats.Network.ServerStatsItem and stats.Network.ServerStatsItem["Data Ping"]
				if item then pingLabel.Text = string.format("%.15f ms", item:GetValue()) end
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
	if layout == doLayout then layout = nil end
end

return R
