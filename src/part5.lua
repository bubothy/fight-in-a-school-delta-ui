	corner(box, 8)
	pad(box, 10, 0, 10, 0)
	bind(win, box, "BackgroundColor3", "surface2")
	bind(win, box, "TextColor3", "text")
	bind(win, box, "PlaceholderColor3", "sub")

	local element = { Value = tostring(cfg.Default or "") }
	function element:Set(v, silent)
		v = tostring(v or "")
		self.Value = v
		box.Text = v
		storeFlag(win, cfg.Flag, v)
		if not silent and cfg.Callback then
			safe("textbox " .. tostring(cfg.Name), cfg.Callback, v)
		end
	end
	box.FocusLost:Connect(function(enterPressed)
		if box.Text ~= element.Value then
			element:Set(box.Text, false)
		end
	end)

	setterFor(win, cfg.Flag, function(v, silent)
		element:Set(v, silent)
	end)
	storeFlag(win, cfg.Flag, element.Value)
	tab._elements[#tab._elements + 1] = element
	return element
end

--------------------------------------------------------------------------------
-- Button, label, paragraph, divider
--------------------------------------------------------------------------------

local function createButton(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local block = addBlock(tab, 0, cfg.Name or "Button")
	local btn = makeButton(block, {
		text = cfg.Name or "Button",
		primary = cfg.Primary == true,
		icon = cfg.Icon,
		size = UDim2.new(1, 0, 0, TOUCH and 44 or 38),
		height = TOUCH and 44 or 38,
		bg = cfg.Primary and THEMES[win._theme].accent or THEMES[win._theme].surface2,
		onClick = cfg.Callback,
	})
	btn.Frame.LayoutOrder = 1
	if cfg.Primary then
		bind(win, btn.Frame, "BackgroundColor3", "accent")
	else
		bind(win, btn.Frame, "BackgroundColor3", "surface2")
	end
	pad(block, 0, 2, 0, 2)
	tab._elements[#tab._elements + 1] = btn
	return btn
end

local function createLabel(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local text = cfg.Name or cfg.Text or "Label"
	local block = addBlock(tab, 0, text)
	local label = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = FONT_MED,
		Text = tostring(text),
		TextColor3 = THEMES[win._theme].text,
		TextSize = cfg.TextSize or 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
	}, block)
	pad(block, 12, 6, 12, 6)
	bind(win, label, "TextColor3", "text")
	local element = { SetText = function(_, v)
		label.Text = tostring(v)
	end }
	tab._elements[#tab._elements + 1] = element
	return element
end

local function createParagraph(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local text = cfg.Name or cfg.Text or ""
	local block = addBlock(tab, 0, text)
	local label = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = FONT,
		Text = tostring(text),
		TextColor3 = THEMES[win._theme].sub,
		TextSize = cfg.TextSize or 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
	}, block)
	pad(block, 12, 5, 12, 5)
	bind(win, label, "TextColor3", "sub")
	local element = { SetText = function(_, v)
		label.Text = tostring(v)
	end }
	tab._elements[#tab._elements + 1] = element
	return element
end

local function createDivider(tab)
	local block = addBlock(tab, 17, "divider")
	local line = mk("Frame", {
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.92,
		Size = UDim2.new(1, -24, 0, 1),
		Position = UDim2.fromOffset(12, 8),
		BorderSizePixel = 0,
	}, block)
	return line
end

--------------------------------------------------------------------------------
-- Color picker
--------------------------------------------------------------------------------

local function createColorPicker(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local color = cfg.Default or Color3.fromRGB(47, 127, 246)
	local row, ctl, _, _, block = addRow(tab, cfg.Name or "Color", cfg.Desc, 50)
	local swatch = mk("Frame", {
		Name = "Swatch",
		BackgroundColor3 = color,
		Size = UDim2.fromOffset(TOUCH and 44 or 30, TOUCH and 44 or 30),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 2, 0.5, 0),
		BorderSizePixel = 0,
	}, ctl)
	corner(swatch, 8)
	stroke(swatch, Color3.fromRGB(255, 255, 255), 1, 0.7)

	local panel = mk("Frame", {
		Name = "Picker",
		BackgroundColor3 = THEMES[win._theme].surface2,
		BackgroundTransparency = 0.05,
		Size = UDim2.new(1, 0, 0, 0),
		Visible = false,
		LayoutOrder = 2,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, block)
	corner(panel, 10)

	local element = { Value = color, Open = false }
	local rows = {}
	local dragging = nil
	local shown, hexBox

	local function fire(silent)
		swatch.BackgroundColor3 = element.Value
		shown.Text = "#" .. toHex(element.Value)
		hexBox.Text = "#" .. toHex(element.Value)
		storeFlag(win, cfg.Flag, element.Value)
		for _, ch in ipairs(rows) do
			ch.Fill.Size = UDim2.fromScale(ch.Get() / 255, 1)
		end
		if not silent and cfg.Callback then
			safe("colorpicker " .. tostring(cfg.Name), cfg.Callback, element.Value)
		end
	end

	shown = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(90, 18),
		Position = UDim2.fromOffset(12, 8),
		Font = FONT_MED,
		Text = "",
		TextColor3 = THEMES[win._theme].sub,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
	bind(win, shown, "TextColor3", "sub")

	local function channel(y, name, get, set)
		local r = mk("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -24, 0, 24),
			Position = UDim2.fromOffset(12, y),
		}, panel)
		mk("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(14, 24),
			Font = FONT_MED,
			Text = name,
			TextColor3 = THEMES[win._theme].sub,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, r)
		local track = mk("Frame", {
			BackgroundColor3 = THEMES[win._theme].track,
			Size = UDim2.new(1, -62, 0, 5),
			Position = UDim2.fromOffset(18, 9),
			BorderSizePixel = 0,
		}, r)
		corner(track, 3)
		local fill = mk("Frame", {
			BackgroundColor3 = THEMES[win._theme].accent,
			Size = UDim2.fromScale(1, 1),
			BorderSizePixel = 0,
		}, track)
		corner(fill, 3)
		local hit = mk("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 26),
			Position = UDim2.new(0, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
		}, track)
		local entry = { Fill = fill, Get = get }
		table.insert(rows, entry)

		local function fromX(x)
			local abs = track.AbsolutePosition.X
			local w = math.max(1, track.AbsoluteSize.X)
			local pct = clamp((x - abs) / w, 0, 1)
			set(pct)
			if not element.Value then
				return
			end
			element.Value = color
			fire(false)
		end
		hit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = fromX
				fromX(input.Position.X)
			end
		end)
		return r
	end

	channel(32, "R", function()
		return color.R * 255
	end, function(p)
		color = Color3.new(p, color.G, color.B)
	end)
	channel(60, "G", function()
		return color.G * 255
	end, function(p)
		color = Color3.new(color.R, p, color.B)
	end)
	channel(88, "B", function()
		return color.B * 255
	end, function(p)
		color = Color3.new(color.R, color.G, p)
	end)

	hexBox = mk("TextBox", {
		Name = "Hex",
		BackgroundColor3 = THEMES[win._theme].surface,
		BackgroundTransparency = 0.2,
		Size = UDim2.new(1, -24, 0, 28),
		Position = UDim2.fromOffset(12, 120),
		Font = FONT,
		Text = "#" .. toHex(color),
		PlaceholderText = "#2F7FF6",
		TextColor3 = THEMES[win._theme].text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
	}, panel)
	corner(hexBox, 8)
	pad(hexBox, 10, 0, 10, 0)
	bind(win, hexBox, "TextColor3", "text")

	hexBox.FocusLost:Connect(function()
		local s = hexBox.Text:gsub("%s", ""):gsub("#", "")
		if #s == 6 and tonumber(s, 16) then
			element.Value = hex(s)
			fire(false)
		else
			hexBox.Text = "#" .. toHex(element.Value)
		end
	end)

	table.insert(win._conns, UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			dragging(input.Position.X)
		end
	end))
	table.insert(win._conns, UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = nil
		end
	end))

	function element:Set(value, silent)
		if typeof(value) == "Color3" then
			self.Value = value
		elseif type(value) == "string" then
			self.Value = hex(value)
		end
		color = self.Value
		fire(silent == true)
	end

	local function setOpen(v)
		element.Open = v
		panel.Visible = v
		panel.Size = UDim2.new(1, 0, 0, v and 160 or 0)
	end
	swatch.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			setOpen(not element.Open)
		end
	end)
	table.insert(win._themeHooks, function()
		panel.BackgroundColor3 = THEMES[win._theme].surface2
		for _, ch in ipairs(rows) do
			pcall(function()
				ch.Fill.BackgroundColor3 = THEMES[win._theme].accent
			end)
		end
	end)

	setterFor(win, cfg.Flag, function(v, silent)
		element:Set(v, silent)
	end)
	fire(true)
	tab._elements[#tab._elements + 1] = element
	return element
end

--------------------------------------------------------------------------------
-- Tabs
--------------------------------------------------------------------------------

local function renderTabButton(win, tab)
	local button = tab._button
	if not button or not button.Parent then
		return
	end
	button:ClearAllChildren()
	local active = win._activeTab == tab
	local theme = THEMES[win._theme]
	local textColor = active and Color3.fromRGB(255, 255, 255) or theme.sub
	button.BackgroundColor3 = theme.accent
	button.BackgroundTransparency = active and 0 or 1

	local tabH = win._tabH or 34
	local label = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(tab._textW + 4, tabH),
		Position = UDim2.fromOffset(tab._iconW + 16, 0),
		Font = FONT_MED,
		Text = tab.Title,
		TextColor3 = textColor,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, button)

	if tab.Icon then
		tab._iconHolder = icon(button, tab.Icon, 14, textColor, UDim2.fromOffset(14, 0), Vector2.new(0, 0.5))
	end
	if active then
		local closeHit = mk("Frame", {
			Name = "CloseTab",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(24, tabH),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 0),
		}, button)
		local x = icon(closeHit, "x", 8, Color3.fromRGB(255, 255, 255), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		closeHit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				tab:Close()
			end
		end)
	end
