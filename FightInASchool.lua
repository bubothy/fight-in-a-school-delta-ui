--[[
	FightInASchool.lua
	Example script for the Roblox game "Fight In A School".
	It loads DeltaUI.lua and builds the menu from the spec.

	WARNING
	I could not test this inside "Fight In A School". The remote names, hitbox
	part names and the block key are guesses. Every such spot is marked with
	"ADJUST ME". Read the README before you use it.

	Run it in Delta:
		loadstring(game:HttpGet("https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/FightInASchool.lua"))()
]]

local SCRIPT_VERSION = "1.1.0"
print("[FightInASchool] v" .. SCRIPT_VERSION .. " | Delta UI for Fight In A School")

local ENV = (getgenv and getgenv()) or _G
local REPO_RAW = "https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main"
local UI_URL = REPO_RAW .. "/DeltaUI.lua"

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer

-- ============================================================================
-- Game specific values. ADJUST ME: none of these were verified in the game.
-- ============================================================================

local GAME = {
	HitboxPartNames = { "HumanoidRootPart", "UpperTorso", "LowerTorso", "Torso", "Head" },
	AttackRemoteNames = { "attack", "swing", "melee", "hit" },
	BlockRemoteNames = { "block", "parry", "guard" },
	BlockKeyName = "F",
	FlySpeed = 55,
	DefaultWalkSpeed = 16,
	DefaultJumpPower = 50,
}

-- ============================================================================
-- Small helpers
-- ============================================================================

local function log(msg)
	warn("[FightInASchool] " .. tostring(msg))
end

local function runFeature(name, fn)
	local ok, err = pcall(fn)
	if not ok then
		log(name .. " failed: " .. tostring(err))
	end
	return ok
end

local function getChar()
	return LocalPlayer and LocalPlayer.Character
end

local function getHum()
	local char = getChar()
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
	local char = getChar()
	if not char then
		return nil
	end
	return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso")
end

local function isAlive(plr)
	if not plr or plr == LocalPlayer then
		return false
	end
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return char ~= nil and hum ~= nil and hum.Health > 0
end

local Settings = {
	TeamCheck = false,
	Tracers = false,
	ESPDistance = 600,
	ESPColor = Color3.fromRGB(47, 127, 246),
}

local function teamOk(plr)
	if not Settings.TeamCheck then
		return true
	end
	if not LocalPlayer.Team then
		return true
	end
	return plr.Team ~= LocalPlayer.Team
end

local function findRemotes(patterns)
	local out = {}
	pcall(function()
		for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
			if obj:IsA("RemoteEvent") then
				local lower = string.lower(obj.Name)
				for _, pat in ipairs(patterns) do
					if string.find(lower, string.lower(pat), 1, true) then
						table.insert(out, obj)
						break
					end
				end
			end
		end
	end)
	return out
end

local function httpBody(url)
	local fn = (syn and syn.request) or (http and http.request) or http_request or request
	if not fn then
		return nil
	end
	local ok, res = pcall(fn, { Url = url, Method = "GET" })
	if ok and type(res) == "table" and res.Body then
		return res.Body
	end
	return nil
end

-- ============================================================================
-- Load the UI library
-- ============================================================================

-- Remove the menu of an earlier run before anything else happens.
local function purgeOldMenu()
	local parents = {}
	pcall(function()
		if type(gethui) == "function" then
			table.insert(parents, gethui())
		end
	end)
	pcall(function()
		table.insert(parents, game:GetService("CoreGui"))
	end)
	if LocalPlayer then
		pcall(function()
			table.insert(parents, LocalPlayer:FindFirstChildOfClass("PlayerGui"))
		end)
	end
	for _, parent in ipairs(parents) do
		if parent then
			pcall(function()
				for _, obj in ipairs(parent:GetChildren()) do
					if obj.Name == "FightInASchoolUI" then
						obj:Destroy()
					end
				end
			end)
		end
	end
end

-- On-screen card for the case where the library cannot be downloaded.
local function screenMessage(title, lines)
	pcall(function()
		local parent = nil
		pcall(function()
			if type(gethui) == "function" then
				parent = gethui()
			end
		end)
		if not parent then
			pcall(function()
				parent = game:GetService("CoreGui")
			end)
		end
		if not parent and LocalPlayer then
			parent = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		end
		if not parent then
			return
		end
		local old = nil
		pcall(function()
			old = parent:FindFirstChild("FightInASchoolNotice")
		end)
		if old then
			pcall(function()
				old:Destroy()
			end)
		end
		local body = {}
		for _, line in ipairs(lines or {}) do
			table.insert(body, tostring(line))
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "FightInASchoolNotice"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 1000
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		local card = Instance.new("Frame")
		card.AnchorPoint = Vector2.new(0.5, 0.5)
		card.Position = UDim2.new(0.5, 0, 0.5, 0)
		card.Size = UDim2.fromOffset(380, 136)
		card.BackgroundColor3 = Color3.fromRGB(22, 24, 28)
		card.BackgroundTransparency = 0.06
		card.BorderSizePixel = 0
		card.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 14)
		corner.Parent = card
		local border = Instance.new("UIStroke")
		border.Color = Color3.fromRGB(240, 82, 82)
		border.Thickness = 1
		border.Transparency = 0.35
		border.Parent = card
		local heading = Instance.new("TextLabel")
		heading.BackgroundTransparency = 1
		heading.Size = UDim2.new(1, -32, 0, 22)
		heading.Position = UDim2.fromOffset(16, 12)
		heading.Font = Enum.Font.GothamBold
		heading.Text = tostring(title)
		heading.TextColor3 = Color3.fromRGB(242, 244, 247)
		heading.TextSize = 14
		heading.TextXAlignment = Enum.TextXAlignment.Left
		heading.Parent = card
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Size = UDim2.new(1, -32, 0, 86)
		text.Position = UDim2.fromOffset(16, 38)
		text.Font = Enum.Font.Gotham
		text.Text = table.concat(body, "\n")
		text.TextColor3 = Color3.fromRGB(154, 160, 166)
		text.TextSize = 11
		text.TextWrapped = true
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.TextYAlignment = Enum.TextYAlignment.Top
		text.Parent = card
		local okParent = pcall(function()
			gui.Parent = parent
		end)
		if not okParent then
			pcall(function()
				gui.Parent = LocalPlayer:WaitForChild("PlayerGui", 5)
			end)
		end
	end)
