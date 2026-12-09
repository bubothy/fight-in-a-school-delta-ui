		espGuis[char] = nil
	end
end
local function setEsp(on)
	if on then
		if espConnection then espConnection:Disconnect() end
		local function update()
			for _, target in ipairs(targets(500)) do
				if not espGuis[target.character] then
					local billboard = Instance.new("BillboardGui")
					billboard.Name = "MobileESP"
					billboard.Size = UDim2.new(0, 160, 0, 34)
					billboard.StudsOffset = Vector3.new(0, 2.4, 0)
					billboard.AlwaysOnTop = true
					local text = Instance.new("TextLabel")
					text.Name = "Tag"
					text.BackgroundTransparency = 1
					text.BorderSizePixel = 0
					text.Size = UDim2.new(1, 0, 1, 0)
					text.Font = Enum.Font.GothamBold
					text.TextSize = 12
					text.TextColor3 = C.text
					text.TextStrokeTransparency = 0.4
					text.Text = target.character.Name
					text.Parent = billboard
					billboard.Parent = target.root
					espGuis[target.character] = { gui = billboard, text = text }
				end
			end
			for char, entry in pairs(espGuis) do
				if not char.Parent then
					pcall(function() entry.gui:Destroy() end)
					espGuis[char] = nil
				else
					local root = char:FindFirstChild("HumanoidRootPart")
					local distance = 0
					if root then distance = math.floor(distanceTo(root.Position)) end
					entry.text.Text = char.Name .. "  " .. tostring(distance) .. "m"
				end
			end
		end
		update()
		local clock = 0
		espConnection = RunService.Heartbeat:Connect(function(dt)
			clock = clock + dt
			if clock < 0.5 then return end
			clock = 0
			update()
		end)
		return true
	end
	if espConnection then
		espConnection:Disconnect()
		espConnection = nil
	end
	clearEsp()
	return true
end

local savedLighting = nil
local function setFullbright(on)
	if on then
		if savedLighting then return true end
		savedLighting = {
			Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime,
			Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
			FogEnd = Lighting.FogEnd, GlobalShadows = Lighting.GlobalShadows,
		}
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.Ambient = Color3.fromRGB(140, 140, 140)
		Lighting.OutdoorAmbient = Color3.fromRGB(160, 160, 160)
		Lighting.FogEnd = 100000
		Lighting.GlobalShadows = false
		return true
	end
	if savedLighting then
		Lighting.Brightness = savedLighting.Brightness
		Lighting.ClockTime = savedLighting.ClockTime
		Lighting.Ambient = savedLighting.Ambient
		Lighting.OutdoorAmbient = savedLighting.OutdoorAmbient
		Lighting.FogEnd = savedLighting.FogEnd
		Lighting.GlobalShadows = savedLighting.GlobalShadows
		savedLighting = nil
	end
	return true
end

local function pingMs()
	if not Stats then return 0 end
	local ok, value = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	if ok and type(value) == "number" then return math.floor(value + 0.5) end
	return 0
end
local function refreshStats()
	if not H.fpsText then return end
	if H.flags.fps then
		H.fpsText.Text = string.format("FPS %02d", H.fps or 0)
		H.pingText.Text = string.format("PING %02d", pingMs())
	else
		H.fpsText.Text = ""
		H.pingText.Text = ""
	end
end
local function setStats(on)
	H.flags.fps = on and true or false
	refreshStats()
	return true
end

-- Utility
local function playerNames()
	local names = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LP then names[#names + 1] = player.Name end
	end
	if #names == 0 then names[1] = "no players" end
	return names
end
local function teleportToPlayer()
	local names = playerNames()
	local wanted = names[clamp(H.flags.target or 1, 1, #names)]
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Name == wanted and player.Character then
			local target = player.Character:FindFirstChild("HumanoidRootPart")
			local mine = rootPart()
			if target and mine then
				mine.CFrame = target.CFrame * CFrame.new(0, 3, -3)
				return true, "Teleported to " .. wanted
			end
		end
	end
	return false, "No character for " .. tostring(wanted)
end
local function rejoin()
	local id = game.PlaceId
	local ok = pcall(function() TeleportService:TeleportToPlaceInstance(id, game.JobId, LP) end)
	if not ok then pcall(function() TeleportService:Teleport(id, LP) end) end
	return true, "Rejoining"
end
local function serverHop()
	local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
	local ok, body = pcall(function() return game:HttpGet(url) end)
	if ok and type(body) == "string" then
		local decoded, data = pcall(function() return HttpService:JSONDecode(body) end)
		if decoded and type(data) == "table" and type(data.data) == "table" then
			for _, server in ipairs(data.data) do
				if server.id and server.id ~= game.JobId then
					local sent = pcall(function()
						TeleportService:TeleportToPlaceInstance(game.PlaceId, server.id, LP)
					end)
					if sent then return true, "Hopping" end
				end
			end
		end
	end
	rejoin()
	return true, "Hop failed, rejoin sent"
end
local function copyJobId()
	local id = game.JobId
	local copied = false
	pcall(function()
		if setclipboard then
			setclipboard(id)
			copied = true
		elseif writeclipboard then
			writeclipboard(id)
			copied = true
		elseif toclipboard then
			toclipboard(id)
			copied = true
		end
	end)
	if copied then return true, "Job ID copied" end
	return false, "No clipboard, ID is " .. tostring(id)
end
local function dumpLog()
	local lines = {}
	local ok, history = pcall(function()
		if LogService then return LogService:GetLogHistory() end
		return nil
	end)
	if ok and type(history) == "table" then
		for _, item in ipairs(history) do lines[#lines + 1] = tostring(item.message) end
	end
	if #lines == 0 then
		for _, line in ipairs(H.logs) do lines[#lines + 1] = line end
	end
	local first = math.max(1, #lines - 19)
	print("---- MOBILE LOG last " .. tostring(#lines - first + 1) .. " lines ----")
	for i = first, #lines do print(lines[i]) end
	return true, "Log printed"
end

-- Toast
local toastToken = 0
local function toast(text)
	if not H.toastFrame then return end
	toastToken = toastToken + 1
	local token = toastToken
	H.toastText.Text = tostring(text)
	H.toastFrame.Visible = true
	H.toastText.TextTransparency = 0.2
	tween(H.toastText, 0.15, { TextTransparency = 0 })
	task.delay(2.5, function()
		if token ~= toastToken or not H.toastFrame then return end
		H.toastText.Text = ""
		H.toastFrame.Visible = false
	end)
end

-- Rows: 26 in 5 tabs. Every feature changes state or fires a real remote.
local TABS = {
	{ name = "Combat", rows = {
		{ name = "Kill Aura", kind = "toggle", setter = setKillAura },
		{ name = "Kill Aura range", kind = "slider", min = 5, max = 40, step = 1, default = 18, apply = function(value) auraRange = value end },
		{ name = "Auto Weave", kind = "toggle", setter = setAutoWeave },
		{ name = "Hitbox Expander", kind = "toggle", setter = setHitbox },
		{ name = "Anti-Knockback", kind = "toggle", setter = setAntiKnockback },
		{ name = "Player Throw", kind = "toggle", setter = setPlayerThrow },
	} },