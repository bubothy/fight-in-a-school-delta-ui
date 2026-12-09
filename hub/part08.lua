		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
		ClearTextOnFocus = false, Position = udim(36, 0), Size = UDim2.new(1, -80, 1, 0),
	}, box)
	local clear = button(box, UDim2.new(1, -42, 0, 2), udim(30, 30), C.card, 8)
	iconWidget(clear, "close", 12, C.sub, udim(9, 9))
	H.searchBox = input
	input:GetPropertyChangedSignal("Text"):Connect(function()
		applyFilter(input.Text)
	end)
	clear.Activated:Connect(function()
		input.Text = ""
		applyFilter("")
	end)
end

local function buildBody(root)
	H.body = new("ScrollingFrame", {
		BackgroundColor3 = C.body, BackgroundTransparency = 0, BorderSizePixel = 0,
		Position = udim(PAD, HEADER_H + SEARCH_H),
		Size = UDim2.new(1, -PAD * 2, 1, -(HEADER_H + SEARCH_H + TABBAR_H)),
		CanvasSize = udim(0, 0), ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.sub, ClipsDescendants = true,
	}, root)
end

local function buildTabBar(root, rootWidth)
	local bar = new("Frame", {
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -TABBAR_H), Size = UDim2.new(1, 0, 0, TABBAR_H),
	}, root)
	H.tabBar = bar
	new("Frame", { BackgroundColor3 = C.white, BackgroundTransparency = 0.95, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1) }, bar)
	local row = new("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = udim(0, 1), Size = UDim2.new(1, 0, 1, -1),
		CanvasSize = udim(0, 0), ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0, ClipsDescendants = true,
	}, bar)
	H.tabRow = row
	local tabWidth = math.floor(rootWidth / 5)
	local scroll = tabWidth < 60
	if scroll then
		tabWidth = 60
		row.CanvasSize = udim(tabWidth * 5, TAB_H)
	else
		row.CanvasSize = udim(0, TAB_H)
	end
	local names = { "combat", "player", "visuals", "utility", "settings" }
	for index, tab in ipairs(TABS) do
		local size, position
		if scroll then
			size, position = udim(tabWidth, TAB_H), udim((index - 1) * tabWidth, 0)
		else
			size, position = UDim2.new(0.2, 0, 0, TAB_H), UDim2.new((index - 1) * 0.2, 0, 0, 0)
		end
		local accent = ACCENTS[tab.name] or C.sub
		local tabButton = button(row, position, size, C.card, 0)
		tabButton.BackgroundTransparency = 1
		base[tabButton] = 1
		local washTop = new("Frame", { BackgroundColor3 = accent, BorderSizePixel = 0, Position = udim(0, 2), Size = UDim2.new(1, 0, 0, 30), Visible = false }, tabButton)
		transparencyGradient(washTop, 0.86, 0.97)
		local washBottom = new("Frame", { BackgroundColor3 = accent, BorderSizePixel = 0, Position = udim(0, 32), Size = UDim2.new(1, 0, 0, TAB_H - 32), Visible = false }, tabButton)
		transparencyGradient(washBottom, 0.97, 1)
		local accentBar = new("Frame", { BackgroundColor3 = accent, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 2), Visible = false }, tabButton)
		local iconHolder, iconPaint = iconWidget(tabButton, names[index], 22, C.sub, UDim2.new(0.5, -11, 0, 8))
		local text = label(tabButton, tab.name, UDim2.new(1, 0, 0, 14), udim(0, 36), C.sub, 11)
		text.TextXAlignment = Enum.TextXAlignment.Center
		tabButton.Activated:Connect(function()
			flash(tabButton)
			selectTab(index)
		end)
		H.tabs[index] = {
			name = tab.name, index = index, accent = accent,
			button = tabButton, bar = accentBar, washTop = washTop, washBottom = washBottom,
			icon = iconHolder, iconPaint = iconPaint,
			text = text, cards = {}, canvas = { 0, 0 }, rows = 0,
		}
	end
