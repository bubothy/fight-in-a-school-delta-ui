
R._panel = nil
R._destroyed = false
R._ui = { gui = gui, win = win, box = box, gutter = gutter, strip = strip, addTab = addTab, status = status, fab = fab, rail = rail, home = homeBtn, nav = navIcons }

local function tapped(inp)
	return inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch
end
addTab.InputBegan:Connect(function(inp)
	if tapped(inp) then pcall(function() R._addTab() end) end
end)
closeBtn.InputBegan:Connect(function(inp)
	if tapped(inp) then pcall(function() R._collapse(true) end) end
end)
homeBtn.InputBegan:Connect(function(inp)
	if tapped(inp) then pcall(function() R._showPanel("home") end) end
end)
fab.InputBegan:Connect(function(inp)
	if tapped(inp) then pcall(function() R._collapse(false) end) end
end)
box:GetPropertyChangedSignal("Text"):Connect(function()
	pcall(refresh)
end)
pcall(function()
	table.insert(R._conns, workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		pcall(function() R._layout() end)
	end))
end)
pcall(function()
	table.insert(R._conns, UIS.InputBegan:Connect(function(inp, busy)
		if busy then return end
		if inp.KeyCode == Enum.KeyCode.RightShift then
			pcall(function() R._collapse(not R._collapsed) end)
		end
	end))
end)

doLayout()

pcall(function()
	task.spawn(function()
		while not R._destroyed do
			pcall(function()
				local s = os.date("%I:%M %p")
				s = s:gsub("^0", "")
				if clockLabel.Text ~= s then
					clockLabel.Text = s
					R._placePills()
				end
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
		table.insert(R._conns, conn)
		while not R._destroyed do
			if acc >= 0.5 then
				pcall(function()
					fpsLabel.Text = string.format("%d FPS", math.floor(frames / acc + 0.5))
					R._placePills()
				end)
				frames, acc = 0, 0
			end
			pcall(function()
				local stats = game:GetService("Stats")
				local net = stats and stats.Network
				local holder = net and net.ServerStatsItem
				local item = holder and holder["Data Ping"]
				if item then
					local v = item:GetValue()
					pingLabel.Text = string.format("%.15f ms", v)
					R._placePills()
				end
			end)
			task.wait(0.5)
		end
		pcall(function() conn:Disconnect() end)
	end)
end)

R._checkAt = function(w, h)
	return doLayout(w, h)
end

pcall(function()
	print("[DeltaReplica] reference checks")
	R._layoutAt(1280, 591)
	R._layoutAt(1920, 1080)
	R._layoutAt(1024, 768)
	R._layoutAt(375, 667)
	R._layout()
end)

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
end

return R