end

local function httpGet(url)
	if type(loadstring) ~= "function" then
		return nil, "This executor has no loadstring"
	end
	local ok, body = pcall(function()
		return game:HttpGet(url, true)
	end)
	if ok and type(body) == "string" and #body > 200 then
		return body
	end
	if ok then
		return nil, "The download was empty or too short"
	end
	return nil, tostring(body)
end

local function loadDelta()
	local existing = ENV.DeltaUIInstance
	if type(existing) == "table" and type(existing.CreateWindow) == "function" then
		return existing, "already loaded"
	end
	local source, fetchErr = httpGet(UI_URL)
	if not source then
		return nil, "Download failed: " .. tostring(fetchErr)
	end
	local chunk, compileErr = loadstring(source)
	if not chunk then
		return nil, "The library does not compile: " .. tostring(compileErr)
	end
	local ok, lib = pcall(chunk)
	if not ok then
		return nil, "The library crashed on load: " .. tostring(lib)
	end
	if type(lib) ~= "table" or type(lib.CreateWindow) ~= "function" then
		return nil, "The file is not the DeltaUI library"
	end
	return lib, "downloaded from GitHub"
end

purgeOldMenu()

if type(ENV.FightInASchoolStop) == "function" then
	pcall(ENV.FightInASchoolStop)
end

local Delta, loadHow = loadDelta()
if not Delta then
	log("DeltaUI not available: " .. tostring(loadHow))
	screenMessage("Fight In A School - Delta UI", {
		"The menu library could not be loaded.",
		tostring(loadHow),
		"Use an executor with HttpGet, or run DeltaUI.lua by hand.",
		UI_URL,
	})
	return
end

print("[FightInASchool] DeltaUI " .. tostring(Delta.Version or "?") .. " (" .. tostring(loadHow) .. ")")

-- ============================================================================
-- Target picking
-- ============================================================================

local Combat = {
	TargetMode = "Nearest",
	ReachValue = 6,
	ReachActive = false,
	HitboxActive = false,
	HitboxScale = 1.8,
	savedSizes = {},
}

Combat.Hitbox = {}
Combat.Reach = {}
Combat.AutoParry = {}
Combat.AutoDodge = {}
Combat.SilentAim = {}

local function mouseLocation()
	return UIS:GetMouseLocation()
end

local function rootOf(plr)
	local char = plr and plr.Character
	return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
end

function Combat.FindTarget()
	local myRoot = getRoot()
	if not myRoot then
		return nil, math.huge
	end
	local cam = workspace.CurrentCamera
	local mouse = mouseLocation()
	local best, bestScore = nil, math.huge
	for _, plr in ipairs(Players:GetPlayers()) do
		if isAlive(plr) and teamOk(plr) then
			local root = rootOf(plr)
			local char = plr.Character
			if root then
				local hum = char:FindFirstChildOfClass("Humanoid")
				local score = nil
				if Combat.TargetMode == "Lowest Health" then
					score = hum and hum.Health or math.huge
				elseif Combat.TargetMode == "Mouse" then
					local head = char:FindFirstChild("Head") or root
					local ok, point = pcall(function()
						return cam:WorldToViewportPoint(head.Position)
					end)
					if ok and point and point.Z > 0 then
						score = (Vector2.new(point.X, point.Y) - mouse).Magnitude
					end
				else
					score = (root.Position - myRoot.Position).Magnitude
				end
				if score and score < bestScore then
					bestScore = score
					best = plr
				end
			end
		end
	end
	return best, bestScore
end

-- ============================================================================
-- Combat features
-- ============================================================================

