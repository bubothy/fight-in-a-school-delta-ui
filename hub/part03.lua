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