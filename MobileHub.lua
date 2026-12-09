--[[ MobileHub.lua - Fight In A School mobile hub.
	One file, one ScreenGui, fixed offsets only: no UIScale, no AutomaticSize,
	no pages, no AbsoluteSize maths. All card maths is in layoutChunks().
	load.lua downloads this file and calls MobileHub.Run().
	MobileHub.Build(width) is the same build with a forced root width (tests). ]]

local VERSION = "1.0.0"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Lighting = game:GetService("Lighting")
local LP = Players.LocalPlayer
local Stats, LogService, CoreGuiService = nil, nil, nil
pcall(function() Stats = game:GetService("Stats") end)
pcall(function() LogService = game:GetService("LogService") end)
pcall(function() CoreGuiService = game:GetService("CoreGui") end)

local HEADER_H, TABBAR_H, TAB_H = 46, 64, 64
local CARD_TOP, CARD_PAD, ROW_H = 40, 12, 56
local GAP, PAD, TOAST_H = 8, 8, 34
local TWO_COLUMN_MIN = 700
local C = {
	root = Color3.fromRGB(14, 17, 22),
	card = Color3.fromRGB(21, 26, 34),
	hover = Color3.fromRGB(28, 34, 44),
	text = Color3.fromRGB(236, 239, 243),
	sub = Color3.fromRGB(150, 160, 172),
	accent = Color3.fromRGB(0, 113, 244),
	white = Color3.fromRGB(255, 255, 255),
	red = Color3.fromRGB(255, 92, 92),
}
local H = {
	version = VERSION, errors = {}, logs = {}, tabs = {}, rows = {},
	connections = {}, flags = {}, active = 1, canvas = 0,
	rootWidth = 0, twoColumns = false,
}

local function clamp(value, low, high)
	if value < low then return low end
	if value > high then return high end
	return value
end

local function udim(x, y) return UDim2.fromOffset(x, y) end

local function new(class, props, parent)
	local inst = Instance.new(class)
	for key, value in pairs(props) do inst[key] = value end
	inst.Parent = parent
	return inst
end

local function corner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = inst
end

local function outline(inst)
	local s = Instance.new("UIStroke")
	s.Color = C.white
	s.Thickness = 1
	s.Transparency = 0.92
	s.Parent = inst
end

local function label(parent, text, size, position, color, textSize)
	return new("TextLabel", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Text = text or "",
		TextSize = textSize or 13, Font = Enum.Font.GothamMedium,
		TextColor3 = color or C.text, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd, Size = size, Position = position,
	}, parent)
end

