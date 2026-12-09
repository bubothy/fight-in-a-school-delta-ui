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

local stage = mk("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui)
local dim = mk("Frame", {
	Name = "Backdrop", BackgroundColor3 = rgb(0, 0, 0), BackgroundTransparency = 0.28,
	Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 1,
}, stage)

-- Top bar: X pill, Home circle, one long pill with four icons.
local top = mk("Frame", { Name = "TopRow", BackgroundTransparency = 1, ZIndex = 8 }, stage)
local closePill = pill(top, 60, "bar", "ClosePill")
local closeBtn = mk("Frame", { Name = "CloseUi", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, closePill)
glyph(closeBtn, "x", 20, PAL.text)
local homeBtn = mk("Frame", { Name = "HomeBtn", BackgroundColor3 = PAL.blue, BorderSizePixel = 0 }, top)
rnd(homeBtn, 999)
local homeIcon = glyph(homeBtn, "home", 24, PAL.white)
local navPill = pill(top, 60, "nav", "NavPill")
local navKeys = { "console", "gamepad", "cloud", "gear" }
local navGlyphs = { "terminal", "gamepad", "cloud", "gear" }
local navIcons = {}
for i = 1, 4 do
	local b = mk("Frame", { Name = "Nav_" .. navKeys[i], BackgroundTransparency = 1 }, navPill)
	local hl = mk("Frame", { Name = "Active", BackgroundColor3 = PAL.blue, BackgroundTransparency = 1, BorderSizePixel = 0 }, b)
	rnd(hl, 999)
	glyph(b, navGlyphs[i], 20, PAL.text)
	local key = navKeys[i]
	b.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pcall(function() R._showPanel(key) end)
		end
	end)
	navIcons[key] = { frame = b, hl = hl }
end

local function statusPill(par, iconName, text, name)
	local p = pill(par, 26, "small", name)
	local ic = mk("Frame", { Name = "Icon", BackgroundTransparency = 1, Size = UDim2.fromOffset(16, 16) }, p)
	glyph(ic, iconName, 13, PAL.text)
	local l = mk("TextLabel", {
		Name = "Label", BackgroundTransparency = 1, Font = FONT, Text = text, TextColor3 = PAL.text,
		TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, p)
	return p, l
end

local leftPills = mk("Frame", { Name = "LeftPills", BackgroundTransparency = 1, ZIndex = 8 }, stage)
local pingPill, pingLabel = statusPill(leftPills, "wifi", "0 ms", "PingPill")
local fpsPill, fpsLabel = statusPill(leftPills, "bolt", "0 FPS", "FpsPill")
local rightPills = mk("Frame", { Name = "RightPills", BackgroundTransparency = 1, ZIndex = 8 }, stage)
local clockPill, clockLabel = statusPill(rightPills, "clock", "10:59 PM", "ClockPill")
local keyPill, keyLabel = statusPill(rightPills, "key", "Keyless", "Keyless")

local win = mk("Frame", {
	Name = "Window", BackgroundColor3 = PAL.win, BackgroundTransparency = A.win,
	BorderSizePixel = 0, ZIndex = 4,
}, stage)
rnd(win, 18)
R._win = win

local strip = mk("ScrollingFrame", {
	Name = "Tabs", BackgroundTransparency = 1, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X,
	ScrollBarThickness = 0, ClipsDescendants = true, ZIndex = 6,
}, win)
mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6) }, strip)

local addTab = mk("Frame", {
	Name = "AddTab", BackgroundColor3 = PAL.bar, BackgroundTransparency = A.bar, BorderSizePixel = 0, ZIndex = 7,
}, win)
rnd(addTab, 14)
glyph(addTab, "docplus", 20, PAL.text)

