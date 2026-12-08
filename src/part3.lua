		Name = "Search",
		BackgroundColor3 = theme.surface,
		BackgroundTransparency = 0.25,
		Size = UDim2.new(1, -24, 0, searchH),
		Position = UDim2.fromOffset(12, 64),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, root)
	corner(searchBox, 10)
	bind(win, searchBox, "BackgroundColor3", "surface")
	local searchIcon = icon(searchBox, "search", 16, theme.sub, UDim2.fromOffset(11, 0), Vector2.new(0, 0.5))
	bindIcon(win, searchIcon, "sub")
	local searchInput = mk("TextBox", {
		Name = "Input",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -44, 1, 0),
		Position = UDim2.fromOffset(35, 0),
		Font = FONT,
		Text = "",
		PlaceholderText = "Search settings",
		PlaceholderColor3 = theme.sub,
		TextColor3 = theme.text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, searchBox)
	win._searchInput = searchInput
	bind(win, searchInput, "TextColor3", "text")
	searchInput:GetPropertyChangedSignal("Text"):Connect(function()
		win:_applySearch(searchInput.Text)
	end)

	local tabBar = mk("ScrollingFrame", {
		Name = "TabBar",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -24, 0, tabH + 4),
		Position = UDim2.fromOffset(12, tabY),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ClipsDescendants = true,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, root)
	mk("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, tabBar)

	local content = mk("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -24, 1, -(contentY + footerH + 24)),
		Position = UDim2.fromOffset(12, contentY),
		ClipsDescendants = true,
	}, root)
	win._content = content

	local footer = mk("Frame", {
		Name = "Footer",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -24, 0, footerH),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -12),
	}, root)
	win._footer = footer
	mk("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, footer)

	local saveBtn = makeButton(footer, {
		text = "Save config",
		icon = "save",
		primary = true,
		size = UDim2.fromOffset(TOUCH and 118 or 128, footerH),
		height = footerH,
		bg = theme.accent,
	})
	saveBtn.Frame.LayoutOrder = 1
	bind(win, saveBtn.Frame, "BackgroundColor3", "accent")
	saveBtn.Frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			win:SaveConfig(win._lastConfig or "default")
		end
	end)

	local loadBtn = makeButton(footer, {
		text = "Load",
		size = UDim2.fromOffset(TOUCH and 74 or 84, footerH),
		height = footerH,
		bg = theme.surface2,
	})
	loadBtn.Frame.LayoutOrder = 2
	bind(win, loadBtn.Frame, "BackgroundColor3", "surface2")
	loadBtn.Frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			win:LoadConfig(win._lastConfig or "default")
		end
	end)

	local hideBtn = makeButton(footer, {
		text = TOUCH and "Hide" or "Hide menu",
		bg = theme.surface2,
		size = UDim2.fromOffset(TOUCH and 100 or 112, footerH),
		height = footerH,
	})
	hideBtn.Frame.LayoutOrder = 3
	hideBtn.Frame.AnchorPoint = Vector2.new(1, 0)
	hideBtn.Frame.Position = UDim2.new(1, 0, 0, 0)
	bind(win, hideBtn.Frame, "BackgroundColor3", "surface2")
	hideBtn.Frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			win:SetVisible(false)
		end
	end)

	local fab = mk("Frame", {
		Name = "FloatingButton",
		BackgroundColor3 = theme.accent,
		Size = UDim2.fromOffset(46, 46),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 14),
		ZIndex = 60,
		BorderSizePixel = 0,
	}, gui)
	corner(fab, 23)
	win._fab = fab
	bind(win, fab, "BackgroundColor3", "accent")
	stroke(fab, Color3.fromRGB(0, 0, 0), 1, 0.7)
	mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Font = FONT_BOLD,
		Text = "Δ",
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextSize = 22,
		ZIndex = 61,
	}, fab)
	fab.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			win:SetVisible(not win._visible)
		end
	end)

	local function fit()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local wantW = options.Width or BASE_W
		local wantH = options.Height or BASE_H
		if TOUCH or vp.X < 700 then
			local desired = math.clamp(math.min(vp.X / 720, vp.Y / 520), 0.7, 1)
			win._scaleObj.Scale = math.min(win._scale, desired)
			local s = math.max(win._scaleObj.Scale, 0.01)
			wantW = math.min(wantW, (vp.X - 14) / s)
			wantH = math.min(wantH, (vp.Y - 96) / s)
		else
			win._scaleObj.Scale = win._scale
		end
		local collapsed = win._collapsed == true
		root.Size = UDim2.fromOffset(wantW, collapsed and 60 or wantH)
		holder.Size = UDim2.fromOffset(wantW + 18, (collapsed and 60 or wantH) + 18)
		tabBar.Visible = not collapsed
		searchBox.Visible = not collapsed
		content.Visible = not collapsed
		footer.Visible = not collapsed
		if TOUCH then
			fab.AnchorPoint = Vector2.new(0, 1)
			fab.Position = UDim2.new(0, 14, 1, -14)
		else
			fab.Position = UDim2.new(1, -14, 0, collapsed and 78 or 14)
		end
		local scaleNow = win._scaleObj.Scale
		local szX = (wantW + 18) * scaleNow
		local szY = ((collapsed and 60 or wantH) + 18) * scaleNow
		if not win._placed then
			win._placed = true
			moveTo((vp.X - szX) / 2, math.max(48, (vp.Y - szY) / 2 - 8))
		else
			moveTo(holder.Position.X.Offset, holder.Position.Y.Offset)
		end
	end
	win._fit = fit
	pcall(fit)

	local cam = workspace.CurrentCamera
	if cam then
		table.insert(win._conns, cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			pcall(fit)
		end))
	end

	local frames, accum = 0, 0
	table.insert(win._conns, RunService.Heartbeat:Connect(function(dt)
		frames = frames + 1
		accum = accum + dt
		if accum >= 0.5 then
			local fps = round(frames / accum)
			win._fps = fps
			pcall(function()
				fpsLabel.Text = string.format("%d FPS", fps)
			end)
			frames, accum = 0, 0
		end
	end))

	local stats = nil
	pcall(function()
		stats = game:GetService("Stats")
	end)
	task.spawn(function()
		while not win._destroyed do
			local ping = nil
			if stats then
				pcall(function()
					local item = stats.Network.ServerStatsItem["Data Ping"]
					if item then
						ping = item:GetValue()
					end
				end)
			end
			if ping then
				win._ping = ping
				pcall(function()
					pingLabel.Text = string.format("%d ms", round(ping))
				end)
			end
			task.wait(0.5)
		end
	end)

	table.insert(win._conns, UIS.InputBegan:Connect(function(input, busy)
		if busy or win._capturing then
			return
		end
		if win._toggleKey and input.KeyCode == win._toggleKey then
			win:SetVisible(not win._visible)
		end
	end))

	win._pillRow = pillRow
	win._tabBar = tabBar
	win._searchBox = searchBox
	return win