-- Hitbox Expander: scales the local hitbox parts. The server must accept the
-- larger parts for this to help. ADJUST ME: part names and scale.
function Combat.Hitbox.Start()
	local char = getChar()
	if not char then
		error("no character")
	end
	Combat.savedSizes = {}
	for _, name in ipairs(GAME.HitboxPartNames) do
		local part = char:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			Combat.savedSizes[part] = part.Size
			part.Size = part.Size * Combat.HitboxScale
		end
	end
	Combat.HitboxActive = true
	if Combat.HitboxConn then
		pcall(function()
			Combat.HitboxConn:Disconnect()
		end)
	end
	Combat.HitboxConn = LocalPlayer.CharacterAdded:Connect(function()
		task.wait(0.8)
		if Combat.HitboxActive then
			Combat.savedSizes = {}
			local newChar = getChar()
			for _, name in ipairs(GAME.HitboxPartNames) do
				local part = newChar and newChar:FindFirstChild(name)
				if part and part:IsA("BasePart") then
					Combat.savedSizes[part] = part.Size
					part.Size = part.Size * Combat.HitboxScale
				end
			end
		end
	end)
end

function Combat.Hitbox.Stop()
	for part, size in pairs(Combat.savedSizes) do
		pcall(function()
			if part.Parent then
				part.Size = size
			end
		end)
	end
	Combat.savedSizes = {}
	Combat.HitboxActive = false
	if Combat.HitboxConn then
		pcall(function()
			Combat.HitboxConn:Disconnect()
		end)
		Combat.HitboxConn = nil
	end
end

-- Reach: stretches the tool handle. ADJUST ME: if the game checks range on the
-- server, you must change the attack remote arguments instead.
function Combat.ApplyReach(v)
	Combat.ReachValue = v
	Combat.ReachActive = true
	local char = getChar()
	local tool = char and char:FindFirstChildOfClass("Tool")
	local handle = tool and tool:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		if Combat.handlePart ~= handle then
			Combat.handlePart = handle
			Combat.handleSize = handle.Size
		end
		local base = Combat.handleSize
		local factor = math.clamp(v / 6, 0.5, 6)
		handle.Size = Vector3.new(base.X, base.Y, base.Z * factor)
	end
end

function Combat.Reach.Start()
	Combat.ReachActive = true
	Combat.ApplyReach(Combat.ReachValue)
end

function Combat.Reach.Stop()
	Combat.ReachActive = false
	if Combat.handlePart then
		pcall(function()
			if Combat.handlePart.Parent and Combat.handleSize then
				Combat.handlePart.Size = Combat.handleSize
			end
		end)
	end
	Combat.handlePart = nil
	Combat.handleSize = nil
end

-- Block helper. ADJUST ME: the game may use a remote, a tool, or a key.
function Combat.Block()
	for _, remote in ipairs(findRemotes(GAME.BlockRemoteNames)) do
		pcall(function()
			remote:FireServer()
		end)
	end
	pcall(function()
		local vim = game:GetService("VirtualInputManager")
		vim:SendKeyEvent(true, GAME.BlockKeyName, false, game)
		task.wait(0.05)
		vim:SendKeyEvent(false, GAME.BlockKeyName, false, game)
	end)
end

-- Auto-Parry: blocks when a hostile player is close and looks at you.
function Combat.AutoParry.Start()
	Combat.ParryActive = true
	if Combat.ParryConn then
		pcall(function()
			Combat.ParryConn:Disconnect()
		end)
	end
	Combat.ParryConn = RunService.Heartbeat:Connect(function()
		if not Combat.ParryActive then
			return
		end
		local root, hum = getRoot(), getHum()
		if not root or not hum or hum.Health <= 0 then
			return
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if isAlive(plr) and teamOk(plr) then
				local eroot = rootOf(plr)
				if eroot and (eroot.Position - root.Position).Magnitude < 14 then
					local dir = (root.Position - eroot.Position)
					if dir.Magnitude > 0.1 and eroot.CFrame.LookVector:Dot(dir.Unit) > 0.45 then
						pcall(Combat.Block)
						break
					end
				end
			end
		end
	end)
end

function Combat.AutoParry.Stop()
	Combat.ParryActive = false
	if Combat.ParryConn then
		pcall(function()
			Combat.ParryConn:Disconnect()
		end)
		Combat.ParryConn = nil
	end
end

-- Auto-Dodge: steps sideways when a hostile player comes close.
function Combat.AutoDodge.Start()
	Combat.DodgeActive = true
	Combat.lastDodge = 0
	if Combat.DodgeConn then
		pcall(function()
			Combat.DodgeConn:Disconnect()
		end)
	end
	Combat.DodgeConn = RunService.Heartbeat:Connect(function()
		if not Combat.DodgeActive then
			return
		end
		if os.clock() - Combat.lastDodge < 0.7 then
			return
		end
		local root, hum = getRoot(), getHum()
		if not root or not hum or hum.Health <= 0 then
			return
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if isAlive(plr) and teamOk(plr) then
				local eroot = rootOf(plr)
				if eroot and (eroot.Position - root.Position).Magnitude < 10 then
					local dir = root.Position - eroot.Position
					if dir.Magnitude > 0.1 then
						Combat.lastDodge = os.clock()
						local side = Vector3.new(-dir.Unit.Z, 0, dir.Unit.X)
						pcall(function()
							hum:Move(side, false)
						end)
						task.delay(0.2, function()
							pcall(function()
								if hum.Parent then
									hum:Move(Vector3.zero, false)
								end
							end)
						end)
					end
					break
				end
			end
		end
	end)
end

function Combat.AutoDodge.Stop()
	Combat.DodgeActive = false
	if Combat.DodgeConn then
		pcall(function()
			Combat.DodgeConn:Disconnect()
		end)
		Combat.DodgeConn = nil
	end
