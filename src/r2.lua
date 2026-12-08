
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