end

--------------------------------------------------------------------------------
-- Rows and element blocks
--------------------------------------------------------------------------------

local function addBlock(tab, height, searchText)
	local block = mk("Frame", {
		Name = "Block",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, height or 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BorderSizePixel = 0,
	}, tab.Body)
	mk("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 0),
	}, block)
	table.insert(tab._items, { kind = "row", block = block, text = (searchText or ""):lower() })
	return block
end

local function addRow(tab, title, desc, ctlWidth, height)
	local win = tab.Win
	local h = height or ROW_H
	local block = addBlock(tab, 0, (title or "") .. " " .. (desc or ""))
	local row = mk("Frame", {
		Name = "Row",
		BackgroundColor3 = THEMES[win._theme].surface2,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, h),
		LayoutOrder = 1,
		BorderSizePixel = 0,
	}, block)
	corner(row, 8)

	local titleLabel = mk("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -(ctlWidth or 0) - 36, 0, desc and 18 or h),
		Position = UDim2.fromOffset(12, desc and 9 or 0),
		Font = FONT_BOLD,
		Text = tostring(title or ""),
		TextColor3 = THEMES[win._theme].text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)
	bind(win, titleLabel, "TextColor3", "text")

	local descLabel = nil
	if desc and desc ~= "" then
		descLabel = mk("TextLabel", {
			Name = "Desc",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -(ctlWidth or 0) - 36, 0, 15),
			Position = UDim2.fromOffset(12, 27),
			Font = FONT,
			Text = tostring(desc),
			TextColor3 = THEMES[win._theme].sub,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, row)
		bind(win, descLabel, "TextColor3", "sub")
	end

	local ctl = mk("Frame", {
		Name = "Control",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, ctlWidth or 0, 0, h),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
	}, row)

	local line = mk("Frame", {
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.93,
		Size = UDim2.new(1, -24, 0, 1),
		Position = UDim2.fromOffset(12, h - 1),
		BorderSizePixel = 0,
	}, row)

	if MOUSE then
		row.MouseEnter:Connect(function()
			row.BackgroundTransparency = 0.9
		end)
		row.MouseLeave:Connect(function()
			row.BackgroundTransparency = 1
		end)
	end

	return row, ctl, titleLabel, descLabel, block, line