end

-- Silent aim. ADJUST ME: a true silent aim must give the target to the game's
-- attack remote. This version locks the camera on the target while you attack,
-- which is aim assist, not server side silent aim.
function Combat.SilentAim.Start()
	Combat.AimActive = true
	Combat.attacking = false
	if Combat.AimInput then
		pcall(function()
			Combat.AimInput:Disconnect()
		end)
	end
	Combat.AimInput = UIS.InputBegan:Connect(function(input, busy)
		if busy then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			Combat.attacking = true
			task.delay(0.25, function()
				Combat.attacking = false
			end)
		end
	end)
	if Combat.AimConn then
		pcall(function()
			Combat.AimConn:Disconnect()
		end)
	end
	Combat.AimConn = RunService.RenderStepped:Connect(function()
		if not Combat.AimActive or not Combat.attacking then
			return
		end
		local cam = workspace.CurrentCamera
		local target = Combat.FindTarget()
		local char = target and target.Character
		local head = char and (char:FindFirstChild("Head") or rootOf(target))
		if not cam or not head then
			return
		end
		pcall(function()
			local goal = CFrame.lookAt(cam.CFrame.Position, head.Position)
			cam.CFrame = cam.CFrame:Lerp(goal, 0.6)
		end)
	end)
end

function Combat.SilentAim.Stop()
	Combat.AimActive = false
	if Combat.AimConn then
		pcall(function()
			Combat.AimConn:Disconnect()
		end)
		Combat.AimConn = nil
	end
	if Combat.AimInput then
		pcall(function()
			Combat.AimInput:Disconnect()
		end)
		Combat.AimInput = nil
	end
end

-- ============================================================================
-- ESP
-- ============================================================================

local ESP = { Active = false, Entries = {} }
local DrawingOK = false
do
	local ok = pcall(function()
		return Drawing.new("Line")
	end)
	DrawingOK = ok
end

local function removeEntry(plr)
	local entry = ESP.Entries[plr]
	if not entry then
		return
	end
	pcall(function()
		if entry.Billboard then
			entry.Billboard:Destroy()
		end
	end)
	pcall(function()
		if entry.Highlight then
			entry.Highlight:Destroy()
		end
	end)
	pcall(function()
		if entry.Line then
			entry.Line:Remove()
		end
	end)
	ESP.Entries[plr] = nil
end

local function addEntry(plr)
	if not ESP.Active or plr == LocalPlayer or ESP.Entries[plr] then
		return
	end
	local char = plr.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if not head then
		return
	end
	local entry = {}

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "DeltaESP"
	billboard.Adornee = head
	billboard.Size = UDim2.fromOffset(170, 54)
	billboard.StudsOffset = Vector3.new(0, 2.6, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = Settings.ESPDistance
	billboard.Parent = head

	local nameLabel = Instance.new("TextLabel")
	nameLabel.BackgroundTransparency = 1
	nameLabel.Size = UDim2.new(1, 0, 0, 16)
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.Text = plr.Name
	nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLabel.TextSize = 12
	nameLabel.TextStrokeTransparency = 0.4
	nameLabel.Parent = billboard

	local distLabel = Instance.new("TextLabel")
	distLabel.BackgroundTransparency = 1
	distLabel.Size = UDim2.new(1, 0, 0, 14)
	distLabel.Position = UDim2.new(0, 0, 0, 15)
	distLabel.Font = Enum.Font.Gotham
	distLabel.Text = ""
	distLabel.TextColor3 = Color3.fromRGB(200, 205, 212)
	distLabel.TextSize = 10
	distLabel.TextStrokeTransparency = 0.4
	distLabel.Parent = billboard

	local barBg = Instance.new("Frame")
	barBg.BackgroundColor3 = Color3.fromRGB(20, 22, 26)
	barBg.BackgroundTransparency = 0.2
	barBg.Size = UDim2.new(1, 0, 0, 4)
	barBg.Position = UDim2.new(0, 0, 0, 31)
	barBg.BorderSizePixel = 0
	barBg.Parent = billboard
	local bgCorner = Instance.new("UICorner")
	bgCorner.CornerRadius = UDim.new(1, 0)
	bgCorner.Parent = barBg

	local barFill = Instance.new("Frame")
	barFill.BackgroundColor3 = Color3.fromRGB(52, 199, 89)
	barFill.Size = UDim2.fromScale(1, 1)
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = barFill

	entry.Billboard = billboard
	entry.NameLabel = nameLabel
	entry.DistLabel = distLabel
	entry.BarFill = barFill

	pcall(function()
		local highlight = Instance.new("Highlight")
		highlight.Name = "DeltaESP"
		highlight.FillColor = Settings.ESPColor
		highlight.FillTransparency = 0.68
		highlight.OutlineColor = Settings.ESPColor
		highlight.OutlineTransparency = 0.1
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = char
		entry.Highlight = highlight
	end)

	if DrawingOK and Settings.Tracers then
		pcall(function()
			local line = Drawing.new("Line")
			line.Thickness = 1
			line.Color = Settings.ESPColor
			line.Transparency = 0.8
			line.Visible = false
			entry.Line = line
		end)
	end

	ESP.Entries[plr] = entry
end

function ESP.RefreshColors()
	for _, entry in pairs(ESP.Entries) do
		pcall(function()
			if entry.Highlight then
				entry.Highlight.FillColor = Settings.ESPColor
				entry.Highlight.OutlineColor = Settings.ESPColor
			end
			if entry.Line then
				entry.Line.Color = Settings.ESPColor
			end
		end)
	end
end

function ESP.Start()
	ESP.Active = true
	for _, plr in ipairs(Players:GetPlayers()) do
		addEntry(plr)
	end
	ESP.Added = Players.PlayerAdded:Connect(function(plr)
		plr.CharacterAdded:Connect(function()
			task.wait(1)
			addEntry(plr)
		end)
	end)
	ESP.Removing = Players.PlayerRemoving:Connect(removeEntry)
	ESP.Loop = RunService.RenderStepped:Connect(function()
		if not ESP.Active then
			return
		end
		local cam = workspace.CurrentCamera
		local myRoot = getRoot()
		for plr, entry in pairs(ESP.Entries) do
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = rootOf(plr)
			local visible = char ~= nil and hum ~= nil and hum.Health > 0 and teamOk(plr)
			if entry.Billboard then
				entry.Billboard.Enabled = visible
			end
			if entry.Highlight then
				entry.Highlight.Enabled = visible
			end
			if visible and root and myRoot then
				local dist = (root.Position - myRoot.Position).Magnitude
				if entry.DistLabel then
					entry.DistLabel.Text = string.format("%d studs", math.floor(dist))
				end
				if entry.BarFill and hum then
					entry.BarFill.Size = UDim2.fromScale(math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1), 1)
				end
				if entry.Line and cam then
					local ok, point = pcall(function()
						return cam:WorldToViewportPoint(root.Position)
					end)
					if ok and point and point.Z > 0 then
						entry.Line.From = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
						entry.Line.To = Vector2.new(point.X, point.Y)
						entry.Line.Visible = dist <= Settings.ESPDistance
					else
						entry.Line.Visible = false
					end
				end
			else
				if entry.Line then
					entry.Line.Visible = false
				end
			end
		end
	end)
