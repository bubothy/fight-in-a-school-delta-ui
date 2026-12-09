		shape(math.floor(size * 0.15), mid - 1, math.max(4, math.floor(size * 0.32)), 2, 1)
		shape(math.floor(size * 0.53), mid - 1, math.max(4, math.floor(size * 0.32)), 2, 1)
	elseif kind == "chevron" then
		shape(mid - 4, mid - 4, 2, math.max(4, math.floor(size * 0.42)), 1, -45)
		shape(mid + 2, mid - 4, 2, math.max(4, math.floor(size * 0.42)), 1, 45)
	else
		local dot = math.max(3, math.floor(size * 0.22))
		local gap = math.max(2, math.floor(size * 0.12))
		local start = math.floor((size - dot * 2 - gap) / 2)
		shape(start, start, dot, dot, 1)
		shape(start + dot + gap, start, dot, dot, 1)
		shape(start, start + dot + gap, dot, dot, 1)
		shape(start + dot + gap, start + dot + gap, dot, dot, 1)
	end
	return holder, function(newColor)
		for _, piece in ipairs(pieces) do piece.BackgroundColor3 = newColor end
		for _, stroke in ipairs(strokes) do stroke.Color = newColor end
	end
end

-- One icon slot. An ImageLabel when icons.lua gave an id and the image loaded,
-- else the drawn icon in the same place, so a slot is never empty.
local function iconWidget(parent, kind, size, color, position)
	local holder = new("Frame", {
		Name = "Icon", BackgroundTransparency = 1, BorderSizePixel = 0,
		Size = udim(size, size), Position = position or udim(0, 0),
	}, parent)
	local icons = _G.MOBILE_ICONS
	local id = nil
	if type(icons) == "table" then id = tonumber(icons[kind]) end
	if id and ContentProvider then
		local image = new("ImageLabel", {
			Name = "Glyph", BackgroundTransparency = 1, BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 1, 0), Position = udim(0, 0),
			Image = "rbxassetid://" .. tostring(math.floor(id)),
			ScaleType = Enum.ScaleType.Fit, ImageColor3 = C.white,
			ImageTransparency = 0, Visible = true,
		}, holder)
		local ok = pcall(function() ContentProvider:PreloadAsync({ image }) end)
		if ok and image.IsLoaded ~= false then
			return holder, function(newColor)
				image.ImageColor3 = C.white
				image.ImageTransparency = (newColor == C.white) and 0 or 0.45
			end
		end
		image.Visible = false
		image:Destroy()
	end
	local _, drawnPaint = drawIcon(holder, kind, size, color, "Drawn")
	return holder, drawnPaint
end

local function tween(inst, time, props)
	local ok, t = pcall(function()
		return TweenService:Create(inst, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	end)
	if ok and t then t:Play() end
end

local function addTint(fn)
	H.tints[#H.tints + 1] = fn
end

local base = setmetatable({}, { __mode = "k" })

local function flash(btn)
	local from = base[btn]
	if from == nil then from = 0 end
	btn.BackgroundTransparency = clamp(from + 0.45, 0, 0.95)
	tween(btn, 0.15, { BackgroundTransparency = from })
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