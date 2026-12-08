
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
	SC = math.min(vp.X / DW, vp.Y / DH) * (R._scale or 1)
	if SC <= 0 then SC = 1 end
	OFFX = math.floor((vp.X - DW * SC) / 2)
	OFFY = math.floor((vp.Y - DH * SC) / 2)

	local wx, wy = OFFX + d(90), OFFY + d(160)
	local ww, wh = d(1030), d(415)
	local rx, rw = wx + ww + d(8), d(70)
	win.Position = UDim2.fromOffset(wx, wy)
	win.Size = UDim2.fromOffset(ww, wh)

	local topH, xd, hd, nw, gap = d(62), d(60), d(68), d(284), d(8)
	local total = xd + gap + hd + gap + nw
	local tx, ty = math.floor((vp.X - total) / 2), OFFY + d(14)
	top.Position = UDim2.fromOffset(tx, ty)
	top.Size = UDim2.fromOffset(total, topH)
	closePill.Position = UDim2.fromOffset(0, 0)
	closePill.Size = UDim2.fromOffset(xd, topH)
	closeBtn.Size = UDim2.fromOffset(xd, topH)
	homeBtn.Position = UDim2.fromOffset(xd + gap, 0)
	homeBtn.Size = UDim2.fromOffset(hd, topH)
	homeIcon.Size = UDim2.fromOffset(d(26), d(26))
	navPill.Position = UDim2.fromOffset(xd + gap + hd + gap, 0)
	navPill.Size = UDim2.fromOffset(nw, topH)
	local step = math.floor(nw / 4)
	local isz = math.min(step, topH) - d(6)
	for i, k in ipairs(navPanels) do
		navIcons[k].frame.Position = UDim2.fromOffset((i - 1) * step + math.floor((step - isz) / 2), math.floor((topH - isz) / 2))
		navIcons[k].frame.Size = UDim2.fromOffset(isz, isz)
	end

	local py, ph = OFFY + d(120), d(26)
	leftPills.Position = UDim2.fromOffset(0, 0)
	leftPills.Size = UDim2.fromScale(1, 1)
	rightPills.Position = UDim2.fromOffset(0, 0)
	rightPills.Size = UDim2.fromScale(1, 1)
	pingPill.Position = UDim2.fromOffset(wx, py)
	pingPill.Size = UDim2.fromOffset(d(189), ph)
	fpsPill.Position = UDim2.fromOffset(wx + d(202), py)
	fpsPill.Size = UDim2.fromOffset(d(98), ph)
	clockPill.Position = UDim2.fromOffset(wx + ww - d(35) - d(92), py)
	clockPill.Size = UDim2.fromOffset(d(92), ph)
	keyPill.Position = UDim2.fromOffset(rx + rw - d(94), py)
	keyPill.Size = UDim2.fromOffset(d(94), ph)
	local ps = math.max(10, d(12))
	pingLabel.TextSize = ps
	fpsLabel.TextSize = ps
	keyLabel.TextSize = ps
	clockLabel.TextSize = math.max(10, d(13))

	TABH = math.max(d(54), math.floor(d(40)))
	addTab.Size = UDim2.fromOffset(d(44), d(44))
	addTab.Position = UDim2.fromOffset(ww - d(44) - d(12), d(16))
	strip.Position = UDim2.fromOffset(d(10), d(13))
	strip.Size = UDim2.fromOffset(ww - d(10) - d(12 + 44 + 12), TABH)

	GUTW = math.max(d(46), 30)
	LH = math.max(12, d(15)) + 4
	box.TextSize = math.max(10, d(15))
	gutter.TextSize = box.TextSize
	local codeY, codeH = d(84), wh - d(84) - d(82)
	code.Position = UDim2.fromOffset(d(14), codeY)
	code.Size = UDim2.fromOffset(ww - d(28), codeH)
	panel.Position = UDim2.fromOffset(d(14), codeY)
	panel.Size = UDim2.fromOffset(ww - d(28), codeH)
	gutter.Size = UDim2.fromOffset(GUTW, 0)
	gutter.Position = UDim2.fromOffset(d(4), 0)
	box.Position = UDim2.fromOffset(GUTW + d(8), 0)
	refresh()

	status.Position = UDim2.fromOffset(d(14), wh - d(74))
	status.Size = UDim2.fromOffset(ww - d(28), d(18))
	status.TextSize = math.max(10, d(12))

	local bh = math.max(d(45), TOUCH and 38 or 20)
	bottom.Position = UDim2.fromOffset(d(13), wh - d(12) - bh)
	bottom.Size = UDim2.fromOffset(ww - d(26), bh)
	fitBtn(execBtn, d(146), bh)
	fitBtn(clearBtn, d(115), bh)
	clearBtn.Position = UDim2.fromOffset(d(146) + d(13), 0)
	fitBtn(pasteBtn, d(128), bh)
	pasteBtn.Position = UDim2.fromOffset(d(146) + d(115) + d(26), 0)
	fitBtn(clipBtn, d(219), bh)
	clipBtn.Position = UDim2.fromOffset((ww - d(26)) - d(30) - d(219), 0)
	clipBtn.BackgroundTransparency = A.btnDark

	rail.Position = UDim2.fromOffset(rx, wy)
	rail.Size = UDim2.fromOffset(rw, wh)
	railAdd.frame.Position = UDim2.fromOffset(math.floor((rw - d(44)) / 2), d(16))
	railAdd.frame.Size = UDim2.fromOffset(d(44), d(44))
	railChev.frame.Position = UDim2.fromOffset(math.floor((rw - d(44)) / 2), math.floor(wh / 2 - d(22)))
	railChev.frame.Size = UDim2.fromOffset(d(44), d(44))

	local fs = d(56)
	fab.Size = UDim2.fromOffset(fs, fs)
	fab.Position = UDim2.fromOffset(OFFX + d(18), OFFY + DH * SC - d(84))

	rebuild()

	R._bounds = { x = wx, y = wy, w = ww, h = wh, railX = rx, railW = rw, tabH = TABH, btnH = bh }
	print(string.format("[DeltaReplica] viewport %dx%d -> window %dx%d at %d,%d | rail %dx%d at %d | tab h=%d | buttons h=%d",
		math.floor(vp.X), math.floor(vp.Y), ww, wh, wx, wy, rw, wh, rx, TABH, bh))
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