end

function ESP.Stop()
	ESP.Active = false
	if ESP.Added then
		pcall(function()
			ESP.Added:Disconnect()
		end)
		ESP.Added = nil
	end
	if ESP.Removing then
		pcall(function()
			ESP.Removing:Disconnect()
		end)
		ESP.Removing = nil
	end
	if ESP.Loop then
		pcall(function()
			ESP.Loop:Disconnect()
		end)
		ESP.Loop = nil
	end
	for plr in pairs(ESP.Entries) do
		removeEntry(plr)
	end
	ESP.Entries = {}
end

-- ============================================================================
-- Movement features
-- ============================================================================

local Movement = { WalkValue = GAME.DefaultWalkSpeed, JumpValue = GAME.DefaultJumpPower }
Movement.Walk = {}
Movement.Jump = {}
Movement.InfiniteJump = {}
Movement.Fly = {}

function Movement.ApplyWalk(v)
	Movement.WalkValue = v
	local hum = getHum()
	if hum then
		pcall(function()
			hum.WalkSpeed = v
		end)
	end
end

function Movement.Walk.Start()
	Movement.WalkActive = true
	Movement.ApplyWalk(Movement.WalkValue)
	Movement.WalkConn = LocalPlayer.CharacterAdded:Connect(function()
		task.wait(0.7)
		if Movement.WalkActive then
			Movement.ApplyWalk(Movement.WalkValue)
		end
	end)
end

function Movement.Walk.Stop()
	Movement.WalkActive = false
	if Movement.WalkConn then
		pcall(function()
			Movement.WalkConn:Disconnect()
		end)
		Movement.WalkConn = nil
	end
	local hum = getHum()
	if hum then
		pcall(function()
			hum.WalkSpeed = GAME.DefaultWalkSpeed
		end)
	end
end

function Movement.ApplyJump(v)
	Movement.JumpValue = v
	local hum = getHum()
	if hum then
		pcall(function()
			hum.UseJumpPower = true
			hum.JumpPower = v
		end)
	end
end

function Movement.Jump.Start()
	Movement.JumpActive = true
	Movement.ApplyJump(Movement.JumpValue)
	Movement.JumpConn = LocalPlayer.CharacterAdded:Connect(function()
		task.wait(0.7)
		if Movement.JumpActive then
			Movement.ApplyJump(Movement.JumpValue)
		end
	end)
end

function Movement.Jump.Stop()
	Movement.JumpActive = false
	if Movement.JumpConn then
		pcall(function()
			Movement.JumpConn:Disconnect()
		end)
		Movement.JumpConn = nil
	end
	local hum = getHum()
	if hum then
		pcall(function()
			hum.JumpPower = GAME.DefaultJumpPower
		end)
	end
end

function Movement.InfiniteJump.Start()
	Movement.InfActive = true
	if Movement.InfConn then
		pcall(function()
			Movement.InfConn:Disconnect()
		end)
	end
	Movement.InfConn = UIS.JumpRequest:Connect(function()
		if not Movement.InfActive then
			return
		end
		local hum = getHum()
		if hum then
			pcall(function()
				hum:ChangeState(Enum.HumanoidStateType.Jumping)
			end)
		end
	end)