end

local function buildToast(root)
	local toastFrame = new("Frame", {
		BackgroundColor3 = C.card, BorderSizePixel = 0, Visible = false,
		Position = UDim2.new(0, PAD, 1, -(TABBAR_H + TOAST_H + 8)),
		Size = UDim2.new(1, -PAD * 2, 0, TOAST_H),
	}, root)
	corner(toastFrame, 12)
	outline(toastFrame, 0.92)
	local bar = new("Frame", { BackgroundColor3 = H.accent, BorderSizePixel = 0, Position = udim(10, 8), Size = udim(3, TOAST_H - 16) }, toastFrame)
	corner(bar, 2)
	H.toastText = label(toastFrame, "", UDim2.new(1, -34, 0, TOAST_H), udim(20, 0), C.text, 12)
	H.toastFrame = toastFrame
	addTint(function(color) bar.BackgroundColor3 = color end)
end

local function buildRestore(gui)
	local restore = button(gui, udim(12, 160), udim(44, 44), H.accent, 22, 0.05)
	iconWidget(restore, "logo", 18, C.white, udim(13, 13))
	restore.Visible = false
	local dragging, moved, lastX, lastY = false, 0, 0, 0
	restore.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging, moved = true, 0
			lastX, lastY = input.Position.X, input.Position.Y
		end
	end)
	restore.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement then
			local dx, dy = input.Position.X - lastX, input.Position.Y - lastY
			lastX, lastY = input.Position.X, input.Position.Y
			moved = moved + math.abs(dx) + math.abs(dy)
			local x = clamp(restore.Position.X.Offset + dx, 0, math.max(0, H.gui.AbsoluteSize.X - 44))
			local y = clamp(restore.Position.Y.Offset + dy, 0, math.max(0, H.gui.AbsoluteSize.Y - 44))
			restore.Position = udim(x, y)
		end
	end)
	track(UserInputService.InputEnded:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
			if moved < 6 then
				H.root.Visible = true
				restore.Visible = false
			end
		end
	end))
	H.restore = restore
	addTint(function(color) restore.BackgroundColor3 = color end)
end

-- Build
local function build(width)
	H.destroy()
	H.accent = ACCENTS[TABS[1].name]
	local gui = makeGui()
	local root = new("Frame", {
		BackgroundColor3 = C.white, BorderSizePixel = 0, ClipsDescendants = true,
		Position = udim(PAD, PAD), Size = UDim2.new(1, -PAD * 2, 1, -PAD * 2),
	}, gui)
	corner(root, 16)
	outline(root, 0.92, 1)
	gradient(root, C.top, C.bottom, 90)
	H.gui, H.root = gui, root
	H.rootWidth = width or root.AbsoluteSize.X
	H.twoColumns = H.rootWidth > TWO_COLUMN_MIN

	buildHeader(root)
	buildSearch(root)
	buildBody(root)
	buildTabBar(root, H.rootWidth)
	buildToast(root)
	buildRestore(gui)

	for index, tab in ipairs(TABS) do
		local ok, err = pcall(function()
			local chunks = chunkRows(tab.rows)
			local layouts, canvases = layoutChunks(chunks)
			local entry = H.tabs[index]
			entry.canvas = canvases
			entry.rows = 0
			for cardIndex, chunk in ipairs(chunks) do
				local card = buildTabCard(H.body, entry, chunk, layouts[1][cardIndex], cardIndex, index == 1)
				card.layout = layouts
				entry.cards[cardIndex] = card
				entry.rows = entry.rows + #chunk
			end
			if entry.cards[1] then
				entry.empty = label(entry.cards[1].frame, "No matches", udim(140, 18), udim(14, CARD_TOP + 4), C.sub, 12)
				entry.empty.Visible = false
			end
		end)
		if not ok then fail(tab.name, err) end
	end
	applyMode(H.twoColumns)

	local total = 0