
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