end

function Movement.InfiniteJump.Stop()
	Movement.InfActive = false
	if Movement.InfConn then
		pcall(function()
			Movement.InfConn:Disconnect()
		end)
		Movement.InfConn = nil
	end
end

function Movement.Fly.Start()
	local root = getRoot()
	if not root then
		error("no character")
	end
	Movement.FlyActive = true
	local bv = Instance.new("BodyVelocity")
	bv.Name = "DeltaFly"
	bv.MaxForce = Vector3.new(100000, 100000, 100000)
	bv.Velocity = Vector3.zero
	bv.Parent = root
	Movement.FlyBV = bv
	Movement.FlyConn = RunService.RenderStepped:Connect(function()
		if not Movement.FlyActive or not Movement.FlyBV then
			return
		end
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local move = Vector3.zero
		if UIS:IsKeyDown(Enum.KeyCode.W) then
			move = move + cam.CFrame.LookVector
		end
		if UIS:IsKeyDown(Enum.KeyCode.S) then
			move = move - cam.CFrame.LookVector
		end
		if UIS:IsKeyDown(Enum.KeyCode.A) then
			move = move - cam.CFrame.RightVector
		end
		if UIS:IsKeyDown(Enum.KeyCode.D) then
			move = move + cam.CFrame.RightVector
		end
		if UIS:IsKeyDown(Enum.KeyCode.Space) then
			move = move + Vector3.new(0, 1, 0)
		end
		if move.Magnitude > 0 then
			move = move.Unit * GAME.FlySpeed
		end
		Movement.FlyBV.Velocity = move
	end)
end

function Movement.Fly.Stop()
	Movement.FlyActive = false
	if Movement.FlyConn then
		pcall(function()
			Movement.FlyConn:Disconnect()
		end)
		Movement.FlyConn = nil
	end
	if Movement.FlyBV then
		pcall(function()
			Movement.FlyBV:Destroy()
		end)
		Movement.FlyBV = nil
	end
end

-- ============================================================================
-- Misc features
-- ============================================================================

local Misc = {}
Misc.AntiAFK = {}
Misc.Reconnect = {}

function Misc.AntiAFK.Start()
	Misc.AFKActive = true
	if Misc.AFKConn then
		pcall(function()
			Misc.AFKConn:Disconnect()
		end)
	end
	Misc.AFKConn = LocalPlayer.Idled:Connect(function()
		if not Misc.AFKActive then
			return
		end
		pcall(function()
			local vu = game:GetService("VirtualUser")
			vu:CaptureController()
			vu:ClickButton2(Vector2.new())
		end)
	end)
end

function Misc.AntiAFK.Stop()
	Misc.AFKActive = false
	if Misc.AFKConn then
		pcall(function()
			Misc.AFKConn:Disconnect()
		end)
		Misc.AFKConn = nil
	end
end

function Misc.ServerHop()
	local body = httpBody("https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?limit=100")
	if not body then
		pcall(function()
			TeleportService:Teleport(game.PlaceId, LocalPlayer)
		end)
		return false
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(body)
	end)
	if not ok or type(data) ~= "table" or type(data.data) ~= "table" then
		return false
	end
	local best = nil
	for _, server in ipairs(data.data) do
		if server.id and server.id ~= game.JobId and (server.playing or 0) < (server.maxPlayers or 0) then
			best = server
			break
		end
	end
	if best then
		local okJoin = pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, best.id, LocalPlayer)
		end)
		return okJoin
	end
	return false
end

function Misc.Reconnect.Start()
	Misc.ReconnectActive = true
	local function hook(char)
		local hum = char:WaitForChild("Humanoid", 10)
		if not hum then
			return
		end
		hum.Died:Connect(function()
			if not Misc.ReconnectActive then
				return
			end
			task.wait(2)
			pcall(function()
				TeleportService:Teleport(game.PlaceId, LocalPlayer)
			end)
		end)
	end
	local char = getChar()
	if char then
		hook(char)
	end
	Misc.ReconnectConn = LocalPlayer.CharacterAdded:Connect(hook)
end

function Misc.Reconnect.Stop()
	Misc.ReconnectActive = false
	if Misc.ReconnectConn then
		pcall(function()
			Misc.ReconnectConn:Disconnect()
		end)
		Misc.ReconnectConn = nil
	end
end

-- ============================================================================
-- UI
-- ============================================================================

local Win = Delta:CreateWindow({
	Title = "Fight In A School",
	Subtitle = "Delta UI v" .. SCRIPT_VERSION,
	GuiName = "FightInASchoolUI",
	ToggleKey = Enum.KeyCode.RightShift,
	ConfigFolder = "FightInASchool",
})

-- The library is fully loaded here. Bind show / hide again so RightShift and the
-- floating button always work, even after a reload.
pcall(function()
	Win:SetToggleKey(Enum.KeyCode.RightShift)
	Win:SetVisible(true)
end)

local FEATURE_FLAGS = {
	"Hitbox", "AutoParry", "AutoDodge", "SilentAim", "ESP", "Tracers",
	"InfiniteJump", "Fly", "AntiAFK", "Reconnect",
}

