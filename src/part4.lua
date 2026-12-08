
local function createSlider(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local flag = cfg.Flag
	local minV = tonumber(cfg.Min) or 0
	local maxV = tonumber(cfg.Max) or 100
	local decimals = cfg.Decimals or (maxV - minV <= 10 and 1 or 0)
	local value = clamp(tonumber(cfg.Default) or minV, minV, maxV)

	local row, ctl = addRow(tab, cfg.Name or "Slider", cfg.Desc, 70, 74)
	local valueLabel = mk("TextLabel", {
		Name = "Value",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(58, 20),
		Position = UDim2.fromOffset(8, 7),
		Font = FONT_MED,
		Text = "",
		TextColor3 = THEMES[win._theme].accent,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, ctl)
	bind(win, valueLabel, "TextColor3", "accent")

	local track = mk("Frame", {
		Name = "Track",
		BackgroundColor3 = THEMES[win._theme].track,
		Size = UDim2.new(1, -24, 0, 6),
		Position = UDim2.fromOffset(12, 52),
		BorderSizePixel = 0,
		ClipsDescendants = false,
	}, row)
	corner(track, 3)
	local fill = mk("Frame", {
		BackgroundColor3 = THEMES[win._theme].accent,
		Size = UDim2.new(0, 0, 1, 0),
		BorderSizePixel = 0,
	}, track)
	corner(fill, 3)
	local knob = mk("Frame", {
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		Size = UDim2.fromOffset(16, 16),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		BorderSizePixel = 0,
	}, track)
	corner(knob, 8)
	local hit = mk("Frame", {
		Name = "HitArea",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, TOUCH and 30 or 22),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
	}, track)

	local element = { Value = value }
	local function fmt(v)
		if decimals <= 0 then
			return tostring(round(v))
		end
		return string.format("%." .. decimals .. "f", v)
	end
	local function render()
		local pct = (maxV == minV) and 0 or (element.Value - minV) / (maxV - minV)
		fill.Size = UDim2.fromScale(pct, 1)
		knob.Position = UDim2.new(pct, 0, 0.5, 0)
		valueLabel.Text = fmt(element.Value)
	end
	function element:Set(v, silent)
		v = clamp(tonumber(v) or minV, minV, maxV)
		self.Value = v
		render()
		storeFlag(win, flag, v)
		if not silent and cfg.Callback then
			safe("slider " .. tostring(cfg.Name), cfg.Callback, v)
		end
	end

	local dragging = false
	local function fromInput(px)
		local abs = track.AbsolutePosition.X
		local w = math.max(1, track.AbsoluteSize.X)
		local pct = clamp((px - abs) / w, 0, 1)
		local raw = minV + pct * (maxV - minV)
		local step = cfg.Step
		if step and step > 0 then
			raw = math.floor(raw / step + 0.5) * step
		end
		element:Set(raw, false)
	end

	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromInput(input.Position.X)
		end
	end)
	row.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromInput(input.Position.X)
		end
	end)
	table.insert(win._conns, UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			fromInput(input.Position.X)
		end
	end))
	table.insert(win._conns, UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
	table.insert(win._themeHooks, render)

	setterFor(win, flag, function(v, silent)
		element.Value = clamp(tonumber(v) or minV, minV, maxV)
		render()
		if not silent and cfg.Callback then
			safe("slider " .. tostring(cfg.Name), cfg.Callback, element.Value)
		end
	end)
	render()
	storeFlag(win, flag, value)
	tab._elements[#tab._elements + 1] = element
	if cfg.Callback and cfg.ApplyDefault then
		safe("slider default", cfg.Callback, value)
	end
	return element
end

--------------------------------------------------------------------------------
-- Dropdown
--------------------------------------------------------------------------------

local function createDropdown(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local values = {}
	for _, v in ipairs(cfg.Values or {}) do
		table.insert(values, tostring(v))
	end
	local selected = cfg.Default
	if selected == nil then
		selected = values[1] or ""
	end
	selected = tostring(selected)
	local ctlW = TOUCH and 150 or 158
	local row, ctl, _, _, block = addRow(tab, cfg.Name or "Dropdown", cfg.Desc, ctlW + 4)

	local button = mk("Frame", {
		Name = "DropdownButton",
		BackgroundColor3 = THEMES[win._theme].surface2,
		BackgroundTransparency = 0.1,
		Size = UDim2.new(1, 0, 0, TOUCH and 44 or 30),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, ctl)
	corner(button, 8)
	local label = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -34, 1, 0),
		Position = UDim2.fromOffset(10, 0),
		Font = FONT_MED,
		Text = selected,
		TextColor3 = THEMES[win._theme].text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, button)
	bind(win, label, "TextColor3", "text")
	local chev = icon(button, "chevrondown", 12, THEMES[win._theme].sub, UDim2.new(1, -18, 0.5, 0), Vector2.new(0.5, 0.5))
	bindIcon(win, chev, "sub")

	local panel = mk("ScrollingFrame", {
		Name = "Options",
		BackgroundColor3 = THEMES[win._theme].surface2,
		BackgroundTransparency = 0.05,
		Size = UDim2.new(1, 0, 0, 0),
		Visible = false,
		LayoutOrder = 2,
		CanvasSize = UDim2.new(0, 0, 0, #values * 34 + 8),
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = THEMES[win._theme].sub,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, block)
	corner(panel, 10)
	pad(panel, 6, 4, 6, 4)
	mk("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 2),
	}, panel)

	local element = { Value = selected }
	local optionButtons = {}

	local function close()
		panel.Visible = false
		element.Open = false
	end
	local function refresh()
		for value, opt in pairs(optionButtons) do
			local isSel = value == element.Value
			opt.Label.TextColor3 = isSel and THEMES[win._theme].accent or THEMES[win._theme].sub
			opt.Frame.BackgroundTransparency = isSel and 0.85 or 1
		end
		label.Text = element.Value
	end
	local function open()
		for _, other in ipairs(win._openDropdowns) do
			if other ~= element then
				pcall(other.Close)
			end
		end
		panel.Size = UDim2.new(1, 0, 0, math.min(#values * 36 + 8, 190))
		panel.Visible = true
		element.Open = true
		local found = false
		for _, other in ipairs(win._openDropdowns) do
			if other == element then
				found = true
			end
		end
		if not found then
			table.insert(win._openDropdowns, element)
		end
	end

	for i, value in ipairs(values) do
		local opt = mk("Frame", {
			BackgroundColor3 = THEMES[win._theme].surface2,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 34),
			LayoutOrder = i,
			BorderSizePixel = 0,
		}, panel)
		corner(opt, 6)
		local optLabel = mk("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -16, 1, 0),
			Position = UDim2.fromOffset(8, 0),
			Font = FONT,
			Text = value,
			TextColor3 = THEMES[win._theme].sub,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, opt)
		optionButtons[value] = { Frame = opt, Label = optLabel }
		opt.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				element:Set(value, false)
				close()
			end
		end)
		if MOUSE then
			opt.MouseEnter:Connect(function()
				if element.Value ~= value then
					opt.BackgroundTransparency = 0.9
				end
			end)
			opt.MouseLeave:Connect(function()
				if element.Value ~= value then
					opt.BackgroundTransparency = 1
				end
			end)
		end
	end

	function element:Set(value, silent)
		value = tostring(value)
		self.Value = value
		refresh()
		storeFlag(win, cfg.Flag, value)
		if not silent and cfg.Callback then
			safe("dropdown " .. tostring(cfg.Name), cfg.Callback, value)
		end
	end
	element.Close = close
	element.Open = false
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			if element.Open then
				close()
			else
				open()
			end
		end
	end)
	table.insert(win._themeHooks, function()
		panel.BackgroundColor3 = THEMES[win._theme].surface2
		button.BackgroundColor3 = THEMES[win._theme].surface2
		refresh()
	end)

	setterFor(win, cfg.Flag, function(v, silent)
		element:Set(v, silent)
	end)
	refresh()
	storeFlag(win, cfg.Flag, selected)
	tab._elements[#tab._elements + 1] = element
	return element
end

--------------------------------------------------------------------------------
-- Keybind
--------------------------------------------------------------------------------

local function keyName(key)
	if key == nil then
		return "None"
	end
	if typeof(key) == "EnumItem" then
		return key.Name
	end
	return tostring(key)
end

local function createKeybind(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local key = cfg.Default
	local row, ctl = addRow(tab, cfg.Name or "Keybind", cfg.Desc, TOUCH and 124 or 112)
	local btn = mk("Frame", {
		Name = "KeyButton",
		BackgroundColor3 = THEMES[win._theme].surface2,
		BackgroundTransparency = 0.1,
		Size = UDim2.new(1, 0, 0, TOUCH and 44 or 30),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, ctl)
	corner(btn, 8)
	local label = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Font = FONT_MED,
		Text = keyName(key),
		TextColor3 = THEMES[win._theme].text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, btn)
	bind(win, label, "TextColor3", "text")

	local element = { Value = key, Listening = false }
	local function render()
		if element.Listening then
			label.Text = "Press a key"
			btn.BackgroundColor3 = THEMES[win._theme].accent
			label.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			label.Text = keyName(element.Value)
			btn.BackgroundColor3 = THEMES[win._theme].surface2
			label.TextColor3 = THEMES[win._theme].text
		end
	end

	function element:Set(newKey, silent)
		self.Value = newKey
		render()
		storeFlag(win, cfg.Flag, newKey)
		if not silent and cfg.Callback then
			safe("keybind " .. tostring(cfg.Name), cfg.Callback, newKey)
		end
	end

	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			element.Listening = true
			win._capturing = true
			render()
		end
	end)
	table.insert(win._conns, UIS.InputBegan:Connect(function(input, busy)
		if not element.Listening or busy then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard then
			element.Listening = false
			win._capturing = false
			if input.KeyCode == Enum.KeyCode.Escape then
				render()
				return
			end
			element:Set(input.KeyCode, false)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			element.Listening = false
			win._capturing = false
			element:Set(input.UserInputType, false)
		end
	end))
	table.insert(win._conns, UIS.InputBegan:Connect(function(input, busy)
		if busy or element.Listening or win._capturing then
			return
		end
		if element.Value == nil then
			return
		end
		if (element.Value == input.KeyCode and input.KeyCode ~= Enum.KeyCode.Unknown)
			or element.Value == input.UserInputType then
			if cfg.OnPressed then
				safe("keybind press " .. tostring(cfg.Name), cfg.OnPressed)
			end
		end
	end))
	table.insert(win._themeHooks, render)
	table.insert(win._keybinds, {
		Name = cfg.Name or "Keybind",
		Get = function()
			return element.Value
		end,
	})

	setterFor(win, cfg.Flag, function(v, silent)
		element.Value = v
		render()
		if not silent and cfg.Callback then
			safe("keybind " .. tostring(cfg.Name), cfg.Callback, v)
		end
	end)
	render()
	storeFlag(win, cfg.Flag, key)
	tab._elements[#tab._elements + 1] = element
	return element
end

--------------------------------------------------------------------------------
-- Textbox
--------------------------------------------------------------------------------

local function createTextbox(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local ctlW = TOUCH and 150 or 160
	local row, ctl = addRow(tab, cfg.Name or "Input", cfg.Desc, ctlW + 4)
	local box = mk("TextBox", {
		Name = "Input",
		BackgroundColor3 = THEMES[win._theme].surface2,
		BackgroundTransparency = 0.1,
		Size = UDim2.new(1, 0, 0, TOUCH and 38 or 32),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Font = FONT,
		Text = tostring(cfg.Default or ""),
		PlaceholderText = tostring(cfg.Placeholder or "Type here"),
		PlaceholderColor3 = THEMES[win._theme].sub,
		TextColor3 = THEMES[win._theme].text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
	}, ctl)