local code = mk("ScrollingFrame", {
	Name = "Code", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
	ScrollBarImageColor3 = PAL.num, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
	ClipsDescendants = true, ZIndex = 5,
}, win)
local body = mk("Frame", { Name = "Body", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, code)
local gutter = mk("TextLabel", {
	Name = "Gutter", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Font = MONO,
	Text = "1", TextColor3 = PAL.num, TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top,
}, body)
local box = mk("TextBox", {
	Name = "Editor", BackgroundTransparency = 1, ClearTextOnFocus = false, MultiLine = true,
	TextWrapped = false, Font = MONO, TextSize = 15, TextColor3 = PAL.code,
	Text = "", PlaceholderText = "", PlaceholderColor3 = PAL.num,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 6,
}, body)

local status = mk("TextLabel", {
	Name = "Status", BackgroundTransparency = 1, Font = FONT, Text = "Ready.", TextColor3 = PAL.dim,
	TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6,
}, win)

local function bottomBtn(par, name, label, iconName, dark, onClick)
	local b = mk("Frame", {
		Name = name, BorderSizePixel = 0, ZIndex = 6,
		BackgroundColor3 = dark and PAL.btnDark or PAL.btn,
		BackgroundTransparency = dark and A.btnDark or A.btn,
	}, par)
	rnd(b, 12)
	local ic = mk("Frame", { Name = "Icon", BackgroundTransparency = 1 }, b)
	glyph(ic, iconName, 18, PAL.text)
	local l = mk("TextLabel", {
		Name = "Label", BackgroundTransparency = 1, Font = FONT, Text = label, TextColor3 = PAL.text,
		TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, b)
	b.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pcall(onClick)
		end
	end)
	return b, ic, l
end

local bottom = mk("Frame", { Name = "Bottom", BackgroundTransparency = 1, ZIndex = 6 }, win)
local execBtn, execIc, execLbl = bottomBtn(bottom, "Btn_Execute", "Execute", "play", false, function() R._run(box.Text, "Execute") end)
local clearBtn, clearIc, clearLbl = bottomBtn(bottom, "Btn_Clear", "Clear", "x", false, function() R._clear() end)
local pasteBtn, pasteIc, pasteLbl = bottomBtn(bottom, "Btn_Paste", "Paste", "clipboard", false, function() R._paste() end)
local clipBtn, clipIc, clipLbl = bottomBtn(bottom, "Btn_Execute clipboard", "Execute clipboard", "clipboard", true, function() R._runClip() end)

local rail = mk("Frame", {
	Name = "Rail", BackgroundColor3 = PAL.bar, BackgroundTransparency = A.bar, BorderSizePixel = 0, ZIndex = 7,
}, stage)
rnd(rail, 18)
local function railBtn(name, iconName, onClick)
	local b = mk("Frame", { Name = name, BackgroundTransparency = 1 }, rail)
	glyph(b, iconName, 20, PAL.text)
	b.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			pcall(onClick)
		end
	end)
	return b
end
local railAdd = railBtn("RailAdd", "docplus", function() R._addTab() end)
local railChev = railBtn("RailChevron", "chevron", function() R._collapse(true) end)

local fab = mk("Frame", { Name = "Fab", BackgroundColor3 = PAL.blue, BorderSizePixel = 0, Visible = false, ZIndex = 9 }, stage)
rnd(fab, 999)
glyph(fab, "delta", 24, PAL.white)

local panel = mk("ScrollingFrame", {
	Name = "Panel", BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = PAL.num,
	Visible = false, ZIndex = 5,
}, win)
mk("UIListLayout", { Padding = UDim.new(0, 8) }, panel)

local d
local LH, GUTW, TABF = 19, 46, 15
local AC = PAL.blue
local BAD = rgb(240, 82, 82)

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
	for _ in tostring(t):gmatch("\n") do n = n + 1 end
	return n
end
local function refresh()
	local n = math.max(1, math.min(countLines(box.Text or ""), 3000))
	gutter.Text = nums(n)
	gutter.TextSize = TABF
	box.TextSize = TABF
	box.Size = UDim2.new(1, 0, 0, n * LH + 10)
end

