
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
