
R._scale = 1

local function fitBtn(b, w, h)
	b.Size = UDim2.fromOffset(w, h)
	local ic, lbl
	for _, c in ipairs(b:GetChildren()) do
		if c.Name == "Icon" then
			ic = c
		elseif c:IsA("TextLabel") then
			lbl = c
		end
	end
	local isz = math.floor(h * 0.58)
	if ic then
		ic.Size = UDim2.fromOffset(isz, isz)
		ic.Position = UDim2.fromOffset(d(12), math.floor((h - isz) / 2))
	end
	if lbl then
		lbl.Position = UDim2.fromOffset(d(12) + isz + d(5), 0)
		lbl.Size = UDim2.new(1, -(d(24) + isz + d(5)), 1, 0)
		lbl.TextSize = math.max(10, d(15))
	end
end

local function doLayout()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(DW, DH)
	local compact = vp.X < 760
	SC = math.min(vp.X / DW, vp.Y / DH) * (R._scale or 1)
	if SC <= 0 then SC = 1 end
	OFFX = math.floor((vp.X - DW * SC) / 2)
	OFFY = math.floor((vp.Y - DH * SC) / 2)

	local m
	if compact then
		local pad = math.floor(vp.X * 0.03)
		local ww = vp.X - pad * 2
		local wh = math.min(math.floor(vp.Y * 0.6), 430)
		local topH = 44
		local bh = 44
		m = {
			ww = ww, wh = wh, wx = pad, wy = math.floor((vp.Y - wh) / 2 + 16),
			topY = 30, topH = topH, xd = 40, hd = 44, gap = 8, nw = math.min(200, ww - 40 - 44 - 16 - 8),
			py = 0, ph = 24, pingW = 108, fpsW = 84,
			clockW = 88, keyW = 88, tabH = 42, addSz = 40,
			gutter = 30, codeFont = 12, bh = bh, twoRows = true, clipW = ww - 26,
			btn = { 100, 78, 80 },
		}
		m.py = m.wy - 62
		m.wx2 = m.wx
		m.row2y = m.wy - 34
	else
		m = {
			ww = d(1030), wh = d(415), wx = OFFX + d(90), wy = OFFY + d(160),
			topY = OFFY + d(14), topH = d(62), xd = d(60), hd = d(68), gap = d(8), nw = d(284),
			py = OFFY + d(120), ph = d(26), pingW = d(189), fpsW = d(98),
			clockW = d(92), keyW = d(94),
			TABH = math.max(d(54), 20), addSz = d(44), gutter = math.max(d(46), 30), codeFont = math.max(10, d(15)),
			bh = math.max(d(45), 20), twoRows = false,
			btn = { d(146), d(115), d(128) }, clipW = d(219),
		}
	end
	if m.TABH then TABH = m.TABH else TABH = m.tabH end
	local wx, wy, ww, wh = m.wx, m.wy, m.ww, m.wh
	local rw = compact and 44 or d(70)
	local rx = compact and (wx + ww - rw - 6) or (wx + ww + d(8))

	win.Position = UDim2.fromOffset(wx, wy)
	win.Size = UDim2.fromOffset(ww, wh)

	local total = m.xd + m.gap + m.hd + m.gap + m.nw
	top.Position = UDim2.fromOffset(math.floor((vp.X - total) / 2), m.topY)
	top.Size = UDim2.fromOffset(total, m.topH)
	closePill.Position = UDim2.fromOffset(0, 0)
	closePill.Size = UDim2.fromOffset(m.xd, m.topH)
	closeBtn.Size = UDim2.fromOffset(m.xd, m.topH)
	homeBtn.Position = UDim2.fromOffset(m.xd + m.gap, 0)
	homeBtn.Size = UDim2.fromOffset(m.hd, m.topH)
	homeIcon.Size = UDim2.fromOffset(compact and 20 or d(26), compact and 20 or d(26))
	navPill.Position = UDim2.fromOffset(m.xd + m.gap + m.hd + m.gap, 0)
	navPill.Size = UDim2.fromOffset(m.nw, m.topH)
	local step = math.floor(m.nw / 4)
	local isz = math.min(step, m.topH) - (compact and 4 or d(6))
	for i, k in ipairs(navPanels) do
		navIcons[k].frame.Position = UDim2.fromOffset((i - 1) * step + math.floor((step - isz) / 2), math.floor((m.topH - isz) / 2))
		navIcons[k].frame.Size = UDim2.fromOffset(isz, isz)
	end

	leftPills.Position = UDim2.fromOffset(0, 0)
	leftPills.Size = UDim2.fromScale(1, 1)
	rightPills.Position = UDim2.fromOffset(0, 0)
	rightPills.Size = UDim2.fromScale(1, 1)
	local ps = compact and 11 or math.max(10, d(12))
	pingPill.Position = UDim2.fromOffset(wx, m.py)
	pingPill.Size = UDim2.fromOffset(m.pingW, m.ph)
	fpsPill.Position = UDim2.fromOffset(wx + m.pingW + d(8), m.py)
	fpsPill.Size = UDim2.fromOffset(m.fpsW, m.ph)
	clockPill.Position = UDim2.fromOffset(compact and (wx + ww - m.clockW - m.keyW - d(8)) or (wx + ww - d(35) - m.clockW), compact and m.row2y or m.py)
	clockPill.Size = UDim2.fromOffset(m.clockW, m.ph)
	keyPill.Position = UDim2.fromOffset(compact and (wx + ww - m.keyW) or (rx + rw - m.keyW), compact and m.row2y or m.py)
	keyPill.Size = UDim2.fromOffset(m.keyW, m.ph)
	pingLabel.TextSize = ps
	fpsLabel.TextSize = ps
	keyLabel.TextSize = ps
	clockLabel.TextSize = ps

	addTab.Size = UDim2.fromOffset(m.addSz, m.addSz)
	addTab.Position = UDim2.fromOffset(ww - m.addSz - d(12), compact and 8 or d(16))
	strip.Position = UDim2.fromOffset(d(10), compact and 8 or d(13))
	strip.Size = UDim2.fromOffset(ww - d(10) - (m.addSz + d(26)), TABH)

	GUTW = m.gutter
	box.TextSize = m.codeFont
	gutter.TextSize = m.codeFont
	LH = m.codeFont + 4
	local codeY = compact and (8 + TABH + 10) or d(84)
	local bottomH = m.twoRows and (m.bh * 2 + d(6)) or m.bh
	local codeH = wh - codeY - bottomH - d(34)
	if codeH < 40 then codeH = 40 end
	code.Position = UDim2.fromOffset(d(14), codeY)
	code.Size = UDim2.fromOffset(ww - d(28), codeH)
	panel.Position = UDim2.fromOffset(d(14), codeY)
	panel.Size = UDim2.fromOffset(ww - d(28), codeH)
	gutter.Size = UDim2.fromOffset(GUTW, 0)
	gutter.Position = UDim2.fromOffset(d(4), 0)
	box.Position = UDim2.fromOffset(GUTW + d(8), 0)
	refresh()

	status.Position = UDim2.fromOffset(d(14), wh - bottomH - d(30))
	status.Size = UDim2.fromOffset(ww - d(28), d(16))
	status.TextSize = compact and 10 or math.max(10, d(12))

	bottom.Position = UDim2.fromOffset(d(13), wh - d(12) - bottomH)
	bottom.Size = UDim2.fromOffset(ww - d(26), bottomH)
	fitBtn(execBtn, m.btn[1], m.bh)
	fitBtn(clearBtn, m.btn[2], m.bh)
	clearBtn.Position = UDim2.fromOffset(m.btn[1] + d(13), 0)
	fitBtn(pasteBtn, m.btn[3], m.bh)
	pasteBtn.Position = UDim2.fromOffset(m.btn[1] + m.btn[2] + d(26), 0)
	fitBtn(clipBtn, m.clipW, m.bh)
	if m.twoRows then
		clipBtn.Position = UDim2.fromOffset(0, m.bh + d(6))
	else
		clipBtn.Position = UDim2.fromOffset((ww - d(26)) - d(30) - m.clipW, 0)
	end
	clipBtn.BackgroundTransparency = A.btnDark

	rail.Position = UDim2.fromOffset(rx, wy)
	rail.Size = UDim2.fromOffset(rw, wh)
	railAdd.frame.Position = UDim2.fromOffset(math.floor((rw - m.addSz) / 2), d(14))
	railAdd.frame.Size = UDim2.fromOffset(m.addSz, m.addSz)
	railChev.frame.Position = UDim2.fromOffset(math.floor((rw - m.addSz) / 2), math.floor(wh / 2 - m.addSz / 2))
	railChev.frame.Size = UDim2.fromOffset(m.addSz, m.addSz)

	local fs = compact and 52 or d(56)
	fab.Size = UDim2.fromOffset(fs, fs)
	fab.Position = UDim2.fromOffset(OFFX + d(18), math.min(vp.Y - fs - 14, OFFY + DH * SC - d(84)))

	rebuild()

	R._bounds = { x = wx, y = wy, w = ww, h = wh, railX = rx, railW = rw, tabH = TABH, btnH = m.bh, compact = compact }
	print(string.format("[DeltaReplica] viewport %dx%d -> window %dx%d at %d,%d | rail %dx%d at %d | tab h=%d | buttons h=%d",
		math.floor(vp.X), math.floor(vp.Y), ww, wh, wx, wy, rw, wh, rx, TABH, m.bh))