local function addToggle(tab, cfg, startFn, stopFn)
	return tab:CreateToggle({
		Name = cfg.Name,
		Desc = cfg.Desc,
		Default = cfg.Default == true,
		Flag = cfg.Flag,
		Callback = function(value)
			if value then
				runFeature(cfg.Name, startFn)
			else
				runFeature(cfg.Name, stopFn)
			end
		end,
	})
end

-- Combat ---------------------------------------------------------------------

local CombatTab = Win:CreateTab({ Title = "Combat", Icon = "sword" })
CombatTab:CreateSection("Melee")

addToggle(CombatTab, {
	Name = "Hitbox Expander",
	Desc = "Bigger melee hitbox",
	Flag = "Hitbox",
}, Combat.Hitbox.Start, Combat.Hitbox.Stop)

CombatTab:CreateSlider({
	Name = "Reach",
	Desc = "Attack range in studs",
	Min = 1,
	Max = 40,
	Default = 6,
	Decimals = 0,
	Flag = "Reach",
	Callback = function(value)
		runFeature("Reach", function()
			Combat.ApplyReach(value)
		end)
	end,
})

addToggle(CombatTab, {
	Name = "Auto Parry",
	Desc = "Blocks when an enemy looks at you",
	Flag = "AutoParry",
}, Combat.AutoParry.Start, Combat.AutoParry.Stop)

addToggle(CombatTab, {
	Name = "Auto Dodge",
	Desc = "Steps aside when an enemy is close",
	Flag = "AutoDodge",
}, Combat.AutoDodge.Start, Combat.AutoDodge.Stop)

CombatTab:CreateSection("Aim")

addToggle(CombatTab, {
	Name = "Silent Aim",
	Desc = "Camera lock on the nearest target",
	Flag = "SilentAim",
}, Combat.SilentAim.Start, Combat.SilentAim.Stop)

CombatTab:CreateDropdown({
	Name = "Target",
	Desc = "Who to attack",
	Values = { "Nearest", "Lowest Health", "Mouse" },
	Default = "Nearest",
	Flag = "Target",
	Callback = function(value)
		Combat.TargetMode = value
	end,
})

CombatTab:CreateKeybind({
	Name = "Panic",
	Desc = "Turn every feature off",
	Default = Enum.KeyCode.X,
	Flag = "Panic",
	OnPressed = function()
		for _, flag in ipairs(FEATURE_FLAGS) do
			runFeature("Panic", function()
				Win:SetFlag(flag, false)
			end)
		end
		Win:Notify({ Title = "Panic", Content = "All features are off.", Type = "Warning" })
	end,
})

runFeature("Walk speed", Movement.Walk.Start)
runFeature("Jump power", Movement.Jump.Start)
runFeature("Reach", Combat.Reach.Start)

-- Visuals --------------------------------------------------------------------

local VisualTab = Win:CreateTab({ Title = "Visuals", Icon = "eye" })
VisualTab:CreateSection("Players")

addToggle(VisualTab, {
	Name = "Player ESP",
	Desc = "Name, health, distance and box",
	Flag = "ESP",
}, ESP.Start, ESP.Stop)

addToggle(VisualTab, {
	Name = "Team Check",
	Desc = "Skip your own team",
	Default = true,
	Flag = "TeamCheck",
}, function()
	Settings.TeamCheck = true
end, function()
	Settings.TeamCheck = false
end)
Settings.TeamCheck = true

addToggle(VisualTab, {
	Name = "Tracers",
	Desc = "Line from you to each player",
	Flag = "Tracers",
}, function()
	Settings.Tracers = true
	if DrawingOK and ESP.Active then
		ESP.Stop()
		ESP.Start()
	end
end, function()
	Settings.Tracers = false
	for _, entry in pairs(ESP.Entries) do
		pcall(function()
			if entry.Line then
				entry.Line:Remove()
				entry.Line = nil
			end
		end)
	end
end)

VisualTab:CreateSlider({
	Name = "ESP Distance",
	Desc = "Hide players farther than this",
	Min = 100,
	Max = 2000,
	Default = 600,
	Decimals = 0,
	Flag = "ESPDistance",
	Callback = function(value)
		Settings.ESPDistance = value
	end,
})

VisualTab:CreateColorPicker({
	Name = "ESP Color",
	Desc = "Highlight and tracer color",
	Default = Color3.fromRGB(47, 127, 246),
	Flag = "ESPColor",
	Callback = function(color)
		Settings.ESPColor = color
		ESP.RefreshColors()
	end,
})

-- Movement -------------------------------------------------------------------

local MoveTab = Win:CreateTab({ Title = "Movement", Icon = "run" })
MoveTab:CreateSection("Speed")

MoveTab:CreateSlider({
	Name = "Walk Speed",
	Desc = "Your walking speed",
	Min = 8,
	Max = 200,
	Default = 16,
	Decimals = 0,
	Flag = "WalkSpeed",
	Callback = function(value)
		runFeature("Walk Speed", function()
			Movement.ApplyWalk(value)
		end)
	end,
})

MoveTab:CreateSlider({
	Name = "Jump Power",
	Desc = "How high you jump",
	Min = 30,
	Max = 250,
	Default = 50,
	Decimals = 0,
	Flag = "JumpPower",
	Callback = function(value)
		runFeature("Jump Power", function()
			Movement.ApplyJump(value)
		end)
	end,
})

