		{ name = "Rejoin", kind = "action", actionText = "Go", action = rejoin },
		{ name = "Server Hop", kind = "action", actionText = "Hop", action = serverHop },
		{ name = "Copy Job ID", kind = "action", actionText = "Copy", action = copyJobId },
	} },
	{ name = "Settings", rows = {
		{ name = "Script version", kind = "chip", value = function() return VERSION end },
		{ name = "Game build", kind = "chip", value = function() return "v" .. tostring(game.PlaceVersion) end },
		{ name = "Log (last 20 lines)", kind = "action", actionText = "Print", action = dumpLog },
		{ name = "Unload", kind = "action", actionText = "Unload", action = function() return true, "Unloaded" end, unload = true },
	} },
}
local CONTROL_WIDTH = { toggle = 46, slider = 150, stepper = 106, dropdown = 130, action = 88, chip = 88 }

-- Controls
local function toggleVisual(entry, holder)
	local glow = new("Frame", {
		BackgroundColor3 = H.accent, BackgroundTransparency = 0.8, BorderSizePixel = 0,
		Position = udim(-5, 4), Size = udim(56, 36), Visible = false,
	}, holder)
	corner(glow, 18)
	local trackFrame = new("Frame", {
		BackgroundColor3 = C.trackOff, BorderSizePixel = 0,
		Position = udim(0, 9), Size = udim(46, 26),
	}, holder)
	corner(trackFrame, 13)
	local innerShade = new("Frame", {
		BackgroundColor3 = C.black, BackgroundTransparency = 0.7, BorderSizePixel = 0,
		Position = udim(5, 23), Size = udim(36, 1),
	}, trackFrame)
	corner(innerShade, 1)
	local knob = new("Frame", {
		BackgroundColor3 = C.sub, BorderSizePixel = 0,
		Position = udim(4, 4), Size = udim(18, 18),
	}, trackFrame)
	corner(knob, 9)
	local knobRing = outline(knob, 0.75, 1, C.white)
	entry.track = trackFrame
	entry.set = function(on)
		entry.on = on and true or false
		glow.Visible = entry.on
		tween(trackFrame, 0.15, { BackgroundColor3 = entry.on and H.accent or C.trackOff })
		tween(knob, 0.15, {
			Position = udim(entry.on and 24 or 4, 4),
			BackgroundColor3 = entry.on and C.white or C.sub,
		})
	end
	addTint(function(color)
		glow.BackgroundColor3 = color
		if entry.on then trackFrame.BackgroundColor3 = color end
	end)
end

local SLIDER_RAIL = 104
local function sliderVisual(entry, holder, spec)
	local chip = new("Frame", { BackgroundColor3 = C.body, BorderSizePixel = 0, Position = udim(112, 12), Size = udim(38, 20) }, holder)
	corner(chip, 6)
	local valueLabel = label(chip, tostring(spec.default), UDim2.new(1, 0, 1, 0), udim(0, 0), C.text, 11)
	valueLabel.Font = Enum.Font.Code
	valueLabel.TextXAlignment = Enum.TextXAlignment.Center
	local hit = new("TextButton", {
		AutoButtonColor = false, Text = "", BackgroundTransparency = 1,
		BorderSizePixel = 0, Position = udim(0, 0), Size = udim(SLIDER_RAIL, 44),
	}, holder)
	local rail = new("Frame", {
		BackgroundColor3 = C.trackOff, BorderSizePixel = 0,
		Position = udim(0, 18), Size = udim(SLIDER_RAIL, 8),
	}, hit)
	corner(rail, 4)
	local fill = new("Frame", { BackgroundColor3 = H.accent, BorderSizePixel = 0, Size = udim(0, 8) }, rail)
	corner(fill, 4)
	local thumb = new("Frame", {
		BackgroundColor3 = C.white, BorderSizePixel = 0,
		Position = udim(0, -4), Size = udim(16, 16),
	}, rail)
	corner(thumb, 8)
	local thumbStroke = outline(thumb, 0, 2, H.accent)
	local function paint(value)
		local span = spec.max - spec.min
		local ratio = 0
		if span > 0 then ratio = clamp((value - spec.min) / span, 0, 1) end
		local x = math.floor(ratio * SLIDER_RAIL + 0.5)
		valueLabel.Text = tostring(math.floor(value + 0.5))
		fill.Size = udim(x, 8)
		thumb.Position = udim(clamp(x - 8, 0, SLIDER_RAIL - 16), -4)
	end
	local function applyValue(value)
		paint(value)
		entry.on = true
		if spec.apply then
			local ok, err = pcall(spec.apply, value)
			if not ok then fail(spec.name, err) end
		end
	end
	local function applyFrom(x)
		local railPos = rail.AbsolutePosition.X
		local railSize = rail.AbsoluteSize.X
		if railSize <= 0 then return end
		local ratio = clamp((x - railPos) / railSize, 0, 1)
		local raw = spec.min + (spec.max - spec.min) * ratio
		local stepped = spec.min + math.floor((raw - spec.min) / spec.step + 0.5) * spec.step
		applyValue(clamp(stepped, spec.min, spec.max))
	end
	local dragging = false
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			applyFrom(input.Position.X)
		end
	end)
	track(UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement then
			applyFrom(input.Position.X)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end))
	applyValue(spec.default)
	addTint(function(color)
		fill.BackgroundColor3 = color
		thumbStroke.Color = color
	end)
end

local function stepperVisual(entry, holder, spec)
	local minus = button(holder, udim(0, 6), udim(32, 32), C.body, 8)
	local minusText = label(minus, "-", UDim2.new(1, 0, 1, 0), udim(0, 0), C.text, 18)
	minusText.TextXAlignment = Enum.TextXAlignment.Center
	local valueLabel = label(holder, tostring(spec.default), udim(34, 0), udim(36, 44), C.text, 13)
	valueLabel.TextXAlignment = Enum.TextXAlignment.Center
	local plus = button(holder, udim(74, 6), udim(32, 32), C.body, 8)
	local plusText = label(plus, "+", UDim2.new(1, 0, 1, 0), udim(0, 0), C.text, 18)
	plusText.TextXAlignment = Enum.TextXAlignment.Center
	local value = spec.default
	local function change(direction)
		local nextValue = value + spec.step * direction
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