end

layout = doLayout

pcall(function()
	table.insert(R._conns, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		pcall(doLayout)
	end))
end)
box:GetPropertyChangedSignal("Text"):Connect(function()
	pcall(refresh)
end)
addTab.InputBegan:Connect(function(inp)
	if touch(inp) then pcall(function() R._addTab() end) end
end)
closeBtn.InputBegan:Connect(function(inp)
	if touch(inp) then pcall(function() R._collapse(true) end) end
end)
homeBtn.InputBegan:Connect(function(inp)
	if touch(inp) then pcall(function() R._showPanel("home") end) end
end)
fab.InputBegan:Connect(function(inp)
	if touch(inp) then pcall(function() R._collapse(false) end) end
end)

R._panel = nil
R._destroyed = false
R._ui = { gui = gui, win = win, box = box, gutter = gutter, strip = strip, addTab = addTab, status = status, fab = fab, rail = rail, home = homeBtn, nav = navIcons }
doLayout()

pcall(function()
	task.spawn(function()
		while not R._destroyed do
			pcall(function()
				local ok, s = pcall(function() return os.date("%I:%M %p") end)
				if ok and type(s) == "string" then clockLabel.Text = s end
			end)
			task.wait(1)
		end
	end)
end)
pcall(function()
	task.spawn(function()
		local frames, acc = 0, 0
		local conn = RS.Heartbeat:Connect(function(dt)
			frames = frames + 1
			acc = acc + dt
		end)
		while not R._destroyed do
			if acc >= 0.5 then
				pcall(function() fpsLabel.Text = string.format("%d FPS", math.floor(frames / acc + 0.5)) end)
				frames, acc = 0, 0
			end
			pcall(function()
				local stats = game:GetService("Stats")
				local item = stats.Network and stats.Network.ServerStatsItem and stats.Network.ServerStatsItem["Data Ping"]
				if item then pingLabel.Text = string.format("%.15f ms", item:GetValue()) end
			end)
			task.wait(0.5)
		end
		pcall(function() conn:Disconnect() end)
	end)
end)
local keyConn = UIS.InputBegan:Connect(function(inp, busy)
	if busy then return end
	if inp.KeyCode == Enum.KeyCode.RightShift then
		pcall(function() R._collapse(not R._collapsed) end)
	end
end)
table.insert(R._conns, keyConn)

function R:Destroy()
	if self._destroyed then return end
	self._destroyed = true
	for _, c in ipairs(self._conns) do
		pcall(function() c:Disconnect() end)
	end
	self._conns = {}
	pcall(function() gui:Destroy() end)
	pcall(function() if blur then blur:Destroy() end end)
	if ENV.DeltaReplica == self then ENV.DeltaReplica = nil end
	if layout == doLayout then layout = nil end
end

return R