MoveTab:CreateSection("Extra")

addToggle(MoveTab, {
	Name = "Infinite Jump",
	Desc = "Jump again in the air",
	Flag = "InfiniteJump",
}, Movement.InfiniteJump.Start, Movement.InfiniteJump.Stop)

addToggle(MoveTab, {
	Name = "Fly",
	Desc = "WASD to fly, Space to rise",
	Flag = "Fly",
}, Movement.Fly.Start, Movement.Fly.Stop)

-- Misc -----------------------------------------------------------------------

local MiscTab = Win:CreateTab({ Title = "Misc", Icon = "globe" })
MiscTab:CreateSection("Session")

addToggle(MiscTab, {
	Name = "Anti-AFK",
	Desc = "Stay in the game while idle",
	Default = true,
	Flag = "AntiAFK",
}, Misc.AntiAFK.Start, Misc.AntiAFK.Stop)
runFeature("Anti-AFK", Misc.AntiAFK.Start)

MiscTab:CreateToggle({
	Name = "Reconnect On Death",
	Desc = "Rejoin after you die",
	Flag = "Reconnect",
	Callback = function(value)
		if value then
			runFeature("Reconnect", Misc.Reconnect.Start)
		else
			runFeature("Reconnect", Misc.Reconnect.Stop)
		end
	end,
})

MiscTab:CreateButton({
	Name = "Server Hop",
	Primary = true,
	Callback = function()
		runFeature("Server Hop", function()
			local ok = Misc.ServerHop()
			if not ok then
				Win:Notify({ Title = "Server hop", Content = "No other server found. Rejoining.", Type = "Warning" })
			end
		end)
	end,
})

MiscTab:CreateDivider()
MiscTab:CreateParagraph({
	Name = "Remote names and offsets are guesses. Read the README before you change them. Use Panic (X) to stop every feature.",
})

-- Settings -------------------------------------------------------------------

local SettingsTab = Win:CreateTab({ Title = "Settings", Icon = "settings", Tag = "settings" })
SettingsTab:CreateSection("Appearance")

SettingsTab:CreateDropdown({
	Name = "Theme",
	Desc = "Colors of the whole menu",
	Values = { "Delta", "Violet", "Emerald", "Rose", "Amber" },
	Default = "Delta",
	Flag = "Theme",
	Callback = function(value)
		runFeature("Theme", function()
			Win:SetTheme(value)
		end)
	end,
})

SettingsTab:CreateSlider({
	Name = "Window Scale",
	Desc = "Size of the menu",
	Min = 70,
	Max = 130,
	Default = 100,
	Decimals = 0,
	Flag = "Scale",
	Callback = function(value)
		runFeature("Window scale", function()
			Win:SetScale(value / 100)
		end)
	end,
})

SettingsTab:CreateSection("Config")

local configName = SettingsTab:CreateTextbox({
	Name = "Config Name",
	Desc = "File name in the config folder",
	Default = "default",
	Flag = "ConfigName",
})

SettingsTab:CreateButton({
	Name = "Save Config",
	Primary = true,
	Icon = "save",
	Callback = function()
		runFeature("Save config", function()
			Win:SaveConfig(configName.Value)
		end)
	end,
})

SettingsTab:CreateButton({
	Name = "Load Config",
	Callback = function()
		runFeature("Load config", function()
			Win:LoadConfig(configName.Value)
		end)
	end,
})

SettingsTab:CreateButton({
	Name = "Delete Config",
	Callback = function()
		runFeature("Delete config", function()
			Win:DeleteConfig(configName.Value)
		end)
	end,
})

SettingsTab:CreateButton({
	Name = "File list",
	Callback = function()
		local names = Win:ListConfigs()
		Win:Notify({
			Title = "Configs",
			Content = #names > 0 and table.concat(names, ", ") or "No config files yet.",
			Type = "Info",
		})
	end,
})

SettingsTab:CreateSection("Keybinds")

local keybindText = SettingsTab:CreateParagraph({
	Name = "Panic is X. RightShift shows and hides the menu.",
})

local function refreshKeybindList()
	local lines = { "Menu: RightShift" }
	for _, kb in ipairs(Win:GetKeybinds()) do
		local key = kb.Get()
		local name = "None"
		if typeof(key) == "EnumItem" then
			name = key.Name
		elseif key ~= nil then
			name = tostring(key)
		end
		table.insert(lines, kb.Name .. ": " .. name)
	end
	keybindText:SetText(table.concat(lines, "\n"))
end
refreshKeybindList()

SettingsTab:CreateDivider()
SettingsTab:CreateParagraph({
	Name = "Game internals: remote names, hitbox parts and the block key were not verified. Look for the ADJUST ME comments in this file.",
})

ENV.FightInASchoolStop = function()
	for _, flag in ipairs(FEATURE_FLAGS) do
		pcall(function()
			Win:SetFlag(flag, false)
		end)
	end
	pcall(ESP.Stop)
end

print("[FightInASchool] Menu ready. RightShift or the delta button shows it.")
Win:Notify({ Title = "Loaded", Content = "Fight In A School menu is ready.", Type = "Success" })