local function st(msg, bad)
	status.Text = tostring(msg)
	status.TextColor3 = bad and BAD or PAL.dim
end

R._tabs = { { name = "New tab", text = "" } }
R._active = 1
R._scale = 1

local function save()
	local t = R._tabs[R._active]
	if t then t.text = box.Text end
end

local function rebuild()
	for _, c in ipairs(strip:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	local padL, icon, padM, padR, xw = d(12), d(18), d(8), d(10), d(22)
	local stripW = math.max(d(120), strip.AbsoluteSize.X)
	for i, t in ipairs(R._tabs) do
		local active = i == R._active
		local textW = tw(t.name, math.max(11, d(15)))
		local want = padL + icon + padM + textW + padR + xw + d(8)
		local wTextMax = math.max(d(150), stripW - d(8))
		local w = math.min(want, wTextMax)
		local textX = padL + icon + padM
		local textW2 = math.max(d(24), w - textX - xw - padR - d(6))
		local f = mk("Frame", {
			Name = "Tab" .. i, BackgroundColor3 = active and AC or PAL.btn,
			BackgroundTransparency = active and 0 or 0.75,
			Size = UDim2.fromOffset(w, TABH), BorderSizePixel = 0, LayoutOrder = i, ClipsDescendants = true,
		}, strip)
		rnd(f, 14)
		local ih = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(icon, TABH), Position = UDim2.fromOffset(padL, 0) }, f)
		glyph(ih, "file", icon, active and PAL.white or PAL.text)
		mk("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.fromOffset(textW2, TABH), Position = UDim2.fromOffset(textX, 0),
			Font = FONT, Text = t.name, TextColor3 = active and PAL.white or PAL.text,
			TextSize = math.max(11, d(15)), TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, f)
		f.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				pcall(function() R._select(i) end)
			end
		end)
		if active then
			local xb = mk("Frame", {
				Name = "CloseTab", BackgroundTransparency = 1, Size = UDim2.fromOffset(xw, TABH),
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -d(4), 0, 0),
			}, f)
			glyph(xb, "x", 13, PAL.white)
			xb.InputBegan:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					pcall(function() R._close(i) end)
				end
			end)
		end
	end
	R._tabRects = {}
end

R._select = function(i)
	save()
	R._active = math.clamp(i, 1, #R._tabs)
	box.Text = R._tabs[R._active].text or ""
	refresh()
	rebuild()
	pcall(function() R._layout() end)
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
	pcall(function() R._layout() end)
	st("Tab closed.", false)
end

local function clearPanel()
	for _, c in ipairs(panel:GetChildren()) do
		if not c:IsA("UIListLayout") then c:Destroy() end
	end
end
local function h1(s)
	return mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Font = FB, Text = s, TextColor3 = PAL.text, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left }, panel)
end
local function para(s, col)
	return mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = FONT,
		Text = s, TextColor3 = col or PAL.dim, TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
end
local function row(title, sub)
	local r = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44) }, panel)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Font = FONT, Text = title, TextColor3 = PAL.text, TextSize = 13 }, r)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 22), Font = FONT, Text = sub, TextColor3 = PAL.dim, TextSize = 11 }, r)
	return r
