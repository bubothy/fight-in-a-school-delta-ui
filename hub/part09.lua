	for _, tab in ipairs(H.tabs) do
		total = total + (tab.rows or 0)
		if (tab.rows or 0) == 0 then
			local warning = label(H.body, tab.name .. ": 0 rows", UDim2.new(1, -16, 0, 20), udim(8, 8), C.red, 20)
			warning.TextXAlignment = Enum.TextXAlignment.Center
		end
	end

	local bodySize = H.body.AbsoluteSize
	local activeTab = H.tabs[H.active] or { canvas = { 0, 0 } }
	local canvas = math.floor(activeTab.canvas[H.twoColumns and 2 or 1])
	warn(string.format("MOBILE rows %d in %d tabs", total, #H.tabs))
	warn(string.format("MOBILE body abs=%dx%d canvas=%d", math.floor(bodySize.X), math.floor(bodySize.Y), canvas))

	local frames, lastClock = 0, os.clock()
	track(RunService.RenderStepped:Connect(function()
		frames = frames + 1
		local now = os.clock()
		if now - lastClock >= 0.5 then
			H.fps = math.floor(frames / (now - lastClock) + 0.5)
			frames, lastClock = 0, now
			refreshStats()
		end
	end))
	refreshStats()

	local camera = Workspace.CurrentCamera
	if camera then
		track(camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			local wantTwo = root.AbsoluteSize.X > TWO_COLUMN_MIN
			if wantTwo ~= H.twoColumns then applyMode(wantTwo) end
		end))
	end
	return H
end

function H.destroy()
	for _, connection in ipairs(H.connections) do pcall(function() connection:Disconnect() end) end
	H.connections = {}
	local function drop(connection)
		if connection then pcall(function() connection:Disconnect() end) end
	end
	drop(auraConnection)
	drop(weaveConnection)
	drop(throwConnection)
	drop(knockConnection)
	drop(jumpConnection)
	drop(flyConnection)
	drop(noclipConnection)
	drop(hitboxConnection)
	drop(espConnection)
	auraConnection, weaveConnection, throwConnection, knockConnection = nil, nil, nil, nil
	jumpConnection, flyConnection, noclipConnection, hitboxConnection, espConnection = nil, nil, nil, nil, nil
	pcall(clearHitboxes)
	pcall(clearEsp)
	if savedLighting then pcall(setFullbright, false) end
	pcall(function()
		if H.gui then H.gui:Destroy() end
	end)
	H.gui, H.root, H.body, H.tabBar, H.tabRow, H.toastFrame, H.toastText = nil, nil, nil, nil, nil, nil, nil
	H.restore, H.fpsChip, H.fpsText, H.pingChip, H.pingText, H.searchBox = nil, nil, nil, nil, nil, nil
	H.activeTab, H.search = nil, ""
	H.tabs, H.rows, H.errors, H.tints = {}, {}, {}, {}
	H.active, H.canvas = 1, 0
end

return {
	Version = VERSION,
	State = H,
	Build = function(width) return build(width) end,
	Run = function()
		local ok, err = pcall(build)
		if not ok then fail("build", err) end
	end,
	Destroy = function() H.destroy() end,
}