end

local function storeFlag(win, flag, value)
	if not flag then
		return
	end
	win._flags[flag] = value
end

local function setterFor(win, flag, fn)
	if not flag then
		return
	end
	win._setters[flag] = fn
end

local function applyFlag(win, flag, value, silent)
	if not flag then
		return
	end
	win._flags[flag] = value
	local setter = win._setters[flag]
	if setter then
		safe("set flag " .. tostring(flag), setter, value, silent == true)
	end
end

--------------------------------------------------------------------------------
-- Toggle
--------------------------------------------------------------------------------

local function createToggle(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local flag = cfg.Flag
	local state = cfg.Default and true or false
	local trackW = TOUCH and 48 or 44
	local trackH = TOUCH and 28 or 24

	local row, ctl = addRow(tab, cfg.Name or "Toggle", cfg.Desc, trackW + 4)
	local track = mk("Frame", {
		Name = "Track",
		BackgroundColor3 = THEMES[win._theme].track,
		Size = UDim2.fromOffset(trackW, trackH),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, ctl)
	corner(track, trackH / 2)
	local thumb = mk("Frame", {
		Name = "Thumb",
		BackgroundColor3 = Color3.fromRGB(235, 238, 242),
		Size = UDim2.fromOffset(trackH - 8, trackH - 8),
		Position = UDim2.fromOffset(4, 4),
		BorderSizePixel = 0,
	}, track)
	corner(thumb, (trackH - 8) / 2)

	local element = { Value = state }

	local function render(animate)
		local theme = THEMES[win._theme]
		local on = element.Value
		local target = on and (trackW - trackH + 4) or 4
		if animate then
			TweenService:Create(thumb, TweenInfo.new(0.16, Enum.EasingStyle.Quad), {
				Position = UDim2.fromOffset(target, 4),
			}):Play()
			TweenService:Create(track, TweenInfo.new(0.16), {
				BackgroundColor3 = on and theme.accent or theme.track,
			}):Play()
		else
			thumb.Position = UDim2.fromOffset(target, 4)
			track.BackgroundColor3 = on and theme.accent or theme.track
		end
		thumb.BackgroundColor3 = on and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(235, 238, 242)
	end

	function element:Set(value, silent)
		self.Value = value and true or false
		render(true)
		storeFlag(win, flag, self.Value)
		if not silent and cfg.Callback then
			safe("toggle " .. tostring(cfg.Name), cfg.Callback, self.Value)
		end
	end

	local function flip()
		element:Set(not element.Value, false)
	end
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			flip()
		end
	end)
	row.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			flip()
		end
	end)
	table.insert(win._themeHooks, function()
		render(false)
	end)

	setterFor(win, flag, function(v, silent)
		element.Value = v and true or false
		render(true)
		if not silent and cfg.Callback then
			safe("toggle " .. tostring(cfg.Name), cfg.Callback, element.Value)
		end
	end)
	element:Set(state, true)
	if cfg.Callback and state then
		storeFlag(win, flag, state)
	end
	tab._elements[#tab._elements + 1] = element
	return element
end

--------------------------------------------------------------------------------
-- Slider
--------------------------------------------------------------------------------