end
local function switchRow(title, sub, get, flip)
	local r = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 50) }, panel)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -60, 0, 22), Font = FONT, Text = title, TextColor3 = PAL.text, TextSize = 13 }, r)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -60, 0, 18), Position = UDim2.fromOffset(0, 22), Font = FONT, Text = sub, TextColor3 = PAL.dim, TextSize = 11 }, r)
	local sw = mk("Frame", {
		Name = "Switch", BackgroundColor3 = PAL.btn, BackgroundTransparency = A.btn, Size = UDim2.fromOffset(44, 26),
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BorderSizePixel = 0,
	}, r)
	rnd(sw, 13)
	local kn = mk("Frame", { BackgroundColor3 = PAL.white, Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(3, 3), BorderSizePixel = 0 }, sw)
	rnd(kn, 10)
	local function render()
		local on = get()
		sw.BackgroundColor3 = on and AC or PAL.btn
		sw.BackgroundTransparency = on and 0 or A.btn
		kn.Position = UDim2.fromOffset(on and 21 or 3, 3)
	end
	render()
	local function hit(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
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
	para("Version 2.748.1527.")
	para("A copy of the Delta window: tabbed editor, console, clipboard buttons and settings. It runs no game code.")
	para("RightShift, the top X, or the rail chevron collapses the window to the round button.")
end
BUILDERS.console = function()
	h1("Console")
	if #R._logs == 0 then para("Nothing yet. Press Execute to run the code.") end
	for i = #R._logs, math.max(1, #R._logs - 40), -1 do
		local e = R._logs[i]
		para(e.text, e.bad and BAD or PAL.dim)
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
		pcall(function() R._layout() end)
		st("Theme changed.", false)
	end)
	switchRow("UI scale", "Full size or 90 percent", function()
		return R._scale == 1
	end, function()
		R._scale = (R._scale == 1) and 0.9 or 1
		pcall(function() R._layout() end)
		st("UI scale set to " .. tostring(R._scale), false)
	end)
end