end

local function makeTab(win, cfg)
	cfg = cfg or {}
	local theme = THEMES[win._theme]
	local tab = {
		Win = win,
		Title = tostring(cfg.Title or "Tab"),
		Icon = cfg.Icon,
		Tag = cfg.Tag,
		_items = {},
		_elements = {},
	}
	local size = TextService:GetTextSize(tab.Title, 12, FONT_MED, Vector2.new(500, 24))
	tab._textW = math.max(18, size.X + 2)
	tab._iconW = tab.Icon and 22 or 0

	local tabH = win._tabH or 34
	local button = mk("Frame", {
		Name = "Tab",
		BackgroundColor3 = theme.accent,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(24 + tab._textW + tab._iconW + 16, tabH),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		LayoutOrder = #win._tabs + 1,
	}, win._tabBar)
	corner(button, tabH / 2)
	tab._button = button
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			win:SelectTab(tab)
		end
	end)

	local page = mk("ScrollingFrame", {
		Name = "Page",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = theme.sub,
		ScrollBarImageTransparency = 0.5,
		BorderSizePixel = 0,
		Visible = false,
		ClipsDescendants = true,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, win._content)
	mk("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 12) }, page)
	local body = mk("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, page)
	mk("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 2),
	}, body)
	tab._page = page
	tab.Body = body
	page._tab = tab

	function tab:CreateSection(title)
		if type(title) == "table" then
			title = title.Title or title.Name
		end
		local block = mk("Frame", {
			Name = "Section",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 34),
		}, self.Body)
		local bar = mk("Frame", {
			BackgroundColor3 = THEMES[win._theme].accent,
			Size = UDim2.fromOffset(3, 12),
			Position = UDim2.fromOffset(12, 11),
			BorderSizePixel = 0,
		}, block)
		corner(bar, 2)
		bind(win, bar, "BackgroundColor3", "accent")
		mk("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -34, 0, 34),
			Position = UDim2.fromOffset(22, 0),
			Font = FONT_BOLD,
			Text = tostring(title or "Section"):upper(),
			TextColor3 = THEMES[win._theme].sub,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
