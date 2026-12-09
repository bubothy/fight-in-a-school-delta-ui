		if nextValue > spec.max then nextValue = spec.min end
		if nextValue < spec.min then nextValue = spec.max end
		value = nextValue
		valueLabel.Text = tostring(math.floor(value + 0.5))
		local ok, err = pcall(spec.apply, value)
		if not ok then fail(spec.name, err) end
	end
	minus.Activated:Connect(function() change(-1) end)
	plus.Activated:Connect(function() change(1) end)
	entry.set = function() valueLabel.Text = tostring(math.floor(value + 0.5)) end
	local ok, err = pcall(spec.apply, value)
	if not ok then fail(spec.name, err) end
end

local function dropdownVisual(entry, holder, spec)
	local values = spec.values()
	local index = 1
	local pick = button(holder, udim(0, 5), udim(130, 34), C.body, 10)
	local text = label(pick, "", UDim2.new(1, -32, 1, 0), udim(10, 0), C.text, 12)
	drawIcon(pick, "chevron", 10, C.sub).Position = udim(108, 12)
	local function refresh()
		values = spec.values()
		index = clamp(index, 1, #values)
		text.Text = tostring(values[index])
	end
	pick.Activated:Connect(function()
		index = index % #values + 1
		refresh()
		if spec.onPick then
			local ok, err = pcall(spec.onPick, index, values[index])
			if not ok then fail(spec.name, err) end
		end
	end)
	refresh()
	entry.set = function() refresh() end
end

local function actionVisual(entry, holder, spec)
	local action = button(holder, udim(0, 5), udim(CONTROL_WIDTH.action, 34), H.accent, 10)
	local text = label(action, spec.actionText or "Go", UDim2.new(1, 0, 1, 0), udim(0, 0), C.text, 14)
	text.TextXAlignment = Enum.TextXAlignment.Center
	text.Font = Enum.Font.GothamBold
	action.Activated:Connect(function()
		local ok, result, message = pcall(spec.action)
		if not ok then
			fail(spec.name, result)
			toast(spec.name .. ": " .. tostring(result))
			return
		end
		if result == false then
			toast(spec.name .. ": " .. tostring(message or "failed"))
		else
			toast(message or (spec.name .. ": done"))
		end
		if spec.unload then H.destroy() end
	end)
	entry.set = function() end
	addTint(function(color) action.BackgroundColor3 = color end)
end

local function chipVisual(entry, holder, spec)
	local chip = new("Frame", { BackgroundColor3 = C.body, BorderSizePixel = 0, Position = udim(0, 7), Size = udim(88, 30) }, holder)
	corner(chip, 8)
	local text = label(chip, spec.value(), UDim2.new(1, 0, 1, 0), udim(0, 0), C.text, 12)
	text.TextXAlignment = Enum.TextXAlignment.Center
	entry.set = function() text.Text = spec.value() end
end

local CONTROL_BUILDERS = {
	toggle = toggleVisual, slider = sliderVisual, stepper = stepperVisual,
	dropdown = dropdownVisual, action = actionVisual, chip = chipVisual,
}

local function addRow(card, y, spec, tabName, last)
	local kind = spec.kind
	local width = CONTROL_WIDTH[kind] or 88
	local row = new("TextButton", {
		AutoButtonColor = false, Text = "", BackgroundColor3 = C.hover,
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = udim(8, y), Size = UDim2.new(1, -16, 0, ROW_H),
	}, card)
	corner(row, 8)
	base[row] = 1
	local hasSub = kind == "slider"
	local nameLabel = label(row, spec.name, UDim2.new(1, -(width + 52), 0, hasSub and 20 or ROW_H), udim(14, hasSub and 10 or 0), C.text, 14)
	if hasSub then
		label(row, "Range " .. tostring(spec.min) .. " to " .. tostring(spec.max), UDim2.new(1, -(width + 52), 0, 14), udim(14, 30), C.sub, 11)
	end
	local holder = new("Frame", {
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = UDim2.new(1, -(width + 12), 0, 6), Size = udim(width, 44),
	}, row)
	if not last then
		new("Frame", {
			BackgroundColor3 = C.white, BackgroundTransparency = 0.95, BorderSizePixel = 0,
			Position = udim(14, ROW_H - 1), Size = UDim2.new(1, -28, 0, 1),
		}, row)
	end
	local entry = { name = spec.name, tab = tabName, kind = kind, frame = row, on = false }
	row.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			row.BackgroundTransparency = 0
		end
	end)
	row.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			tween(row, 0.15, { BackgroundTransparency = 1 })
		end
	end)
	if kind == "toggle" then
		toggleVisual(entry, holder)
		row.Activated:Connect(function()
			flash(row)
			if not entry.on then
				local ok, result, message = pcall(spec.setter, true)
				if not ok then
					fail(spec.name, result)
					toast(spec.name .. ": " .. tostring(result))
				elseif result == false then
					fail(spec.name, message or "failed")
					toast(spec.name .. ": " .. tostring(message or "failed"))
				else
					entry.set(true)
					toast(spec.name .. " on")
				end
			else
				local ok, err = pcall(spec.setter, false)
				if not ok then fail(spec.name, err) end
				entry.set(false)
				toast(spec.name .. " off")
			end
		end)
		if spec.default then
			local ok, result, message = pcall(spec.setter, true)
			if ok and result ~= false then
				entry.set(true)
			else
				fail(spec.name, message or result or "failed")
			end
		end
	else
		CONTROL_BUILDERS[kind](entry, holder, spec)
	end
	H.rows[#H.rows + 1] = entry
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	return entry
end

-- Tabs
local function applyFilter(text)
	local query = string.lower(text or "")
	H.search = query
	for _, tab in ipairs(H.tabs) do
		local matched = 0
		for _, card in ipairs(tab.cards) do
			local shown = 0
			for _, entry in ipairs(card.rows) do
				local match = query == "" or string.find(string.lower(entry.name), query, 1, true) ~= nil
				entry.frame.Visible = match
				if match then shown = shown + 1 end
			end
			card.shown = shown
			matched = matched + shown
		end
		local active = tab.index == H.active
		for cardIndex, card in ipairs(tab.cards) do
			if query == "" then
				card.frame.Visible = active
			elseif matched == 0 then
				card.frame.Visible = active and cardIndex == 1
			else
				card.frame.Visible = active and (card.shown or 0) > 0
			end
		end
		if tab.empty then
			tab.empty.Visible = query ~= "" and matched == 0 and active
		end
	end
end

local function selectTab(index)
	local tab = H.tabs[index]
	if not tab then return end
	H.active = index
	H.accent = tab.accent or H.accent
	for i, item in ipairs(H.tabs) do
		local active = i == index
		item.bar.Visible = active
		item.washTop.Visible = active
		item.washBottom.Visible = active
		item.iconPaint(active and C.white or C.sub)
		item.text.TextColor3 = active and C.white or C.sub
		for _, card in ipairs(item.cards) do card.frame.Visible = active end
	end
	for _, tint in ipairs(H.tints) do pcall(tint, H.accent) end
	for _, item in ipairs(H.tabs) do
		for _, card in ipairs(item.cards) do card.border.Color = H.accent end
	end
	H.canvas = tab.canvas[H.twoColumns and 2 or 1]
	if H.body then
		H.body.CanvasSize = udim(0, H.canvas)
		H.body.CanvasPosition = Vector2.new(0, 0)
	end
	H.activeTab = tab
	if H.searchBox then applyFilter(H.searchBox.Text) end
end

local function applyMode(twoColumns)