local function highlight()
	for k, b in pairs(navIcons) do
		b.hl.BackgroundTransparency = (R._panel == k) and 0.15 or 1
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
	if type(getclipboard) ~= "function" then return nil, "This executor has no getclipboard. Paste by hand." end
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
	local v, e = clipboard()
	if not v then st(e, true) return end
	box.Text = v
	refresh()
	st("Pasted " .. tostring(#v) .. " characters.", false)
end
R._runClip = function()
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

-- Pills size themselves to icon + text + padding.
local function fitPill(p, label, iconW, pad)
	local textW = tw(label.Text or "", label.TextSize, false)
	local h = p.Size.Y.Offset
	local ic = p:FindFirstChild("Icon")
	if ic then
		local isz = math.min(h - 8, iconW)
		ic.Size = UDim2.fromOffset(isz, isz)
		ic.Position = UDim2.fromOffset(pad, math.floor((h - isz) / 2))
		label.Position = UDim2.fromOffset(pad + isz + 6, 0)
		label.Size = UDim2.new(1, -(pad * 2 + isz + 6), 1, 0)
	end
	p.Size = UDim2.fromOffset(pad * 2 + iconW + 6 + textW, h)
	return p.Size.X.Offset
end
R._fitPills = function()
	local pad = d(10)
	local a = fitPill(pingPill, pingLabel, d(16), pad)
	local b = fitPill(fpsPill, fpsLabel, d(16), pad)
	local c = fitPill(clockPill, clockLabel, d(16), pad)
	local k = fitPill(keyPill, keyLabel, d(16), pad)
	return a, b, c, k
end

local DW, DH = 1280, 591
local SC, OFFX, OFFY = 1, 0, 0
local TABH = 54
local L = { wx = 0, py = 0, ph = 26, rx = 0, rw = 70, gap = 12 }
d = function(n)
	return math.floor(n * SC + 0.5)
end

local function addRect(name, x, y, w, h, parent)
	R._rects[#R._rects + 1] = { name = name, x = x, y = y, w = w, h = h, parent = parent }
end
local function checkOverlaps(tag, silent)
	local bad = 0
	for i = 1, #R._rects do
		for j = i + 1, #R._rects do
			local a, b = R._rects[i], R._rects[j]
			local skip = (a.parent == b.name) or (b.parent == a.name)
			if not skip then
				local ix = math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x)
				local iy = math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
				if ix > 0 and iy > 0 then
					bad = bad + 1
					print(string.format("[DeltaReplica] OVERLAP at %s: %s / %s by %dx%d", tag, a.name, b.name, ix, iy))
				end
			end
		end
	end
	if bad == 0 and not silent then
		print(string.format("[DeltaReplica] overlaps at %s: none (%d rects)", tag, #R._rects))
	end
	return bad
end

local function placePills()
	local wPing, wFps, wClock, wKey = R._fitPills()
	local gap = L.gap
	pingPill.Position = UDim2.fromOffset(L.wx, L.py)
	fpsPill.Position = UDim2.fromOffset(L.wx + wPing + gap, L.py)
	local rightW = wClock + gap + wKey
	local rightX = L.rx + L.rw - rightW
	local leftEnd = L.wx + wPing + gap + wFps
	local ry = L.py
	if leftEnd + gap > rightX then
		ry = L.py - (L.ph + d(8))
	end
	clockPill.Position = UDim2.fromOffset(rightX, ry)
	keyPill.Position = UDim2.fromOffset(rightX + wClock + gap, ry)
	L.pillRightY = ry
end

local function doLayout(vpx, vpy)
	local cam = workspace.CurrentCamera
	local vp = Vector2.new(vpx or (cam and cam.ViewportSize.X) or DW, vpy or (cam and cam.ViewportSize.Y) or DH)
	local compact = vp.X < 760
	SC = math.min(vp.X / DW, vp.Y / DH) * (R._scale or 1)
	if compact then SC = math.max(SC, 0.42) end
	if SC <= 0 then SC = 1 end
	OFFX = math.floor((vp.X - DW * SC) / 2)
	OFFY = math.floor((vp.Y - DH * SC) / 2)
	local function v(x, cx)
		return compact and cx or d(x)
	end
	R._rects = {}

	local rw = v(70, 40)
	local ww = compact and (vp.X - math.floor(vp.X * 0.06) - rw - 6) or d(1030)
	local wh = compact and math.min(math.floor(vp.Y * 0.6), 430) or d(415)
	local wx = compact and math.floor(vp.X * 0.03) or (OFFX + d(90))
	local wy = compact and math.floor((vp.Y - wh) / 2 + 16) or (OFFY + d(160))
	local rx = compact and (wx + ww + 6) or (wx + ww + d(8))
	TABH = v(54, 40)

	win.Position = UDim2.fromOffset(wx, wy)
	win.Size = UDim2.fromOffset(ww, wh)

	-- Top bar
	local topH, xd, hd, nw, tgap = v(62, 46), v(60, 44), v(68, 46), v(284, 176), v(8, 8)
	local total = xd + tgap + hd + tgap + nw
	local topX, topY = math.floor((vp.X - total) / 2), v(14, 16)
	top.Position = UDim2.fromOffset(topX, topY)
	top.Size = UDim2.fromOffset(total, topH)
	closePill.Position = UDim2.fromOffset(0, 0)
	closePill.Size = UDim2.fromOffset(xd, topH)
	closeBtn.Size = UDim2.fromOffset(xd, topH)
	homeBtn.Position = UDim2.fromOffset(xd + tgap, 0)
	homeBtn.Size = UDim2.fromOffset(hd, topH)
	local hsz = v(24, 20)
	homeIcon.Size = UDim2.fromOffset(hsz, hsz)
	navPill.Position = UDim2.fromOffset(xd + tgap + hd + tgap, 0)
	navPill.Size = UDim2.fromOffset(nw, topH)
	local step = math.floor(nw / 4)
	local isz = math.min(step, topH) - v(6, 4)
	for i, k in ipairs(navKeys) do
		local b = navIcons[k].frame
		b.Position = UDim2.fromOffset((i - 1) * step + math.floor((step - isz) / 2), math.floor((topH - isz) / 2))
		b.Size = UDim2.fromOffset(isz, isz)
		navIcons[k].hl.Size = UDim2.fromOffset(isz, isz)
	end
	addRect("close", topX, topY, xd, topH)
	addRect("home", topX + xd + tgap, topY, hd, topH)
	addRect("nav", topX + xd + tgap + hd + tgap, topY, nw, topH)

	-- Pills
	local ph = v(26, 24)
	leftPills.Position = UDim2.fromOffset(0, 0)
	leftPills.Size = UDim2.fromScale(1, 1)
	rightPills.Position = UDim2.fromOffset(0, 0)
	rightPills.Size = UDim2.fromScale(1, 1)
	local fs = v(12, 10)
	for _, l in ipairs({ pingLabel, fpsLabel, clockLabel, keyLabel }) do
		l.TextSize = fs
	end
	for _, p in ipairs({ pingPill, fpsPill, clockPill, keyPill }) do
		p.Size = UDim2.fromOffset(p.Size.X.Offset, ph)
	end
	L = { wx = wx, py = wy - ph - v(6, 8), ph = ph, rx = rx, rw = rw, gap = v(12, 10) }
	placePills()

	-- Window contents
	local addSz = v(44, 36)
	addTab.Size = UDim2.fromOffset(addSz, addSz)
	addTab.Position = UDim2.fromOffset(ww - addSz - v(12, 10), v(16, 10))
	strip.Position = UDim2.fromOffset(v(10, 8), v(13, 8))
	strip.Size = UDim2.fromOffset(ww - v(10, 8) - addSz - v(26, 22), TABH)

	local bh = v(45, 40)
	local gap13 = v(13, 8)
	local bw = { v(146, 96), v(115, 74), v(128, 78) }
	local clipW = d(24) + v(18, 16) + d(8) + tw("Execute clipboard", v(14, 12)) + d(24)
	local twoRows = false
	local rowW = bw[1] + gap13 + bw[2] + gap13 + bw[3]
	if rowW + gap13 + clipW > ww - v(26, 20) - v(30, 10) then
		twoRows = true
	end
	local bottomH = twoRows and (bh * 2 + v(8, 6)) or bh
	local bottomY = wh - v(12, 10) - bottomH
	bottom.Position = UDim2.fromOffset(v(13, 10), bottomY)
	bottom.Size = UDim2.fromOffset(ww - v(26, 20), bottomH)
	R._bottomH = bottomH

	local function fitBtn(b, ic, lbl, w, h, x, y)
		b.Size = UDim2.fromOffset(w, h)
		b.Position = UDim2.fromOffset(x, y)
		lbl.TextSize = v(14, 12)
		local isz = v(18, 16)
		local textW = math.min(tw(lbl.Text, lbl.TextSize), w - (isz + d(8) + d(20)))
		local contentW = isz + d(8) + textW
		local x0 = math.max(d(8), math.floor((w - contentW) / 2))
		ic.Position = UDim2.fromOffset(x0, math.floor((h - isz) / 2))
		ic.Size = UDim2.fromOffset(isz, isz)
		lbl.Position = UDim2.fromOffset(x0 + isz + d(8), 0)
		lbl.Size = UDim2.fromOffset(math.max(d(10), w - (x0 + isz + d(8)) - d(8)), h)
	end
	fitBtn(execBtn, execIc, execLbl, bw[1], bh, 0, 0)
	fitBtn(clearBtn, clearIc, clearLbl, bw[2], bh, bw[1] + gap13, 0)
	fitBtn(pasteBtn, pasteIc, pasteLbl, bw[3], bh, bw[1] + bw[2] + gap13 * 2, 0)
	if twoRows then
		fitBtn(clipBtn, clipIc, clipLbl, clipW, bh, bottom.Size.X.Offset - clipW, bh + v(8, 6))
	else
		fitBtn(clipBtn, clipIc, clipLbl, clipW, bh, bottom.Size.X.Offset - v(30, 10) - clipW, 0)
	end

	local statusH = v(18, 16)
	local statusY = bottomY - v(8, 6) - statusH
	status.Position = UDim2.fromOffset(v(13, 10), statusY)
	status.Size = UDim2.fromOffset(ww - v(26, 20), statusH)
	status.TextSize = v(12, 10)

	GUTW = math.max(v(46, 32), 22)
	TABF = v(15, 11)
	LH = TABF + 4
	local codeY = v(84, 56)
	local codeH = math.max(v(60, 50), statusY - v(8, 6) - codeY)
	code.Position = UDim2.fromOffset(v(14, 10), codeY)
	code.Size = UDim2.fromOffset(ww - v(28, 20), codeH)
	panel.Position = code.Position
	panel.Size = code.Size
	body.Size = UDim2.new(1, 0, 0, 0)
	gutter.Position = UDim2.fromOffset(v(14, 8), 0)
	gutter.Size = UDim2.fromOffset(GUTW, 0)
	box.Position = UDim2.fromOffset(v(14, 8) + GUTW + d(12), 0)
	box.TextSize = TABF
	refresh()

	-- Rail
	local chevSz = v(44, 36)
	rail.Position = UDim2.fromOffset(rx, wy)
	rail.Size = UDim2.fromOffset(rw, wh)
	railAdd.Size = UDim2.fromOffset(chevSz, chevSz)
	railAdd.Position = UDim2.fromOffset(math.floor((rw - chevSz) / 2), v(10, 10))
	railChev.Size = UDim2.fromOffset(chevSz, chevSz)
	railChev.Position = UDim2.fromOffset(math.floor((rw - chevSz) / 2), math.floor(wh / 2 - chevSz / 2))

	local fabSz = v(56, 50)
	fab.Size = UDim2.fromOffset(fabSz, fabSz)
	fab.Position = UDim2.fromOffset(OFFX + d(18), math.min(vp.Y - fabSz - 12, OFFY + DH * SC - d(84)))

	rebuild()

	-- Rect table for the overlap check (stage pixels).
	local pw, pf = pingPill.Size.X.Offset, fpsPill.Size.X.Offset
	local pc, pkk = clockPill.Size.X.Offset, keyPill.Size.X.Offset
	addRect("ping", pingPill.Position.X.Offset, L.py, pw, ph)
	addRect("fps", fpsPill.Position.X.Offset, L.py, pf, ph)
	addRect("clock", clockPill.Position.X.Offset, L.pillRightY, pc, ph)
	addRect("key", keyPill.Position.X.Offset, L.pillRightY, pkk, ph)
	addRect("win", wx, wy, ww, wh)
	addRect("addTab", wx + addTab.Position.X.Offset, wy + addTab.Position.Y.Offset, addSz, addSz, "win")
	addRect("tabs", wx + strip.Position.X.Offset, wy + strip.Position.Y.Offset, strip.Size.X.Offset, TABH, "win")
	addRect("editor", wx + code.Position.X.Offset, wy + code.Position.Y.Offset, code.Size.X.Offset, codeH, "win")
	addRect("console", wx + status.Position.X.Offset, wy + statusY, ww - v(26, 20), statusH, "win")
	addRect("exec", wx + v(13, 10), wy + bottomY, bw[1], bh, "win")
	addRect("clear", wx + v(13, 10) + bw[1] + gap13, wy + bottomY, bw[2], bh, "win")
	addRect("paste", wx + v(13, 10) + bw[1] + bw[2] + gap13 * 2, wy + bottomY, bw[3], bh, "win")
	local clipX = wx + v(13, 10) + clipBtn.Position.X.Offset
	local clipY = wy + bottomY + clipBtn.Position.Y.Offset
	addRect("clip", clipX, clipY, clipW, bh, "win")
	addRect("rail", rx, wy, rw, wh)
	addRect("railAdd", rx + railAdd.Position.X.Offset, wy + railAdd.Position.Y.Offset, chevSz, chevSz, "rail")
	addRect("railChev", rx + railChev.Position.X.Offset, wy + railChev.Position.Y.Offset, chevSz, chevSz, "rail")

	local tag = string.format("%dx%d", math.floor(vp.X), math.floor(vp.Y))
	R._bounds = { x = wx, y = wy, w = ww, h = wh, railX = rx, railW = rw, tabH = TABH, btnH = bh, compact = compact }
	print(string.format("[DeltaReplica] %s -> window %dx%d at %d,%d | rail %dx%d at %d | tab h=%d | buttons h=%d",
		tag, ww, wh, wx, wy, rw, wh, rx, TABH, bh))
	checkOverlaps(tag, vpx ~= nil)
	return tag
end

R._layout = function()
	return doLayout()
end
R._layoutAt = function(w, h)
	return doLayout(w, h)
end
R._placePills = function()
	placePills()
	local function setr(name, x, y, w, h)
		for _, r in ipairs(R._rects) do
			if r.name == name then
				r.x, r.y, r.w, r.h = x, y, w, h
			end
		end
	end
	setr("ping", pingPill.Position.X.Offset, pingPill.Position.Y.Offset, pingPill.Size.X.Offset, L.ph)
	setr("fps", fpsPill.Position.X.Offset, fpsPill.Position.Y.Offset, fpsPill.Size.X.Offset, L.ph)
	setr("clock", clockPill.Position.X.Offset, clockPill.Position.Y.Offset, clockPill.Size.X.Offset, L.ph)
	setr("key", keyPill.Position.X.Offset, keyPill.Position.Y.Offset, keyPill.Size.X.Offset, L.ph)
	return checkOverlaps("live", true)
end
R._check = function(tag)
	return checkOverlaps(tag or "live", false)
end

R._panel = nil
R._destroyed = false
R._ui = { gui = gui, win = win, box = box, gutter = gutter, strip = strip, addTab = addTab, status = status, fab = fab, rail = rail, home = homeBtn, nav = navIcons }

local function tapped(inp)
	return inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch
end
addTab.InputBegan:Connect(function(inp)
	if tapped(inp) then pcall(function() R._addTab() end) end
end)
closeBtn.InputBegan:Connect(function(inp)
	if tapped(inp) then pcall(function() R._collapse(true) end) end
end)
homeBtn.InputBegan:Connect(function(inp)
	if tapped(inp) then pcall(function() R._showPanel("home") end) end
end)
fab.InputBegan:Connect(function(inp)
	if tapped(inp) then pcall(function() R._collapse(false) end) end
end)
box:GetPropertyChangedSignal("Text"):Connect(function()
	pcall(refresh)
end)
pcall(function()
	table.insert(R._conns, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		pcall(function() R._layout() end)
	end))
end)
pcall(function()
	table.insert(R._conns, UIS.InputBegan:Connect(function(inp, busy)
		if busy then return end
		if inp.KeyCode == Enum.KeyCode.RightShift then
			pcall(function() R._collapse(not R._collapsed) end)
		end
	end))
end)

doLayout()

pcall(function()
	task.spawn(function()
		while not R._destroyed do
			pcall(function()
				local s = os.date("%I:%M %p")
				s = s:gsub("^0", "")
				if clockLabel.Text ~= s then
					clockLabel.Text = s
					R._placePills()
				end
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
		table.insert(R._conns, conn)
		while not R._destroyed do
			if acc >= 0.5 then
				pcall(function()
					fpsLabel.Text = string.format("%d FPS", math.floor(frames / acc + 0.5))
					R._placePills()
				end)
				frames, acc = 0, 0
			end
			pcall(function()
				local stats = game:GetService("Stats")
				local net = stats and stats.Network
				local holder = net and net.ServerStatsItem
				local item = holder and holder["Data Ping"]
				if item then
					local v = item:GetValue()
					pingLabel.Text = string.format("%.15f ms", v)
					R._placePills()
				end
			end)
			task.wait(0.5)
		end
		pcall(function() conn:Disconnect() end)
	end)
end)

R._checkAt = function(w, h)
	return doLayout(w, h)
end

pcall(function()
	print("[DeltaReplica] reference checks")
	R._layoutAt(1280, 591)
	R._layoutAt(1920, 1080)
	R._layoutAt(1024, 768)
	R._layoutAt(375, 667)
	R._layout()
end)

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