local function tween(inst, time, props)
	local ok, t = pcall(function()
		return TweenService:Create(inst, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	end)
	if ok and t then t:Play() end
end

local base = setmetatable({}, { __mode = "k" })

local function flash(btn)
	local from = base[btn]
	if from == nil then from = 0 end
	btn.BackgroundTransparency = clamp(from + 0.45, 0, 0.95)
	tween(btn, 0.16, { BackgroundTransparency = from })
end

local function button(parent, position, size, color, radius, transparency)
	local b = new("TextButton", {
		AutoButtonColor = false, Text = "", BackgroundColor3 = color or C.card,
		BackgroundTransparency = transparency or 0, BorderSizePixel = 0,
		Position = position, Size = size,
	}, parent)
	corner(b, radius or 8)
	base[b] = transparency or 0
	b.Activated:Connect(function() flash(b) end)
	return b
end

local function track(connection)
	H.connections[#H.connections + 1] = connection
	return connection
end

-- Logging: two summary warns, one warn per caught error, nothing else.
local function log(text)
	H.logs[#H.logs + 1] = tostring(text)
	if #H.logs > 80 then table.remove(H.logs, 1) end
	print("[MOBILE] " .. tostring(text))
end

local function fail(feature, message)
	H.errors[#H.errors + 1] = { feature = tostring(feature), message = tostring(message) }
	warn("MOBILE error " .. tostring(feature) .. ": " .. tostring(message))
end

local function character() return LP and LP.Character end
local function humanoid()
	local char = character()
	return char and char:FindFirstChildOfClass("Humanoid")
end
local function rootPart()
	local char = character()
	return char and char:FindFirstChild("HumanoidRootPart")
end
local function distanceTo(position)
	local root = rootPart()
	if not root then return math.huge end
	return (root.Position - position).Magnitude
end
local function targets(maxDistance)
	local out, me = {}, character()
	for _, model in ipairs(Workspace:GetChildren()) do
		local hum = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart")
		if model ~= me and hum and root and hum.Health > 0 and distanceTo(root.Position) <= (maxDistance or 60) then
			out[#out + 1] = { character = model, humanoid = hum, root = root }
		end
	end
	return out
end
local function face(position)
	local root = rootPart()
	if not root then return end
	pcall(function() root.CFrame = CFrame.lookAt(root.Position, position) end)
end

-- Remotes: LocalPlayer.Communicate.Interface, then ReplicatedStorage, then
-- Character.Core. First one that exists wins and is logged once.
local commRemote, commPath, commLogged = nil, nil, false
local function firstRemote(folder)
	if not folder then return nil end
	return folder:FindFirstChildOfClass("RemoteEvent") or folder:FindFirstChildOfClass("RemoteFunction")
end
local function resolveCommunicate()
	if commRemote and commRemote.Parent then return commRemote, commPath end
	local player = LP
	local communicate = player and player:FindFirstChild("Communicate")
	local interface = communicate and communicate:FindFirstChild("Interface")
	local remote = firstRemote(interface)
	if remote then
		commRemote, commPath = remote, "Communicate.Interface." .. tostring(remote.Name)
		return commRemote, commPath
	end
	remote = firstRemote(ReplicatedStorage:FindFirstChild("Communicate"))
	if remote then
		commRemote, commPath = remote, "ReplicatedStorage.Communicate." .. tostring(remote.Name)
		return commRemote, commPath
	end
	local char = character()
	local core = char and char:FindFirstChild("Core")
	remote = firstRemote(core and core:FindFirstChild("Communicate"))
	if remote then
		commRemote, commPath = remote, "Character.Core.Communicate." .. tostring(remote.Name)
		return commRemote, commPath
	end
	return nil, nil
end
local function callRemote(remote, payload)
	if remote:IsA("RemoteFunction") then
		remote:InvokeServer(payload)
	else
		remote:FireServer(payload)
	end
end
local function sendCommand(command)
	local remote, path = resolveCommunicate()
	if not remote then return false, "no Communicate remote" end
	if not commLogged then
		commLogged = true
		log("remote " .. tostring(path))
	end
	local ok, err = pcall(callRemote, remote, command)
	if not ok then return false, "send failed: " .. tostring(err) end
	return true
end

local attackCache = nil
local function attackRemote()
	if attackCache and attackCache.Parent then return attackCache end
	local words = { "attack", "hit", "punch", "damage", "melee", "swing", "combat" }
	for _, inst in ipairs(ReplicatedStorage:GetDescendants()) do
		if inst:IsA("RemoteEvent") then
			local name = string.lower(inst.Name)
			for _, word in ipairs(words) do
				if string.find(name, word, 1, true) then
					attackCache = inst
					return inst
				end
			end
		end
	end
	return nil
end

-- Combat
local auraConnection, auraRange = nil, 18
local function setKillAura(on)
	if on then
		local remote = attackRemote()
		if not remote then return false, "no attack remote" end
		if auraConnection then auraConnection:Disconnect() end
		local clock = 0
		auraConnection = RunService.Heartbeat:Connect(function(dt)
			clock = clock + dt
			if clock < 0.15 then return end
			clock = 0
			local mine = rootPart()
			if not mine then return end
			for _, target in ipairs(targets(auraRange)) do
				pcall(function()
					mine.CFrame = CFrame.lookAt(mine.Position, target.root.Position)
					callRemote(remote, target.character)
				end)
			end
		end)
		return true
	end
	if auraConnection then
		auraConnection:Disconnect()
		auraConnection = nil
	end
	return true
end

local weaveConnection = nil
local function setAutoWeave(on)
	if on then
		if not resolveCommunicate() then return false, "no Communicate remote" end
		if weaveConnection then weaveConnection:Disconnect() end
		local clock = 0.5
		weaveConnection = RunService.Heartbeat:Connect(function(dt)
			clock = clock + dt
			if clock < 0.5 then return end
			clock = 0
			sendCommand("Weave")
		end)
		return true
	end
	if weaveConnection then
		weaveConnection:Disconnect()
		weaveConnection = nil
	end
	return true
end

local hitboxConnection, hitboxParts = nil, {}
local function clearHitboxes()
	for _, part in ipairs(hitboxParts) do pcall(function() part:Destroy() end) end
	hitboxParts = {}
end
local function setHitbox(on)
	if on then
		if not rootPart() then return false, "no character" end
		if hitboxConnection then hitboxConnection:Disconnect() end
		local function update()
			local seen = {}
			for _, target in ipairs(targets(40)) do
				local box = target.character:FindFirstChild("MobileHitbox")
				if not box then
					box = Instance.new("Part")
					box.Name = "MobileHitbox"
					box.Size = Vector3.new(7, 7, 7)
					box.Transparency = 1
					box.CanCollide = false
					box.CanTouch = false
					box.CanQuery = true
					box.Massless = true
					box.Anchored = true
					box.Parent = target.character
					hitboxParts[#hitboxParts + 1] = box
				end
				box.CFrame = target.root.CFrame
				seen[box] = true
			end
			for i = #hitboxParts, 1, -1 do
				if not seen[hitboxParts[i]] then
					pcall(function() hitboxParts[i]:Destroy() end)
					table.remove(hitboxParts, i)
				end
			end
		end
		update()
		local clock = 0
		hitboxConnection = RunService.Heartbeat:Connect(function(dt)
			clock = clock + dt
			if clock < 0.25 then return end
			clock = 0
			update()
		end)
		return true
	end
	if hitboxConnection then
		hitboxConnection:Disconnect()
		hitboxConnection = nil
	end
	clearHitboxes()
	return true
end

local knockConnection = nil
local function setAntiKnockback(on)
	if on then
		if not humanoid() then return false, "no character" end
		if knockConnection then knockConnection:Disconnect() end
		knockConnection = RunService.Heartbeat:Connect(function()
			local root, hum = rootPart(), humanoid()
			if not root or not hum then return end
			local velocity = root.AssemblyLinearVelocity
			local flat = Vector3.new(velocity.X, 0, velocity.Z)
			local limit = math.max(hum.WalkSpeed, 16) * 1.25
			if flat.Magnitude > limit then
				local keep = flat.Unit * limit
				root.AssemblyLinearVelocity = Vector3.new(keep.X, velocity.Y, keep.Z)
			end
		end)
		return true
	end
	if knockConnection then
		knockConnection:Disconnect()
		knockConnection = nil
	end
	return true
end

local throwConnection = nil
local function setPlayerThrow(on)
	if on then
		if not resolveCommunicate() then return false, "no Communicate remote" end
		if throwConnection then throwConnection:Disconnect() end
		local clock = 0.8
		throwConnection = RunService.Heartbeat:Connect(function(dt)
			clock = clock + dt
			if clock < 0.8 then return end
			clock = 0
			local target = targets(20)[1]
			if target then
				face(target.root.Position)
				sendCommand("Throw")
			end
		end)
		return true
	end
	if throwConnection then
		throwConnection:Disconnect()
		throwConnection = nil
	end
	return true
end

-- Player
local function setWalkSpeed(value)
	local hum = humanoid()
	if not hum then return false, "no character" end
	hum.WalkSpeed = value
	return true
end
local function setJumpPower(value)
	local hum = humanoid()
	if not hum then return false, "no character" end
	hum.UseJumpPower = true
	hum.JumpPower = value
	return true
end

local jumpConnection = nil
local function setInfiniteJump(on)
	if on then
		if jumpConnection then jumpConnection:Disconnect() end
		jumpConnection = UserInputService.JumpRequest:Connect(function()
			local hum = humanoid()
			if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
		end)
		return true
	end
	if jumpConnection then
		jumpConnection:Disconnect()
		jumpConnection = nil
	end
	return true
end

local flyConnection = nil
local FLY_SPEED = 40
local function setFly(on)
	if on then
		local hum = humanoid()
		if not hum or not rootPart() then return false, "no character" end
		if flyConnection then flyConnection:Disconnect() end
		hum.PlatformStand = true
		flyConnection = RunService.RenderStepped:Connect(function(dt)
			local part, body = rootPart(), humanoid()
			if not part or not body then return end
			if part.AssemblyLinearVelocity.Magnitude > 0.1 then
				part.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
			end
			local move = body.MoveDirection
			if move.Magnitude > 0.05 then
				part.CFrame = part.CFrame + move.Unit * FLY_SPEED * dt
			end
		end)
		return true
	end
	if flyConnection then
		flyConnection:Disconnect()
		flyConnection = nil
	end
	local hum = humanoid()
	if hum then hum.PlatformStand = false end
	return true
end

local noclipConnection, noclipSaved = nil, {}
local function setNoclip(on)
	if on then
		if not character() then return false, "no character" end
		if noclipConnection then noclipConnection:Disconnect() end
		noclipSaved = {}
		local function apply()
			local char = character()
			if not char then return end
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") then
					if noclipSaved[part] == nil then noclipSaved[part] = part.CanCollide end
					part.CanCollide = false
				end
			end
		end
		apply()
		local clock = 0
		noclipConnection = RunService.Heartbeat:Connect(function(dt)
			clock = clock + dt
			if clock < 0.2 then return end
			clock = 0
			apply()
		end)
		return true
	end
	if noclipConnection then
		noclipConnection:Disconnect()
		noclipConnection = nil
	end
	for part, canCollide in pairs(noclipSaved) do
		pcall(function() part.CanCollide = canCollide end)
	end
	noclipSaved = {}
	return true
end

local function resetCharacter()
	local hum = humanoid()
	if not hum then return false, "no character" end
	hum.Health = 0
	return true, "Character reset"
end

-- Visuals
local espConnection, espGuis = nil, {}
local function clearEsp()
	for char, entry in pairs(espGuis) do
		pcall(function() entry.gui:Destroy() end)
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
	if not H.headerStats then return end
	if H.flags.fps then
		H.headerStats.Text = "FPS " .. tostring(H.fps or 0) .. "  PING " .. tostring(pingMs())
	else
		H.headerStats.Text = ""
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
	H.toastFrame.Text = tostring(text)
	H.toastFrame.Visible = true
	H.toastFrame.TextTransparency = 0.2
	tween(H.toastFrame, 0.12, { TextTransparency = 0 })
	task.delay(2.5, function()
		if token ~= toastToken or not H.toastFrame then return end
		H.toastFrame.Text = ""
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
	{ name = "Player", rows = {
		{ name = "Walk Speed", kind = "stepper", min = 16, max = 200, step = 2, default = 16, apply = setWalkSpeed },
		{ name = "Jump Power", kind = "stepper", min = 50, max = 300, step = 5, default = 50, apply = setJumpPower },
		{ name = "Infinite Jump", kind = "toggle", setter = setInfiniteJump },
		{ name = "Fly (40 speed)", kind = "toggle", setter = setFly },
		{ name = "Noclip", kind = "toggle", setter = setNoclip },
		{ name = "Reset Character", kind = "action", actionText = "Reset", action = resetCharacter },
	} },
	{ name = "Visuals", rows = {
		{ name = "Player ESP", kind = "toggle", setter = setEsp },
		{ name = "Fullbright", kind = "toggle", setter = setFullbright },
		{ name = "FPS + Ping (header)", kind = "toggle", setter = setStats, default = true },
	} },
	{ name = "Utility", rows = {
		{ name = "Pickup", kind = "action", actionText = "Send", action = function() return sendCommand("Pickup") end },
		{ name = "Teleport To VC", kind = "action", actionText = "Send", action = function() return sendCommand("TeleportToVC") end },
		{ name = "Teleport target", kind = "dropdown", values = playerNames, onPick = function(index) H.flags.target = index end },
		{ name = "Teleport to player", kind = "action", actionText = "Go", action = teleportToPlayer },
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
local CONTROL_WIDTH = { toggle = 52, slider = 150, stepper = 132, dropdown = 140, action = 88, chip = 88 }

-- Controls
local function toggleVisual(entry, holder)
	local trackFrame = new("Frame", {
		BackgroundColor3 = C.hover, BorderSizePixel = 0,
		Position = udim(0, 8), Size = udim(52, 28),
	}, holder)
	corner(trackFrame, 14)
	local knob = new("Frame", {
		BackgroundColor3 = C.sub, BorderSizePixel = 0,
		Position = udim(3, 3), Size = udim(22, 22),
	}, trackFrame)
	corner(knob, 11)
	entry.track = trackFrame
	entry.set = function(on)
		entry.on = on and true or false
		tween(trackFrame, 0.14, { BackgroundColor3 = entry.on and C.accent or C.hover })
		tween(knob, 0.14, {
			Position = udim(entry.on and 27 or 3, 3),
			BackgroundColor3 = entry.on and C.text or C.sub,
		})
	end
end

local function sliderVisual(entry, holder, spec)
	local valueLabel = label(holder, tostring(spec.default), udim(0, 4), udim(44, 44), C.text, 12)
	valueLabel.TextXAlignment = Enum.TextXAlignment.Center
	local hit = new("TextButton", {
		AutoButtonColor = false, Text = "", BackgroundTransparency = 1,
		BorderSizePixel = 0, Position = udim(48, 0), Size = udim(100, 44),
	}, holder)
	local rail = new("Frame", {
		BackgroundColor3 = C.root, BorderSizePixel = 0,
		Position = udim(0, 17), Size = udim(100, 10),
	}, hit)
	corner(rail, 5)
	local fill = new("Frame", { BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = udim(0, 10) }, rail)
	corner(fill, 5)
	local knob = new("Frame", {
		BackgroundColor3 = C.text, BorderSizePixel = 0,
		Position = udim(0, -4), Size = udim(14, 18),
	}, rail)
	corner(knob, 7)
	local function paint(value)
		local span = spec.max - spec.min
		local ratio = 0
		if span > 0 then ratio = clamp((value - spec.min) / span, 0, 1) end
		local x = math.floor(ratio * 100 + 0.5)
		valueLabel.Text = tostring(math.floor(value + 0.5))
		fill.Size = udim(x, 10)
		knob.Position = udim(clamp(x - 7, -7, 93), -4)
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
end

local function stepperVisual(entry, holder, spec)
	local minus = button(holder, udim(0, 0), udim(40, 44), C.root, 8)
	local minusText = label(minus, "-", UDim2.new(1, 0, 1, 0), udim(0, 0), C.text, 20)
	minusText.TextXAlignment = Enum.TextXAlignment.Center
	local valueLabel = label(holder, tostring(spec.default), udim(40, 0), udim(52, 44), C.text, 12)
	valueLabel.TextXAlignment = Enum.TextXAlignment.Center
	local plus = button(holder, udim(92, 0), udim(40, 44), C.root, 8)
	local plusText = label(plus, "+", UDim2.new(1, 0, 1, 0), udim(0, 0), C.text, 20)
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
	local pick = button(holder, udim(0, 0), udim(140, 44), C.root, 8)
	local text = label(pick, "", udim(10, 0), UDim2.new(1, -20, 1, 0), C.text, 12)
	local function refresh()
		values = spec.values()
		index = clamp(index, 1, #values)
		text.Text = "v " .. tostring(values[index])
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
	local action = button(holder, udim(0, 0), udim(CONTROL_WIDTH.action, 44), C.accent, 8, 0.15)
	local text = label(action, spec.actionText or "Go", UDim2.new(1, 0, 1, 0), udim(0, 0), C.text, 12)
	text.TextXAlignment = Enum.TextXAlignment.Center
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
end

local function chipVisual(entry, holder, spec)
	local chip = new("Frame", { BackgroundColor3 = C.root, BorderSizePixel = 0, Size = udim(88, 44) }, holder)
	corner(chip, 8)
	local text = label(chip, spec.value(), UDim2.new(1, 0, 1, 0), udim(0, 0), C.sub, 12)
	text.TextXAlignment = Enum.TextXAlignment.Center
	entry.set = function() text.Text = spec.value() end
end

local CONTROL_BUILDERS = {
	toggle = toggleVisual, slider = sliderVisual, stepper = stepperVisual,
	dropdown = dropdownVisual, action = actionVisual, chip = chipVisual,
}

local function addRow(card, y, spec, tabName)
	local kind = spec.kind
	local width = CONTROL_WIDTH[kind] or 88
	local row = new("TextButton", {
		AutoButtonColor = false, Text = "", BackgroundColor3 = C.hover,
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = udim(8, y), Size = UDim2.new(1, -16, 0, ROW_H),
	}, card)
	corner(row, 8)
	base[row] = 1
	label(row, spec.name, UDim2.new(1, -(width + 32), 0, 44), udim(10, 6), C.text, 14)
	local holder = new("Frame", {
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = UDim2.new(1, -(width + 8), 0, 6), Size = udim(width, 44),
	}, row)
	local entry = { name = spec.name, tab = tabName, kind = kind, frame = row, on = false }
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
	return entry
end

-- Icons: five shapes drawn from Frames
local function icon(kind, holder, color)
	local parts = {}
	local function piece(x, y, w, h, radius, rotation, tone)
		local frame = new("Frame", {
			BackgroundColor3 = tone or color, BorderSizePixel = 0,
			Position = udim(x, y), Size = udim(w, h),
		}, holder)
		if rotation then frame.Rotation = rotation end
		if radius and radius > 0 then corner(frame, radius) end
		parts[#parts + 1] = { frame = frame, fixed = tone ~= nil }
	end
	if kind == "combat" then
		piece(9, 1, 3, 14, 1, 45)
		piece(5, 11, 10, 2, 1, 45)
	elseif kind == "player" then
		piece(6, 2, 8, 8, 4)
		piece(4, 12, 12, 6, 3)
	elseif kind == "visuals" then
		piece(3, 6, 14, 8, 4)
		piece(8, 8, 4, 4, 2, nil, C.card)
	elseif kind == "utility" then
		piece(4, 7, 12, 9, 2)
		piece(7, 4, 6, 3, 1)
	else
		piece(6, 6, 8, 8, 2)
		piece(9, 1, 2, 4, 1)
		piece(9, 15, 2, 4, 1)
		piece(1, 9, 4, 2, 1)
		piece(15, 9, 4, 2, 1)
	end
	return function(newColor)
		for _, part in ipairs(parts) do
			if not part.fixed then part.frame.BackgroundColor3 = newColor end
		end
	end
end

-- Tabs
local function selectTab(index)
	local tab = H.tabs[index]
	if not tab then return end
	H.active = index
	for i, item in ipairs(H.tabs) do
		local active = i == index
		item.bar.Visible = active
		base[item.button] = active and 0.86 or 0
		tween(item.button, 0.12, {
			BackgroundColor3 = active and C.accent or C.card,
			BackgroundTransparency = active and 0.86 or 0,
		})
		item.paint(active and C.accent or C.sub)
		item.text.TextColor3 = active and C.accent or C.sub
		for _, card in ipairs(item.cards) do card.frame.Visible = active end
	end
	H.canvas = tab.canvas[H.twoColumns and 2 or 1]
	if H.body then
		H.body.CanvasSize = udim(0, H.canvas)
		H.body.CanvasPosition = Vector2.new(0, 0)
	end
	H.activeTab = tab
end

local function applyMode(twoColumns)
	H.twoColumns = twoColumns
	local mode = twoColumns and 2 or 1
	for _, tab in ipairs(H.tabs) do
		for index, card in ipairs(tab.cards) do
			local rect = card.layout[mode][index]
			card.frame.Position = rect.position
			card.frame.Size = rect.size
		end
	end
	selectTab(H.active)
end

-- Layout: all card maths in one function. Card height = 40 + rows*56 + 12.
local function chunkRows(rows)
	local chunks, current = {}, {}
	for _, spec in ipairs(rows) do
		current[#current + 1] = spec
		if #current == 3 then
			chunks[#chunks + 1] = current
			current = {}
		end
	end
	if #current > 0 then chunks[#chunks + 1] = current end
	return chunks
end

local function layoutChunks(chunks)
	local layouts, canvases = { {}, {} }, { 0, 0 }
	for mode = 1, 2 do
		local twoColumns = mode == 2
		local columnY = { GAP, GAP }
		for index, chunk in ipairs(chunks) do
			local height = CARD_TOP + #chunk * ROW_H + CARD_PAD
			local column = 1
			if twoColumns and index % 2 == 0 then column = 2 end
			local y = columnY[column]
			local position, size
			if twoColumns then
				position = UDim2.new(column == 1 and 0 or 0.5, 0, 0, y)
				size = UDim2.new(0.5, -6, 0, height)
			else
				position = udim(0, y)
				size = UDim2.new(1, 0, 0, height)
			end
			layouts[mode][index] = { position = position, size = size, y = y, height = height, column = column }
			columnY[column] = y + height + GAP
		end
		canvases[mode] = math.max(columnY[1], columnY[2])
	end
	return layouts, canvases
end

local function buildTabCard(parent, tab, chunk, rect, cardIndex, visible)
	local cardFrame = new("Frame", {
		BackgroundColor3 = C.card, BorderSizePixel = 0,
		Position = rect.position, Size = rect.size, Visible = visible,
	}, parent)
	corner(cardFrame, 12)
	outline(cardFrame)
	local title = tab.name
	if cardIndex > 1 then title = tab.name .. " " .. tostring(cardIndex) end
	local heading = label(cardFrame, string.upper(title), UDim2.new(1, -24, 0, CARD_TOP), udim(12, 0), C.sub, 11)
	heading.Font = Enum.Font.GothamBold
	for rowIndex, spec in ipairs(chunk) do
		local ok, err = pcall(addRow, cardFrame, CARD_TOP + (rowIndex - 1) * ROW_H, spec, tab.name)
		if not ok then fail(spec.name or "row", err) end
	end
	return cardFrame
end

-- Window parts
local function makeGui()
	local parent = CoreGuiService or (LP and LP:FindFirstChildOfClass("PlayerGui"))
	local gui = Instance.new("ScreenGui")
	gui.Name = "MobileHub"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent
	return gui
end

local function buildHeader(root)
	local header = new("Frame", { BackgroundColor3 = C.card, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, HEADER_H) }, root)
	corner(header, 14)
	local title = label(header, "FIAS HUB", udim(12, 0), udim(76, HEADER_H), C.text, 13)
	title.Font = Enum.Font.GothamBold
	H.headerStats = label(header, "", UDim2.new(1, -232, 0, HEADER_H), udim(120, 0), C.sub, 11)
	H.headerStats.TextXAlignment = Enum.TextXAlignment.Right
	local close = button(header, UDim2.new(1, -48, 0, 3), udim(40, 40), C.hover, 10)
	local bar1 = new("Frame", { BackgroundColor3 = C.text, BorderSizePixel = 0, Position = udim(13, 19), Size = udim(14, 2) }, close)
	bar1.Rotation = 45
	local bar2 = new("Frame", { BackgroundColor3 = C.text, BorderSizePixel = 0, Position = udim(13, 19), Size = udim(14, 2) }, close)
	bar2.Rotation = -45
	close.Activated:Connect(function() H.destroy() end)
	local minimize = button(header, UDim2.new(1, -92, 0, 3), udim(40, 40), C.hover, 10)
	new("Frame", { BackgroundColor3 = C.text, BorderSizePixel = 0, Position = udim(12, 19), Size = udim(16, 2) }, minimize)
	minimize.Activated:Connect(function()
		H.root.Visible = false
		H.restore.Visible = true
	end)
end

local function buildBody(root)
	H.body = new("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = udim(PAD, HEADER_H), Size = UDim2.new(1, -PAD * 2, 1, -(HEADER_H + TABBAR_H)),
		CanvasSize = udim(0, 0), ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.sub, ClipsDescendants = true,
	}, root)
end

local function buildTabBar(root, rootWidth)
	local bar = new("Frame", {
		BackgroundColor3 = C.card, BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -TABBAR_H), Size = UDim2.new(1, 0, 0, TABBAR_H),
	}, root)
	corner(bar, 14)
	new("Frame", { BackgroundColor3 = C.white, BackgroundTransparency = 0.92, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1) }, bar)
	local row = new("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0,
		Position = udim(0, 1), Size = UDim2.new(1, 0, 1, -1),
		CanvasSize = udim(0, 0), ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarThickness = 0, ClipsDescendants = true,
	}, bar)
	H.tabRow = row
	local tabWidth = math.floor(rootWidth / 5)
	local scroll = tabWidth < 60
	if scroll then
		tabWidth = 60
		row.CanvasSize = udim(tabWidth * 5, TAB_H)
	else
		row.CanvasSize = udim(0, TAB_H)
	end
	local icons = { "combat", "player", "visuals", "utility", "settings" }
	for index, tab in ipairs(TABS) do
		local size, position, accentSize
		if scroll then
			size, position = udim(tabWidth, TAB_H), udim((index - 1) * tabWidth, 0)
			accentSize = udim(tabWidth, 3)
		else
			size, position = UDim2.new(0.2, 0, 0, TAB_H), UDim2.new((index - 1) * 0.2, 0, 0, 0)
			accentSize = UDim2.new(0.2, 0, 0, 3)
		end
		local tabButton = button(row, position, size, C.card, 0)
		local accentBar = new("Frame", {
			BackgroundColor3 = C.accent, BorderSizePixel = 0, Size = accentSize, Visible = false,
		}, tabButton)
		local iconHolder = new("Frame", {
			BackgroundTransparency = 1, BorderSizePixel = 0,
			Position = UDim2.new(0.5, -10, 0, 12), Size = udim(20, 20),
		}, tabButton)
		local paintIcon = icon(icons[index], iconHolder, C.sub)
		local text = label(tabButton, tab.name, UDim2.new(1, 0, 0, 14), udim(0, 37), C.sub, 10)
		text.TextXAlignment = Enum.TextXAlignment.Center
		tabButton.Activated:Connect(function()
			flash(tabButton)
			selectTab(index)
		end)
		H.tabs[index] = {
			name = tab.name, button = tabButton, bar = accentBar, text = text,
			paint = paintIcon, cards = {}, canvas = { 0, 0 }, rows = 0,
		}
	end
end

local function buildToast(root)
	local toastFrame = new("TextLabel", {
		BackgroundColor3 = C.card, BorderSizePixel = 0, Text = "", TextSize = 12,
		Font = Enum.Font.GothamMedium, TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd,
		Position = UDim2.new(0, PAD, 1, -(TABBAR_H + TOAST_H + 4)),
		Size = UDim2.new(1, -PAD * 2, 0, TOAST_H), Visible = false,
	}, root)
	corner(toastFrame, 8)
	outline(toastFrame)
	H.toastFrame = toastFrame
end

local function buildRestore(gui)
	local restore = button(gui, udim(12, 160), udim(44, 44), C.accent, 22, 0.05)
	new("Frame", { BackgroundColor3 = C.text, BorderSizePixel = 0, Position = udim(13, 15), Size = udim(18, 2) }, restore)
	new("Frame", { BackgroundColor3 = C.text, BorderSizePixel = 0, Position = udim(13, 22), Size = udim(12, 2) }, restore)
	restore.Visible = false
	local dragging, moved, lastX, lastY = false, 0, 0, 0
	restore.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging, moved = true, 0
			lastX, lastY = input.Position.X, input.Position.Y
		end
	end)
	restore.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement then
			local dx, dy = input.Position.X - lastX, input.Position.Y - lastY
			lastX, lastY = input.Position.X, input.Position.Y
			moved = moved + math.abs(dx) + math.abs(dy)
			local x = clamp(restore.Position.X.Offset + dx, 0, math.max(0, H.gui.AbsoluteSize.X - 44))
			local y = clamp(restore.Position.Y.Offset + dy, 0, math.max(0, H.gui.AbsoluteSize.Y - 44))
			restore.Position = udim(x, y)
		end
	end)
	track(UserInputService.InputEnded:Connect(function(input)
		if not dragging then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
			if moved < 6 then
				H.root.Visible = true
				restore.Visible = false
			end
		end
	end))
	H.restore = restore
end

-- Build
local function build(width)
	H.destroy()
	local gui = makeGui()
	local root = new("Frame", {
		BackgroundColor3 = C.root, BorderSizePixel = 0,
		Position = udim(PAD, PAD), Size = UDim2.new(1, -PAD * 2, 1, -PAD * 2),
	}, gui)
	corner(root, 14)
	outline(root)
	H.gui, H.root = gui, root
	H.rootWidth = width or root.AbsoluteSize.X
	H.twoColumns = H.rootWidth > TWO_COLUMN_MIN

	buildHeader(root)
	buildBody(root)
	buildTabBar(root, H.rootWidth)
	buildToast(root)
	buildRestore(gui)

	for index, tab in ipairs(TABS) do
		local ok, err = pcall(function()
			local chunks = chunkRows(tab.rows)
			local layouts, canvases = layoutChunks(chunks)
			local entry = H.tabs[index]
			entry.canvas = canvases
			entry.rows = 0
			for cardIndex, chunk in ipairs(chunks) do
				local frame = buildTabCard(H.body, tab, chunk, layouts[1][cardIndex], cardIndex, index == 1)
				entry.cards[cardIndex] = { frame = frame, chunk = chunk, layout = layouts }
				entry.rows = entry.rows + #chunk
			end
		end)
		if not ok then fail(tab.name, err) end
	end
	applyMode(H.twoColumns)

	local total = 0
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
	H.gui, H.root, H.body, H.tabRow, H.toastFrame, H.restore, H.headerStats = nil, nil, nil, nil, nil, nil, nil
	H.tabs, H.rows, H.errors = {}, {}, {}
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
