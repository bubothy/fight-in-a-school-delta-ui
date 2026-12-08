
pcall(function()
	rnd(homeBtn, 999)
	rnd(fab, 999)
end)

local AC = PAL.blue
local DW, DH = 1280, 591
local SC, OFFX, OFFY = 1, 0, 0
local TABH, TABW = 54, 187
local LH = 19
local GUTW = 46
local function d(n)
	return math.floor(n * SC + 0.5)
end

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
	for _ in t:gmatch("\n") do n = n + 1 end
	return n
end
local function refresh()
	local n = math.max(1, math.min(countLines(box.Text or ""), 2000))
	gutter.Text = nums(n)
	box.Size = UDim2.new(1, -(GUTW + 12), 0, n * LH + 8)
end

R._tabs = { { name = "New tab", text = "" } }
R._active = 1
R._conns = {}
local function save()
	local t = R._tabs[R._active]
	if t then t.text = box.Text end
end
local function st(msg, bad)
	status.Text = tostring(msg)
	status.TextColor3 = bad and PAL.btn and rgb(240, 82, 82) or PAL.dim
end
local function rebuild()
	for _, c in ipairs(strip:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	for i, t in ipairs(R._tabs) do
		local active = i == R._active
		local xw = math.max(d(22), 22)
		local tw = math.max(d(120), d(70 + #t.name * 7 + (active and 30 or 0)))
		local f = mk("Frame", {
			Name = "Tab" .. i, BackgroundColor3 = active and AC or PAL.btn,
			BackgroundTransparency = active and 0 or 0.15,
			Size = UDim2.fromOffset(tw, TABH), BorderSizePixel = 0, LayoutOrder = i, ClipsDescendants = true,
		}, strip)
		rnd(f, 999)
		local ih = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(d(26), TABH) }, f)
		glyph(ih, "file", 18, active and PAL.white or PAL.dim)
		mk("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.new(1, -(d(30) + (active and xw or 0)), 1, 0),
			Position = UDim2.fromOffset(d(26), 0), Font = FONT, Text = t.name,
			TextColor3 = active and PAL.white or PAL.text, TextSize = math.max(11, d(16)),
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		}, f)
		f.InputBegan:Connect(function(inp)
			if touch(inp) then pcall(function() R._select(i) end) end
		end)
		if active then
			local xb = mk("Frame", { Name = "CloseTab", BackgroundTransparency = 1, Size = UDim2.fromOffset(xw, TABH), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -d(6), 0.5, 0) }, f)
			glyph(xb, "x", 11, PAL.white)
			xb.InputBegan:Connect(function(inp)
				if touch(inp) then pcall(function() R._close(i) end) end
			end)
		end
	end
end

R._select = function(i)
	save()
	R._active = math.clamp(i, 1, #R._tabs)
	box.Text = R._tabs[R._active].text or ""
	refresh()
	rebuild()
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
	st("Tab closed.", false)
end

local function clearPanel()
	for _, c in ipairs(panel:GetChildren()) do
		if not c:IsA("UIListLayout") then c:Destroy() end
	end
end
local function h1(s)
	return mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Font = FB, Text = s, TextColor3 = PAL.text, TextSize = math.max(13, d(16)), TextXAlignment = Enum.TextXAlignment.Left }, panel)
end
local function para(s, col)
	return mk("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Font = FONT,
		Text = s, TextColor3 = col or PAL.dim, TextSize = math.max(11, d(13)), TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
end
local function row(title, sub)
	local r = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46) }, panel)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Font = FONT, Text = title, TextColor3 = PAL.text, TextSize = math.max(11, d(13)) }, r)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 22), Font = FONT, Text = sub, TextColor3 = PAL.dim, TextSize = math.max(10, d(11)) }, r)
	return r
end
local function switchRow(title, sub, get, flip)
	local r = mk("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52) }, panel)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -60, 0, 22), Font = FONT, Text = title, TextColor3 = PAL.text, TextSize = math.max(11, d(13)) }, r)
	mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -60, 0, 18), Position = UDim2.fromOffset(0, 22), Font = FONT, Text = sub, TextColor3 = PAL.dim, TextSize = math.max(10, d(11)) }, r)
	local sw = mk("Frame", { Name = "Switch", BackgroundColor3 = PAL.btn, BackgroundTransparency = 0.05, Size = UDim2.fromOffset(48, 28), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0), BorderSizePixel = 0 }, r)
	rnd(sw, 14)
	local kn = mk("Frame", { BackgroundColor3 = PAL.white, Size = UDim2.fromOffset(22, 22), BorderSizePixel = 0 }, sw)
	rnd(kn, 11)
	local function render()
		local on = get()
		sw.BackgroundColor3 = on and AC or PAL.btn
		kn.Position = UDim2.fromOffset(on and 23 or 3, 3)
	end
	render()
	local function hit(inp)
		if touch(inp) then
			pcall(flip)
			render()
		end
	end
	r.InputBegan:Connect(hit)
	sw.InputBegan:Connect(hit)
	kn.InputBegan:Connect(hit)
