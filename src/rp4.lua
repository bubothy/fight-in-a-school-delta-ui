
local BUILDERS = {}
BUILDERS.home = function()
	h1("Delta")
	para("Version 2.748.1527.")
	para("A copy of the Delta window: tabbed editor, console, clipboard buttons and settings. It runs no game code.")
	para("RightShift, the top X, or the rail chevron collapses the window to the round button.")
end
BUILDERS.console = function()
	h1("Console")
	if #R._logs == 0 then para("Nothing yet. Press Execute to run the code.") end
	for i = #R._logs, math.max(1, #R._logs - 40), -1 do
		local e = R._logs[i]
		para(e.text, e.bad and BAD or PAL.dim)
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
		pcall(function() R._layout() end)
		st("Theme changed.", false)
	end)
	switchRow("UI scale", "Full size or 90 percent", function()
		return R._scale == 1
	end, function()
		R._scale = (R._scale == 1) and 0.9 or 1
		pcall(function() R._layout() end)
		st("UI scale set to " .. tostring(R._scale), false)
	end)
end

local function highlight()
	for k, b in pairs(navIcons) do
		b.hl.BackgroundTransparency = (R._panel == k) and 0.15 or 1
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
	if type(getclipboard) ~= "function" then return nil, "This executor has no getclipboard. Paste by hand." end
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
	local v, e = clipboard()
	if not v then st(e, true) return end
	box.Text = v
	refresh()
	st("Pasted " .. tostring(#v) .. " characters.", false)
end
R._runClip = function()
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

-- Pills size themselves to icon + text + padding.
local function fitPill(p, label, iconW, pad)
	local textW = tw(label.Text or "", label.TextSize, false)
	local h = p.Size.Y.Offset
	local ic = p:FindFirstChild("Icon")
	if ic then
		local isz = math.min(h - 8, iconW)
		ic.Size = UDim2.fromOffset(isz, isz)
		ic.Position = UDim2.fromOffset(pad, math.floor((h - isz) / 2))
		label.Position = UDim2.fromOffset(pad + isz + 6, 0)
		label.Size = UDim2.new(1, -(pad * 2 + isz + 6), 1, 0)
	end
	p.Size = UDim2.fromOffset(pad * 2 + iconW + 6 + textW, h)
	return p.Size.X.Offset
end
R._fitPills = function()
	local pad = d(10)
	local a = fitPill(pingPill, pingLabel, d(16), pad)
	local b = fitPill(fpsPill, fpsLabel, d(16), pad)
	local c = fitPill(clockPill, clockLabel, d(16), pad)
	local k = fitPill(keyPill, keyLabel, d(16), pad)
	return a, b, c, k
end
