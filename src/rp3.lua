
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