end

local BUILDERS = {}
BUILDERS.home = function()
	h1("Delta")
	para("Version 2.748.1527, released 1 December 2026.")
	para("Copy of the Delta window: tabbed editor, console, clipboard buttons and settings. It runs no game code.")
	para("RightShift, the top X, or the rail chevron collapses the window to the round button.")
end
BUILDERS.console = function()
	h1("Console")
	if #R._logs == 0 then para("Nothing yet. Press Execute to run the code.") end
	for i = #R._logs, math.max(1, #R._logs - 40), -1 do
		local e = R._logs[i]
		para(e.text, e.bad and rgb(240, 82, 82) or PAL.dim)
	end
end
BUILDERS.gamepad = function()
	h1("Gamepad")
	para("Placeholder list. No controller is connected in this build.")
	row("Wireless controller 1", "Not connected")
	row("Wireless controller 2", "Not connected")
	row("Deadzone", "0.12")
end
BUILDERS.cloud = function()
	h1("Cloud")
	para("Placeholder list. No scripts are saved to the cloud in this build.")
	row("Saved scripts", "0 files")
	row("Last sync", "Never")
	row("Account", LP and LP.Name or "Local")
end
BUILDERS.gear = function()
	h1("Settings")
	switchRow("Theme", "Blue accent or violet accent", function()
		return AC == rgb(139, 92, 246)
	end, function()
		AC = (AC == rgb(139, 92, 246)) and PAL.blue or rgb(139, 92, 246)
		homeBtn.BackgroundColor3 = AC
		fab.BackgroundColor3 = AC
		for _, b in pairs(navIcons) do b.hl.BackgroundColor3 = AC end
		rebuild()
		st("Theme changed.", false)
	end)
	switchRow("UI scale", "Full size or 90 percent", function()
		return R._scale == 1
	end, function()
		R._scale = (R._scale == 1) and 0.9 or 1
		layout()
		st("UI scale set to " .. tostring(R._scale), false)
	end)
end

local function highlight()
	for k, b in pairs(navIcons) do
		b.hl.BackgroundTransparency = (R._panel == k) and 0 or 1
	end
end
R._showPanel = function(name)
	if R._panel == name then
		R._panel = nil
		panel.Visible = false
		code.Visible = true
		highlight()
		return
	end
	R._panel = name
	clearPanel()
	local b = BUILDERS[name]
	if b then pcall(b) end
	panel.Visible = true
	code.Visible = false
	highlight()
end

local function clipboard()
	if type(getclipboard) ~= "function" then return nil, "This executor has no getclipboard." end
	local ok, v = pcall(getclipboard)
	if not ok or type(v) ~= "string" or v == "" then return nil, "The clipboard is empty or blocked." end
	return v
end
R._run = function(src, label)
	local ok, err = pcall(function()
		local loader = loadstring or load
		if type(loader) ~= "function" then error("This executor has no loadstring.") end
		local fn, e = loader(src)
		if not fn then error(e or "Syntax error") end
		return fn()
	end)
	local bad = not ok
	local msg = bad and ("Error: " .. tostring(err)) or ((label or "Code") .. " finished with no error.")
	table.insert(R._logs, { text = msg, bad = bad })
	if #R._logs > 200 then table.remove(R._logs, 1) end
	st(msg, bad)
	if R._panel == "console" then
		clearPanel()
		pcall(BUILDERS.console)
	end
end
R._clear = function()
	box.Text = ""
	refresh()
	st("Editor cleared.", false)
end
R._paste = function()
	if type(getclipboard) ~= "function" then
		st("This executor has no getclipboard. Paste by hand.", true)
		return
	end
	local v, e = clipboard()
	if not v then st(e, true) return end
	box.Text = v
	refresh()
	st("Pasted " .. tostring(#v) .. " characters.", false)
end
R._runClip = function()
	if type(getclipboard) ~= "function" then
		st("This executor has no getclipboard. Paste by hand.", true)
		return
	end
	local v, e = clipboard()
	if not v then st(e, true) return end
	R._run(v, "Clipboard")
end
R._collapse = function(v)
	R._collapsed = v and true or false
	local hide = R._collapsed
	win.Visible = not hide
	rail.Visible = not hide
	top.Visible = not hide
	leftPills.Visible = not hide
	rightPills.Visible = not hide
	dim.Visible = not hide
	fab.Visible = hide
	pcall(function() if blur then blur.Enabled = not hide end end)
end
