--[[
	FightInASchool.lua  ·  FIAS HUB script
	Game: Fight In A School (game id 17698425045)
	Target build: the public Fight In A School server build as it stood on
	9 December 2026. The script discovers remotes, NPCs, styles, attributes and
	map locations at run time. Nothing about the map or the remotes is hardcoded
	beyond the name patterns used to search for them.

	Needs an executor with getgenv and HttpGet. Load one line:

		loadstring(game:HttpGet("https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/FightInASchool.lua"))()

	The script downloads FightSchoolUI.lua from the same repository when the
	library is not already in getgenv().FightSchoolUI_Library. Every feature is
	a small table with Start / Stop and one context. Turn a feature off and its
	connections and timed tasks are dropped; there is one Heartbeat scheduler
	for the whole script.

	Features that need a remote the build does not have turn themselves off and
	show "Not available in this game build". Nothing calls a remote without
	pcall, and a failing remote is logged to the hub console once.
]]

local GAME_ID = 17698425045
local SCRIPT_VERSION = "1.8.0"
local CACHE_VERSION = "2.6"
local LIBRARY_URL = "https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/FightSchoolUI.lua"
local ENV = (getgenv and getgenv()) or _G

-- ==========================================================================
-- Load the UI library
-- ==========================================================================

local function libraryVersion(lib)
	if type(lib) ~= "table" then
		return nil
	end
	local ok, value = pcall(function()
		return lib.Version or (lib.UI and lib.UI.Version)
	end)
	if ok and value ~= nil then
		return (tostring(value):gsub("^v", ""))
	end
	return nil
end

local cached = rawget(ENV, "FightSchoolUI_Library")
local cachedOk = type(cached) == "table" and type(cached.CreateWindow) == "function"
local cachedVersion = cachedOk and libraryVersion(cached) or nil
local UI = nil
local libraryFetched = false

if cachedOk and cachedVersion == CACHE_VERSION then
	UI = cached
end

local function fetchLibrary()
	local okFetch, source = pcall(function()
		return game:HttpGet(LIBRARY_URL .. "?v=" .. CACHE_VERSION)
	end)
	if not okFetch or type(source) ~= "string" or #source < 1000 then
		return nil, "the download failed (" .. tostring(source) .. ")"
	end
	local loader = loadstring or load
	local okChunk, chunk = pcall(loader, source)
	if not okChunk or type(chunk) ~= "function" then
		return nil, "the file did not compile (" .. tostring(chunk) .. ")"
	end
	local okRun, result = pcall(chunk)
	if not okRun or type(result) ~= "table" then
		return nil, "the library did not start (" .. tostring(result) .. ")"
	end
	return result
end

if not UI then
	local reason = "the cached version is " .. tostring(cachedVersion or "unknown")
	local fresh, fetchError = fetchLibrary()
	if fresh then
		UI = fresh
		libraryFetched = true
		ENV.FightSchoolUI_Library = UI
	else
		warn("[FIAS HUB] The UI library was not updated: " .. tostring(fetchError))
		if cachedOk then
			warn("[FIAS HUB] Using the cached UI library v" .. tostring(cachedVersion or "?") .. " (" .. reason .. ")")
			UI = cached
		else
			warn("[FIAS HUB] No cached UI library is usable. Stop.")
			return
		end
	end
end

-- Remove a hub window left by an earlier run, then keep only one window.
local function destroyOldWindows()
	local roots = {}
	pcall(function()
		local lp = game:GetService("Players").LocalPlayer
		if lp then
			local pg = lp:FindFirstChild("PlayerGui")
			if pg then
				table.insert(roots, pg)
			end
		end
	end)
	pcall(function()
		table.insert(roots, game:GetService("CoreGui"))
	end)
	for _, root in ipairs(roots) do
		pcall(function()
			for _, child in ipairs(root:GetChildren()) do
				if child:IsA("ScreenGui") and (child.Name == "FightSchoolUI" or child.Name == "FightSchoolUIRestore") then
					child:Destroy()
				end
			end
		end)
	end
end
destroyOldWindows()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local LP = Players.LocalPlayer

local Script = {
	Version = SCRIPT_VERSION,
	GameId = GAME_ID,
	Features = {},
	FeatureList = {},
	FeatureByName = {},
	LibraryFetched = libraryFetched,
	PlaceOk = false,
}
Script.PlaceOk = pcall(function()
	return game.PlaceId == GAME_ID
end) and game.PlaceId == GAME_ID

-- ==========================================================================
-- Game discovery
-- ==========================================================================

local Game = {
	remotes = {},
	lastScan = 0,
	scanCount = 0,
}

local REMOTE_CLASSES = {
	RemoteEvent = true,
	UnreliableRemoteEvent = true,
	RemoteFunction = true,
}

function Game:Replicated()
	return ReplicatedStorage
end

function Game:Character(player)
	player = player or LP
	if not player then
		return nil
	end
	local ok, character = pcall(function()
		return player.Character
	end)
	if ok then
		return character
	end
	return nil
end

function Game:Humanoid(player)
	local character = self:Character(player)
	if not character then
		return nil
	end
	local ok, humanoid = pcall(function()
		return character:FindFirstChildOfClass("Humanoid")
	end)
	if ok then
		return humanoid
	end
	return nil
end

function Game:Root(player)
	local character = self:Character(player)
	if not character then
		return nil
	end
	local ok, root = pcall(function()
		return character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart
	end)
	if ok then
		return root
	end
	return nil
end

-- ==========================================================================
-- Remote discovery. Measure the tree, then score the names. No guessing.
-- ==========================================================================

function Game:IndexRemotes(force)
	local now = os.clock()
	if not force and self.indexed and (now - (self.lastIndex or 0)) < 5 then
		return
	end
	self.remotes = {}
	self.remoteByName = {}
	self.remoteByPath = {}
	self.entryByInstance = {}
	self.signatures = {}
	self._matchCache = {}
	self.lastIndex = now
	self.indexed = true
	self.scanCount = (self.scanCount or 0) + 1
	self.lastScan = now

	local count = 0
	local function scan(root, prefix, depth)
		if not root or depth > 8 or count > 6000 then
			return
		end
		local ok, list = pcall(function()
			return root:GetDescendants()
		end)
		if not ok or not list then
			return
		end
		for _, object in ipairs(list) do
			count = count + 1
			if count > 6000 then
				return
			end
			local okClass, isRemote = pcall(function()
				return object:IsA("RemoteEvent") or object:IsA("UnreliableRemoteEvent") or object:IsA("RemoteFunction")
			end)
			if okClass and isRemote then
				local kind = "RemoteEvent"
				pcall(function()
					if object:IsA("RemoteFunction") then
						kind = "RemoteFunction"
					elseif object:IsA("UnreliableRemoteEvent") then
						kind = "UnreliableRemoteEvent"
					end
				end)
				local path = prefix .. "." .. tostring(object.Name)
				local entry = {
					Kind = kind,
					Name = object.Name,
					Path = path,
					Instance = object,
					Lower = string.lower(tostring(object.Name)),
				}
				table.insert(self.remotes, entry)
				self.remoteByPath[path] = entry
				self.entryByInstance[object] = entry
				if not self.remoteByName[object.Name] then
					self.remoteByName[object.Name] = entry
				end
				if not self.remoteByName[entry.Lower] then
					self.remoteByName[entry.Lower] = entry
				end
			end
		end
	end

	pcall(function()
		scan(ReplicatedStorage, ReplicatedStorage.Name, 0)
	end)
	pcall(function()
		local replicatedFirst = game:GetService("ReplicatedFirst")
		scan(replicatedFirst, replicatedFirst.Name, 0)
	end)
	pcall(function()
		scan(Workspace, "workspace", 0)
	end)
	pcall(function()
		if LP then
			local playerGui = LP:FindFirstChild("PlayerGui")
			scan(playerGui, tostring(LP.Name) .. ".PlayerGui", 0)
		end
	end)
	self:InstallRecorder()
end

function Game:ScanRemotes(force)
	self:IndexRemotes(force)
end

function Game:MatchRemote(...)
	local keywords = { ... }
	local key = table.concat(keywords, "|")
	self._matchCache = self._matchCache or {}
	local cached = self._matchCache[key]
	if cached ~= nil then
		if cached == false then
			return nil
		end
		return cached
	end
	self:IndexRemotes()
	local best, bestScore = nil, 0
	for _, entry in ipairs(self.remotes) do
		local score = 0
		local lowerPath = string.lower(entry.Path)
		for _, word in ipairs(keywords) do
			local needle = string.lower(tostring(word))
			if string.find(entry.Lower, needle, 1, true) then
				score = score + 3
			end
			if string.find(lowerPath, needle, 1, true) then
				score = score + 1
			end
		end
		if entry.Kind == "RemoteFunction" then
			score = score - 1
		end
		if score > bestScore then
			best, bestScore = entry, score
		end
	end
	-- A name hit is worth 3. Below that the match is only in a path, so skip.
	if bestScore < 3 then
		best = nil
	end
	self._matchCache[key] = best or false
	if best then
		self._mapping = self._mapping or {}
		self._mapping[key] = best.Path
		local label = self._currentFeature
		if label then
			self._chosen = self._chosen or {}
			if not self._chosen[label] then
				self._chosen[label] = best.Path
				if Script.Win then
					Script.Win:Log(tostring(label) .. " -> " .. best.Path, "info")
				end
			end
		end
	end
	return best
end

-- Backwards compatible: returns the instance, or nil.
function Game:Remote(...)
	local entry = self:MatchRemote(...)
	if entry then
		return entry.Instance
	end
	return nil
end

-- ==========================================================================
-- The exact places the public scripts use, in their order. No name guessing.
-- ==========================================================================

local function childNamed(parent, name)
	if not parent then
		return nil
	end
	local ok, child = pcall(function()
		return parent:FindFirstChild(name, true)
	end)
	if ok then
		return child
	end
	return nil
end

local function firstRemote(parent)
	if not parent then
		return nil
	end
	local found = nil
	pcall(function()
		found = parent:FindFirstChildWhichIsA("RemoteEvent") or parent:FindFirstChildWhichIsA("RemoteFunction")
	end)
	if found then
		return found
	end
	pcall(function()
		for _, child in ipairs(parent:GetChildren()) do
			if child:IsA("RemoteEvent") or child:IsA("RemoteFunction") then
				found = child
				break
			end
		end
	end)
	return found
end

local function describe(remote)
	if not remote then
		return "missing"
	end
	local class = "Instance"
	pcall(function()
		class = tostring(remote.ClassName)
	end)
	local full = "?"
	pcall(function()
		full = tostring(remote:GetFullName())
	end)
	return "found (" .. class .. ") " .. full
end

-- LocalPlayer.Communicate.Interface.RemoteEvent
function Game:PlayerCommunicate()
	local player = LP
	if not player then
		return nil
	end
	local communicate = childNamed(player, "Communicate")
	if not communicate then
		return nil
	end
	local interface = childNamed(communicate, "Interface")
	if not interface then
		return nil
	end
	return firstRemote(interface)
end

-- ReplicatedStorage.Communicate.*
function Game:SharedCommunicate()
	local folder = childNamed(ReplicatedStorage, "Communicate")
	if not folder then
		return nil
	end
	return firstRemote(folder)
end

-- Character.Core.Communicate.*
function Game:CharacterCommunicate()
	local character = self:Character()
	if not character then
		return nil
	end
	local core = childNamed(character, "Core")
	if not core then
		return nil
	end
	local communicate = childNamed(core, "Communicate")
	if not communicate then
		return nil
	end
	return firstRemote(communicate)
end

-- First found in the order above.
function Game:CommandRemote()
	local remote = self:PlayerCommunicate()
	if remote then
		return remote, "Communicate.Interface.RemoteEvent"
	end
	remote = self:SharedCommunicate()
	if remote then
		return remote, "ReplicatedStorage.Communicate." .. tostring(remote.Name)
	end
	remote = self:CharacterCommunicate()
	if remote then
		return remote, "Character.Core.Communicate." .. tostring(remote.Name)
	end
	return nil, nil
end

function Game:CommandStyle()
	local style = nil
	if Script.Win and Script.Win.flags then
		style = Script.Win.flags["FIAS_CommandStyle"]
	end
	if tostring(style or "") == "name plus character" then
		return "name plus character"
	end
	return "name only"
end

-- Send one named command on the first real path. The keyword matcher is the
-- last fallback only.
function Game:SendCommand(label, command, ...)
	local remote, path = self:CommandRemote()
	if not remote then
		local entry = self:MatchRemote(string.lower(tostring(command)))
		if entry then
			remote = entry.Instance
			path = entry.Path .. " (keyword match)"
		end
	end
	if not remote then
		self:Fail({ Name = label }, "No Communicate remote")
		return false
	end
	self._commandPaths = self._commandPaths or {}
	if not self._commandPaths[label] then
		self._commandPaths[label] = path
		if Script.Win then
			Script.Win:Log(tostring(label) .. " -> " .. tostring(path) .. "  command: " .. tostring(command), "info")
		end
	end

	local character = self:Character()
	local payload = { command }
	local useCharacter = self:CommandStyle() == "name plus character" and character ~= nil
	if not useCharacter and self.signatures and self.signatures[path] then
		-- If the game's own calls pass a second Instance, match that shape.
		local list = self.signatures[path]
		local newest = list and list[#list]
		local second = newest and newest.types and newest.types[2]
		if second == "Instance" or second == "Model" or second == "Player" then
			useCharacter = character ~= nil
		end
	end
	if useCharacter then
		table.insert(payload, character)
	end
	for _, value in ipairs({ ... }) do
		table.insert(payload, value)
	end
	local spread = table.unpack or unpack
	return self:Fire(remote, spread(payload))
end

function Game:RequireRemote(label, ...)
	local entry = self:MatchRemote(...)
	if not entry then
		return nil, nil
	end
	self._chosen = self._chosen or {}
	if not self._chosen[label] then
		self._chosen[label] = entry.Path
		if Script.Win then
			Script.Win:Log(tostring(label) .. " -> " .. entry.Path, "info")
		end
	end
	return entry.Instance, entry.Path
end

local function valueText(value)
	local ok, text = pcall(tostring, value)
	if not ok then
		text = "?"
	end
	text = tostring(text)
	if #text > 40 then
		text = string.sub(text, 1, 40) .. "..."
	end
	return text
end

function Game:RecordCall(entry, method, ...)
	if not entry then
		return
	end
	self.signatures = self.signatures or {}
	local args = { ... }
	local types = {}
	for i = 1, #args do
		local value = args[i]
		local kind = nil
		pcall(function()
			if type(typeof) == "function" then
				kind = typeof(value)
			else
				kind = type(value)
			end
		end)
		types[i] = tostring(kind or type(value))
	end
	local list = self.signatures[entry.Path]
	if not list then
		list = {}
		self.signatures[entry.Path] = list
	end
	table.insert(list, { n = #args, types = types, first = valueText(args[1]), method = method })
	while #list > 20 do
		table.remove(list, 1)
	end
end

function Game:SignatureText(path)
	local list = self.signatures and self.signatures[path]
	local newest = list and list[#list]
	if not newest then
		return "(none yet)"
	end
	if newest.n == 0 then
		return "()"
	end
	return "(" .. table.concat(newest.types, ", ") .. ")"
end

-- Wrap the calls the game code makes, so the real argument shape is recorded.
function Game:InstallRecorder()
	if self._recorder then
		return
	end
	self._recorder = true
	local hooked = false
	local entries = self.entryByInstance or {}
	pcall(function()
		if type(getrawmetatable) ~= "function" then
			error("no getrawmetatable")
		end
		local mt = getrawmetatable(game)
		if type(mt) ~= "table" then
			error("no game metatable")
		end
		local old = rawget(mt, "__namecall")
		if type(old) ~= "function" then
			error("no namecall")
		end
		local wrapper = function(instance, ...)
			local method = getnamecallmethod()
			if method == "FireServer" or method == "InvokeServer" then
				local entry = entries[instance]
				if entry then
					pcall(Game.RecordCall, Game, entry, method, ...)
				end
			end
			return old(instance, ...)
		end
		if type(newcclosure) == "function" then
			wrapper = newcclosure(wrapper)
		end
		if type(setreadonly) == "function" then
			setreadonly(mt, false)
		end
		mt.__namecall = wrapper
		if type(setreadonly) == "function" then
			setreadonly(mt, true)
		end
		hooked = true
	end)
	if hooked then
		return
	end
	-- Fallback for a stub or an executor without a metatable hook.
	for _, entry in ipairs(self.remotes or {}) do
		pcall(function()
			local object = entry.Instance
			local original = object.FireServer
			if type(original) == "function" then
				object.FireServer = function(_, ...)
					pcall(Game.RecordCall, Game, entry, "FireServer", ...)
					return original(object, ...)
				end
			end
			local invoke = object.InvokeServer
			if type(invoke) == "function" then
				object.InvokeServer = function(_, ...)
					pcall(Game.RecordCall, Game, entry, "InvokeServer", ...)
					return invoke(object, ...)
				end
			end
		end)
	end
end

function Game:Fail(feature, reason)
	reason = tostring(reason or "Not available in this game build")
	if Script.Win then
		Script.Win:Log("[FIAS] " .. tostring(feature and feature.Name or "Feature") .. " unavailable: " .. reason, "warn")
		if feature and feature.Flag then
			Script.Win:SetFlag(feature.Flag, false)
		end
		if feature and feature.Card and feature.Card._descLabel then
			pcall(function()
				feature.Card._descLabel.Text = "Unavailable - " .. reason
			end)
		elseif feature and feature.ToggleWidget and feature.ToggleWidget.Frame then
			pcall(function()
				local label = feature.ToggleWidget.Frame:FindFirstChild("FeatureName")
				if label then
					label.Text = tostring(feature.Name) .. " (Unavailable)"
				end
			end)
		end
	end
end

function Game:DumpRemotes()
	self:IndexRemotes()
	local lines = { "FIAS remote index: " .. tostring(#self.remotes) .. " remotes" }
	for _, entry in ipairs(self.remotes) do
		local verb = (entry.Kind == "RemoteFunction") and "invoke" or "fire"
		table.insert(lines, entry.Path .. "  " .. verb .. "  " .. self:SignatureText(entry.Path))
	end
	table.insert(lines, "Public script paths:")
	table.insert(lines, "Communicate.Interface.RemoteEvent = " .. describe(self:PlayerCommunicate()))
	table.insert(lines, "ReplicatedStorage.Communicate = " .. describe(self:SharedCommunicate()))
	table.insert(lines, "Character.Core.Communicate = " .. describe(self:CharacterCommunicate()))
	table.insert(lines, "Command paths:")
	local commands = self._commandPaths or {}
	local anyCommand = false
	for label, path in pairs(commands) do
		anyCommand = true
		table.insert(lines, label .. " -> " .. tostring(path))
	end
	if not anyCommand then
		table.insert(lines, "(no command has been sent yet)")
	end
	table.insert(lines, "Chosen mapping:")
	local chosen = self._chosen or {}
	local any = false
	for label, path in pairs(chosen) do
		any = true
		table.insert(lines, tostring(label) .. " -> " .. tostring(path))
	end
	if not any then
		table.insert(lines, "(no feature has matched a remote yet)")
	end
	return table.concat(lines, "\n")
end

local unpackArgs = table.unpack or unpack

function Game:Fire(remote, ...)
	if not remote or type(unpackArgs) ~= "function" then
		return false
	end
	local args = { ... }
	local ok = pcall(function()
		if remote:IsA("RemoteFunction") then
			return remote:InvokeServer(unpackArgs(args))
		end
		return remote:FireServer(unpackArgs(args))
	end)
	return ok
end

function Game:Distance(target)
	local root = self:Root()
	if not root or not target or not target.root then
		return math.huge
	end
	local position = target.root.Position
	return (position - root.Position).Magnitude
end

function Game:Face(position)
	local root = self:Root()
	if not root or not position then
		return false
	end
	return pcall(function()
		root.CFrame = CFrame.lookAt(root.Position, Vector3.new(position.X, root.Position.Y, position.Z))
	end)
end

function Game:Teleport(position)
	local root = self:Root()
	if not root or not position then
		return false
	end
	-- Remember the place we left, so a Back button can return to it.
	pcall(function()
		Script.ReturnPoint = root.Position + Vector3.new(0, 3, 0)
	end)
	return pcall(function()
		root.CFrame = CFrame.new(position)
	end)
end

local PLACE_WORDS = {
	"spawn", "arena", "school", "shop", "store", "quest", "boss", "dojo",
	"gym", "ring", "portal", "location", "point", "zone", "park", "street",
	"cafeteria", "library",
}

-- Places the map itself names. This is measured from workspace, not guessed.
function Game:MapLocations()
	local found = {}
	local seen = {}
	pcall(function()
		for _, object in ipairs(Workspace:GetDescendants()) do
			if #found >= 8 then
				break
			end
			local name = tostring(object.Name)
			local lower = string.lower(name)
			for _, word in ipairs(PLACE_WORDS) do
				if string.find(lower, word, 1, true) then
					local position = nil
					local okPart, isPart = pcall(function()
						return object:IsA("BasePart")
					end)
					if okPart and isPart then
						pcall(function()
							position = object.Position
						end)
					else
						pcall(function()
							position = object:GetPivot().Position
						end)
					end
					local key = name .. "|" .. tostring(position)
					if position and not seen[key] then
						seen[key] = true
						table.insert(found, { name = name, position = position + Vector3.new(0, 4, 0) })
					end
					break
				end
			end
		end
	end)
	return found
end

function Game:PlayerCharacters()
	local result = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LP then
			local character = self:Character(player)
			local humanoid = self:Humanoid(player)
			local root = self:Root(player)
			if character and humanoid and root and humanoid.Health > 0 then
				local knocked = false
				pcall(function()
					knocked = humanoid:GetAttribute("Knocked") == true or character:GetAttribute("Knocked") == true
				end)
				table.insert(result, {
					player = player,
					character = character,
					humanoid = humanoid,
					root = root,
					npc = false,
					knocked = knocked,
				})
			end
		end
	end
	return result
end

function Game:PlayerCharacterSet()
	local set = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = self:Character(player)
		if character then
			set[character] = true
		end
	end
	return set
end

-- NPCs are Humanoid models in the map that are not a player character.
function Game:NPCs()
	local result = {}
	local characters = self:PlayerCharacterSet()
	pcall(function()
		for _, object in ipairs(Workspace:GetDescendants()) do
			local okModel, isModel = pcall(function()
				return object:IsA("Model")
			end)
			if okModel and isModel and not characters[object] then
				local okFind, humanoid = pcall(function()
					return object:FindFirstChildOfClass("Humanoid")
				end)
				local okRoot, root = pcall(function()
					return object:FindFirstChild("HumanoidRootPart")
				end)
				if okFind and okRoot and humanoid and root and humanoid.Health > 0 then
					local knocked = false
					pcall(function()
						knocked = humanoid:GetAttribute("Knocked") == true
					end)
					table.insert(result, {
						character = object,
						humanoid = humanoid,
						root = root,
						npc = true,
						knocked = knocked,
					})
				end
			end
		end
	end)
	return result
end

function Game:Targets(opts)
	opts = opts or {}
	local result = {}
	if opts.players ~= false then
		for _, target in ipairs(self:PlayerCharacters()) do
			local skip = false
			if opts.ignoreFriends and LP then
				pcall(function()
					skip = LP:IsFriendsWith(target.player.UserId)
				end)
			end
			pcall(function()
				if opts.ignoreKnocked and (target.knocked or target.humanoid.Health <= 0) then
					skip = true
				end
			end)
			if not skip then
				table.insert(result, target)
			end
		end
	end
	if opts.npcs ~= false then
		for _, target in ipairs(self:NPCs()) do
			local skip = false
			pcall(function()
				if opts.ignoreKnocked and (target.knocked or target.humanoid.Health <= 0) then
					skip = true
				end
			end)
			if not skip then
				table.insert(result, target)
			end
		end
	end
	return result
end

function Game:Nearest(range, opts)
	local best, bestDistance = nil, range or math.huge
	for _, target in ipairs(self:Targets(opts)) do
		local distance = self:Distance(target)
		if distance <= bestDistance then
			best = target
			bestDistance = distance
		end
	end
	return best, bestDistance
end

function Game:FindAttribute(patterns)
	if not LP then
		return nil
	end
	local ok, attributes = pcall(function()
		return LP:GetAttributes()
	end)
	if not ok or type(attributes) ~= "table" then
		return nil
	end
	for key in pairs(attributes) do
		local lower = string.lower(tostring(key))
		for _, pattern in ipairs(patterns) do
			if string.find(lower, string.lower(pattern), 1, true) then
				return key
			end
		end
	end
	return nil
end

function Game:SetNumber(patterns, value)
	local key = self:FindAttribute(patterns)
	if not key then
		return false
	end
	local ok = pcall(function()
		LP:SetAttribute(key, value)
	end)
	return ok
end

-- Styles are a game list, so read them from the game instead of inventing one.
function Game:Styles()
	local seen, result = {}, {}
	pcall(function()
		local folders = { ReplicatedStorage }
		for _, object in ipairs(ReplicatedStorage:GetDescendants()) do
			local lower = string.lower(object.Name)
			if string.find(lower, "style", 1, true) then
				table.insert(folders, object)
			end
		end
		for _, folder in ipairs(folders) do
			local okChildren, children = pcall(function()
				return folder:GetChildren()
			end)
			if okChildren then
				for _, child in ipairs(children) do
					local lower = string.lower(child.Name)
					if child.Name ~= folder.Name and not string.find(lower, "rem", 1, true) then
						if not seen[child.Name] and (child:IsA("StringValue") or child:IsA("Folder") or child:IsA("Configuration")) then
							seen[child.Name] = true
							table.insert(result, child.Name)
						end
					end
				end
			end
		end
	end)
	return result
end

local LOCATION_WORDS = {
	{ key = "cafe", label = "Cafe", words = { "cafe", "cafeteria" } },
	{ key = "gym", label = "Gym", words = { "gym" } },
	{ key = "courtyard", label = "Courtyard", words = { "courtyard", "yard" } },
	{ key = "ring", label = "Ring", words = { "ring", "arena" } },
	{ key = "spawn", label = "Spawn", words = { "spawn", "lobby" } },
}

function Game:Locations()
	local found = {}
	pcall(function()
		for _, object in ipairs(Workspace:GetDescendants()) do
			local lower = string.lower(object.Name)
			for _, entry in ipairs(LOCATION_WORDS) do
				if not found[entry.key] then
					for _, word in ipairs(entry.words) do
						if string.find(lower, word, 1, true) then
							local position = nil
							pcall(function()
								if object:IsA("BasePart") then
									position = object.Position
								elseif object:IsA("Model") then
									local pivot = object:GetPivot()
									position = pivot.Position
								elseif object:IsA("Attachment") then
									position = object.WorldPosition
								end
							end)
							if position then
								found[entry.key] = { key = entry.key, name = entry.label, position = position }
							end
							break
						end
					end
				end
			end
		end
	end)
	local list = {}
	for _, entry in ipairs(LOCATION_WORDS) do
		if found[entry.key] then
			table.insert(list, found[entry.key])
		end
	end
	return list
end

function Game:JobId()
	local ok, jobId = pcall(function()
		return game.JobId
	end)
	if ok and jobId then
		return jobId
	end
	return ""
end

function Game:IsFriend(player)
	if not LP or not player then
		return false
	end
	local ok, result = pcall(function()
		return LP:IsFriendsWith(player.UserId)
	end)
	return ok and result == true
end

-- ==========================================================================
-- Scheduler and feature context
-- ==========================================================================

local Scheduler = { tasks = {}, conn = nil }

function Scheduler:Add(task)
	table.insert(self.tasks, task)
end

function Scheduler:Step(dt)
	dt = tonumber(dt) or 0
	for index = #self.tasks, 1, -1 do
		local task = self.tasks[index]
		if task.dead then
			table.remove(self.tasks, index)
		else
			task.acc = task.acc + dt
			if task.acc >= task.interval then
				task.acc = 0
				local ok, err = pcall(task.fn, dt)
				if not ok then
					task.ctx:WarnOnce("task_error", "Task failed: " .. tostring(err))
				end
			end
		end
	end
end

function Scheduler:Start()
	if self.conn then
		return
	end
	self.conn = RunService.Heartbeat:Connect(function(dt)
		self:Step(dt)
	end)
end

function Scheduler:Stop()
	if self.conn then
		pcall(function()
			self.conn:Disconnect()
		end)
		self.conn = nil
	end
	for _, task in ipairs(self.tasks) do
		task.dead = true
	end
	self.tasks = {}
end

local Ctx = {}
Ctx.__index = Ctx

function Ctx.new(feature)
	return setmetatable({
		feature = feature,
		conns = {},
		warnings = {},
		state = {},
	}, Ctx)
end

function Ctx:Connect(signal, fn)
	local conn = signal:Connect(fn)
	table.insert(self.conns, conn)
	return conn
end

function Ctx:Every(interval, fn)
	local task = {
		ctx = self,
		interval = math.max(tonumber(interval) or 0, 0),
		acc = 0,
		fn = fn,
	}
	self.task = task
	Scheduler:Add(task)
	return task
end

function Ctx:Unavailable(reason)
	self._unavailable = reason or true
	return nil
end

function Ctx:IsUnavailable()
	return self._unavailable ~= nil
end

function Ctx:WarnOnce(key, message)
	key = tostring(key or message)
	if self.warnings[key] then
		return
	end
	self.warnings[key] = true
	if Script.Win then
		Script.Win:Log("[FIAS] " .. tostring(message), "warn")
	end
end

function Ctx:Toast(text, kind)
	if Script.Win then
		Script.Win:Notify({ Title = self.feature.Name, Content = tostring(text), Type = kind or "warn" })
	end
end

function Ctx:FlagOf(name)
	if self.feature._optionFlags and self.feature._optionFlags[name] then
		return self.feature._optionFlags[name]
	end
	return tostring(self.feature.Flag) .. "_" .. string.gsub(tostring(name), "%s+", "")
end

function Ctx:Get(flag)
	if not Script.Win then
		return nil
	end
	return Script.Win.flags[flag]
end

function Ctx:Number(name, default)
	local value = self:Get(self:FlagOf(name))
	if type(value) == "number" then
		return value
	end
	return default
end

function Ctx:Bool(name, default)
	local value = self:Get(self:FlagOf(name))
	if type(value) == "boolean" then
		return value
	end
	return default
end

function Ctx:String(name, default)
	local value = self:Get(self:FlagOf(name))
	if type(value) == "string" then
		return value
	end
	return default
end

function Ctx:Key(name, default)
	local value = self:Get(self:FlagOf(name))
	if value ~= nil then
		return value
	end
	return default
end

function Ctx:Remote(...)
	return Game:Remote(...)
end

function Ctx:Nearest(range, opts)
	return Game:Nearest(range, opts)
end

function Ctx:Cleanup(keepState)
	for _, conn in ipairs(self.conns) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	self.conns = {}
	if self.task then
		self.task.dead = true
		self.task = nil
	end
	if not keepState then
		self.state = {}
	end
end

-- ==========================================================================
-- Feature activation
-- ==========================================================================

local function setFeature(feature, enabled)
	enabled = enabled == true
	if feature._on == enabled then
		return
	end
	feature._on = enabled
	if not enabled then
		local ctx = feature._ctx
		feature._ctx = nil
		if ctx then
			if type(feature.Stop) == "function" then
				pcall(feature.Stop, ctx)
			end
			ctx:Cleanup()
		end
		return
	end

	local ctx = Ctx.new(feature)
	feature._ctx = ctx
	Game._currentFeature = feature.Name
	local ok, err = pcall(feature.Start, ctx)
	Game._currentFeature = nil
	if not ok then
		feature._on = false
		feature._ctx = nil
		ctx:Cleanup()
		if Script.Win then
			Script.Win:Log("[FIAS] " .. feature.Name .. " failed: " .. tostring(err), "error")
			Script.Win:Notify({ Title = feature.Name, Content = "Not available in this game build", Type = "error" })
		end
		return
	end
	if ctx:IsUnavailable() then
		feature._on = false
		feature._ctx = nil
		ctx:Cleanup()
		if Script.Win then
			local stated = tostring(ctx._unavailable)
			local reason = ctx._unavailableToast or "Not available in this game build"
			Script.Win:Log("[FIAS] " .. feature.Name .. " unavailable: " .. stated, "warn")
			Script.Win:Notify({ Title = feature.Name, Content = reason, Type = "warn" })
			Script.Win:SetFlag(feature.Flag, false)
			if feature.Card and feature.Card._descLabel then
				pcall(function()
					feature.Card._descLabel.Text = "Unavailable - " .. reason
				end)
			elseif feature.ToggleWidget and feature.ToggleWidget.Frame then
				pcall(function()
					local label = feature.ToggleWidget.Frame:FindFirstChild("FeatureName")
					if label then
						label.Text = tostring(feature.Name) .. " (Unavailable)"
					end
				end)
			end
		end
	end
end

Script.SetFeature = setFeature

local function define(category, name, spec)
	spec = spec or {}
	spec.Category = category
	spec.Name = name
	spec.Flag = spec.Flag or ("FIAS_" .. string.gsub(name, "%W+", ""))
	spec.Options = spec.Options or {}
	spec._optionFlags = {}
	if not Script.Features[category] then
		Script.Features[category] = {}
	end
	table.insert(Script.Features[category], spec)
	table.insert(Script.FeatureList, spec)
	Script.FeatureByName[name] = spec
	return spec
end

Script.ConnectionCount = function()
	return #Scheduler.tasks
end
-- ==========================================================================
-- Combat
-- ==========================================================================

local function attackRemote()
	return Game:Remote("attack", "hit", "punch", "damage", "melee", "swing", "combat")
end

local function targetRules(ctx)
	return {
		players = ctx:Bool("Players", true),
		npcs = ctx:Bool("NPCs", true),
		ignoreFriends = ctx:Bool("Ignore friends", true),
		ignoreKnocked = ctx:Bool("Ignore knocked", true),
	}
end

local function fireAndWarn(ctx, remote, key, ...)
	local ok = Game:Fire(remote, ...)
	if not ok then
		ctx:WarnOnce(key or "remote", "The remote refused a call; the game may have changed its arguments")
	end
	return ok
end

define("Combat", "Kill Aura", {
	Desc = "Hit every player or NPC inside the range.",
	Options = {
		{ type = "slider", Name = "Range", Min = 5, Max = 40, Default = 18, Step = 1, Suffix = " studs" },
		{ type = "slider", Name = "Hit delay", Min = 0.05, Max = 0.5, Default = 0.12, Step = 0.01, Decimals = 2, Suffix = "s" },
		{ type = "toggle", Name = "Players", Default = true },
		{ type = "toggle", Name = "NPCs", Default = true },
		{ type = "toggle", Name = "Ignore friends", Default = true },
		{ type = "toggle", Name = "Ignore knocked", Default = true },
	},
	Start = function(ctx)
		local remote = attackRemote()
		if not remote then
			return ctx:Unavailable("No attack remote in ReplicatedStorage")
		end
		ctx:Every(0.05, function()
			local delay = ctx:Number("Hit delay", 0.12)
			if os.clock() < (ctx.state.next or 0) then
				return
			end
			ctx.state.next = os.clock() + delay
			local range = ctx:Number("Range", 18)
			for _, target in ipairs(Game:Targets(targetRules(ctx))) do
				if Game:Distance(target) <= range then
					Game:Face(target.root.Position)
					fireAndWarn(ctx, remote, "aura", target.character)
				end
			end
		end)
	end,
})

define("Combat", "Hitbox Expander", {
	Desc = "Make your own hitbox larger and show it.",
	Options = {
		{ type = "slider", Name = "Size", Min = 2, Max = 30, Default = 6, Step = 1 },
		{ type = "toggle", Name = "Show hitbox", Default = true },
		{ type = "toggle", Name = "Ignore friends", Default = true },
		{ type = "toggle", Name = "NPCs", Default = true },
	},
	Start = function(ctx)
		local root = Game:Root()
		if not root then
			return ctx:Unavailable("No HumanoidRootPart")
		end
		ctx.state.root = root
		ctx.state.original = root.Size
		ctx:Every(0.4, function()
			local size = ctx:Number("Size", 6)
			pcall(function()
				root.Size = Vector3.new(size, size, size)
			end)
			local box = ctx.state.box
			if ctx:Bool("Show hitbox", true) then
				if not box then
					box = Instance.new("SelectionBox")
					box.Name = "FIAS_Hitbox"
					box.Adornee = root
					box.LineThickness = 0.02
					box.Color3 = Color3.fromRGB(0, 113, 244)
					box.Parent = root
					ctx.state.box = box
				end
				box.Adornee = root
			elseif box then
				pcall(function()
					box:Destroy()
				end)
				ctx.state.box = nil
			end
		end)
	end,
	Stop = function(ctx)
		if ctx.state.root and ctx.state.original then
			pcall(function()
				ctx.state.root.Size = ctx.state.original
			end)
		end
		if ctx.state.box then
			pcall(function()
				ctx.state.box:Destroy()
			end)
		end
	end,
})

define("Combat", "Aimbot", {
	Desc = "Hold the aim key to lock the camera, or fire without looking.",
	Options = {
		{ type = "dropdown", Name = "Mode", Values = { "Snap", "Silent" }, Default = "Snap" },
		{ type = "keybind", Name = "Aim key", Default = Enum.KeyCode.Q },
		{ type = "slider", Name = "Range", Min = 5, Max = 120, Default = 40, Step = 1, Suffix = " studs" },
		{ type = "toggle", Name = "Wall check", Default = true },
		{ type = "toggle", Name = "Ignore friends", Default = true },
	},
	Start = function(ctx)
		local mode = ctx:String("Mode", "Snap")
		local silent = mode == "Silent"
		local remote = nil
		if silent then
			remote = attackRemote()
			if not remote then
				return ctx:Unavailable("Silent aim needs an attack remote")
			end
		end
		local camera = Workspace.CurrentCamera
		ctx:Every(0, function()
			local key = ctx:Key("Aim key")
			if not key or not camera then
				return
			end
			local down = false
			pcall(function()
				down = UserInputService:IsKeyDown(key)
			end)
			if not down then
				ctx.state.target = nil
				return
			end
			local target = Game:Nearest(ctx:Number("Range", 40), {
				players = true,
				npcs = false,
				ignoreFriends = ctx:Bool("Ignore friends", true),
				ignoreKnocked = true,
			})
			if not target then
				return
			end
			if ctx:Bool("Wall check", true) then
				local blocked = false
				pcall(function()
					local origin = camera.CFrame.Position
					local direction = target.root.Position - origin
					local params = RaycastParams.new()
					params.FilterType = Enum.RaycastFilterType.Exclude
					params.FilterDescendantsInstances = { Game:Character() }
					local result = Workspace:Raycast(origin, direction, params)
					if result and result.Instance and not result.Instance:IsDescendantOf(target.character) then
						blocked = true
					end
				end)
				if blocked then
					return
				end
			end
			ctx.state.target = target
			pcall(function()
				camera.CFrame = CFrame.lookAt(camera.CFrame.Position, target.root.Position)
			end)
			if silent then
				fireAndWarn(ctx, remote, "silent", target.character)
			end
		end)
	end,
})

define("Combat", "Auto Connect", {
	Desc = "Repeat the basic connect attack.",
	Options = {
		{ type = "slider", Name = "Delay", Min = 0.05, Max = 1, Default = 0.2, Step = 0.01, Decimals = 2, Suffix = "s" },
	},
	Start = function(ctx)
		local remote = attackRemote()
		if not remote then
			return ctx:Unavailable("No attack remote in ReplicatedStorage")
		end
		ctx:Every(0.05, function()
			local rate = Script.AttackSpeed or 0
			local delay = ctx:Number("Delay", 0.2)
			if rate and rate > 0 then
				delay = math.min(delay, 1 / rate)
			end
			if os.clock() < (ctx.state.next or 0) then
				return
			end
			ctx.state.next = os.clock() + delay
			fireAndWarn(ctx, remote, "connect")
		end)
	end,
})

define("Combat", "Attack Speed", {
	Desc = "Client attack rate used by Auto Connect. Also set as an attribute when the game has one.",
	NoToggle = true,
	Options = {
		{
			type = "slider", Name = "Attacks", Min = 1, Max = 30, Default = 5, Step = 1, Suffix = "/s",
			OnOption = function(_, value)
				Script.AttackSpeed = value
				Game:SetNumber({ "attackspeed", "attack_speed" }, value)
			end,
		},
	},
})

local MOVE_SPEEDS = {
	{ name = "Punch Speed", move = "punch" },
	{ name = "Stomp Speed", move = "stomp" },
	{ name = "Heavy Speed", move = "heavy" },
	{ name = "Slam Speed", move = "slam" },
	{ name = "Weave Speed", move = "weave" },
}

for _, entry in ipairs(MOVE_SPEEDS) do
	define("Combat", entry.name, {
		Desc = "Client delay for the " .. entry.move .. " move.",
		NoToggle = true,
		Options = {
			{
				type = "slider", Name = "Delay", Min = 0.05, Max = 2, Default = 0.3, Step = 0.01, Decimals = 2, Suffix = "s",
				OnOption = function(ctx, value)
					local applied = Game:SetNumber({ entry.move .. "speed", entry.move .. "cooldown", entry.move .. "delay" }, value)
					if not applied then
						ctx:WarnOnce("speed", "No " .. entry.move .. " speed attribute in this build")
					end
				end,
			},
		},
	})
end

define("Combat", "Crit Booster", {
	Desc = "Ask the game for a crit on every hit when it exposes a crit value.",
	Start = function(ctx)
		local applied = Game:SetNumber({ "crit", "critical" }, 100)
		if not applied then
			local remote = Game:Remote("crit", "critical")
			if not remote then
				return ctx:Unavailable("No crit attribute or remote")
			end
			ctx:Every(0.5, function()
				fireAndWarn(ctx, remote, "crit", true)
			end)
			return
		end
		ctx:Every(2, function()
			Game:SetNumber({ "crit", "critical" }, 100)
		end)
	end,
})

define("Combat", "Hit Multiplier", {
	Desc = "Multiplier sent to the game when it exposes one.",
	NoToggle = true,
	Options = {
		{
			type = "slider", Name = "Multiplier", Min = 1, Max = 10, Default = 1, Step = 1, Suffix = "x",
			OnOption = function(ctx, value)
				if not Game:SetNumber({ "hitmultiplier", "hit_multiplier", "multiplier", "damage" }, value) then
					ctx:WarnOnce("multiplier", "No hit multiplier attribute in this build")
				end
			end,
		},
	},
})

define("Combat", "Auto Stomp", {
	Desc = "Fire the stomp remote at the nearest target.",
	Options = {
		{ type = "slider", Name = "Delay", Min = 0.1, Max = 1, Default = 0.35, Step = 0.01, Decimals = 2, Suffix = "s" },
	},
	Start = function(ctx)
		local remote = Game:Remote("stomp", "groundpound", "ground")
		if not remote then
			return ctx:Unavailable("No stomp remote in ReplicatedStorage")
		end
		ctx:Every(0.1, function()
			local target = Game:Nearest(20, { ignoreFriends = true })
			if target and os.clock() >= (ctx.state.next or 0) then
				ctx.state.next = os.clock() + ctx:Number("Delay", 0.35)
				Game:Face(target.root.Position)
				fireAndWarn(ctx, remote, "stomp", target.character)
			end
		end)
	end,
})

define("Combat", "Always Equip Fist", {
	Desc = "Keep the fist equipped through the game's equip remote when it has one.",
	Start = function(ctx)
		local remote = Game:Remote("equip", "fist", "weapon")
		if not remote then
			if not Game:FindAttribute({ "fist", "equipped" }) then
				return ctx:Unavailable("No equip remote or equip attribute")
			end
			Game:SetNumber({ "fist", "equipped" }, 1)
			return
		end
		ctx:Every(1, function()
			fireAndWarn(ctx, remote, "equip", "fist")
		end)
	end,
})

define("Combat", "Magnet Mode", {
	Desc = "Ask the game to pull targets toward you.",
	Options = {
		{ type = "slider", Name = "Distance", Min = 5, Max = 100, Default = 30, Step = 1, Suffix = " studs" },
	},
	Start = function(ctx)
		local remote = Game:Remote("magnet", "pull", "attract", "grab")
		if not remote then
			return ctx:Unavailable("No magnet or pull remote")
		end
		ctx:Every(0.4, function()
			fireAndWarn(ctx, remote, "magnet", ctx:Number("Distance", 30))
		end)
	end,
})

define("Combat", "Orbit", {
	Desc = "Turn the camera around the nearest player.",
	Options = {
		{ type = "slider", Name = "Speed", Min = 20, Max = 180, Default = 70, Step = 5, Suffix = " deg/s" },
	},
	Start = function(ctx)
		local camera = Workspace.CurrentCamera
		if not camera then
			return ctx:Unavailable("No camera")
		end
		ctx.state.angle = 0
		ctx:Every(0, function(dt)
			local target = Game:Nearest(80, { players = true, npcs = false })
			if not target then
				return
			end
			ctx.state.angle = (ctx.state.angle or 0) + math.rad(ctx:Number("Speed", 70)) * (dt or 0)
			local angle = ctx.state.angle
			local centre = target.root.Position + Vector3.new(0, 3, 0)
			local offset = Vector3.new(math.cos(angle) * 10, 5, math.sin(angle) * 10)
			pcall(function()
				camera.CFrame = CFrame.lookAt(centre + offset, centre)
			end)
		end)
	end,
})

define("Combat", "Anti-Knockback", {
	Desc = "Remove force movers that other players add to your character.",
	Start = function(ctx)
		ctx:Every(0.1, function()
			local character = Game:Character()
			if not character then
				return
			end
			for _, item in ipairs(character:GetDescendants()) do
				local ok, remove = pcall(function()
					return item:IsA("BodyVelocity") or item:IsA("BodyAngularVelocity") or item:IsA("VectorForce")
				end)
				if ok and remove then
					pcall(function()
						item:Destroy()
					end)
				end
			end
		end)
	end,
})

define("Combat", "No Weave Stun", {
	Desc = "Keep the stun flag down when the game exposes one.",
	Start = function(ctx)
		local key = Game:FindAttribute({ "stun", "weavestun" })
		if not key then
			return ctx:Unavailable("No stun attribute")
		end
		ctx:Every(0.2, function()
			pcall(function()
				LP:SetAttribute(key, 0)
			end)
			pcall(function()
				local humanoid = Game:Humanoid()
				if humanoid then
					humanoid.PlatformStand = false
				end
			end)
		end)
	end,
})

define("Combat", "Headless", {
	Desc = "Hide the head locally. Other players still see it.",
	Start = function(ctx)
		local character = Game:Character()
		local head = character and character:FindFirstChild("Head")
		if not head then
			return ctx:Unavailable("No character head")
		end
		ctx.state.head = head
		ctx.state.transparency = head.Transparency
		ctx.state.localModifier = head.LocalTransparencyModifier
		pcall(function()
			head.Transparency = 1
			head.LocalTransparencyModifier = 1
		end)
	end,
	Stop = function(ctx)
		local head = ctx.state.head
		if head then
			pcall(function()
				head.Transparency = ctx.state.transparency or 0
				head.LocalTransparencyModifier = ctx.state.localModifier or 0
			end)
		end
	end,
})

define("Combat", "Fling Target", {
	Desc = "Push velocity into the nearest player. Works only where you own the network.",
	Options = {
		{ type = "slider", Name = "Power", Min = 100, Max = 5000, Default = 1200, Step = 100 },
	},
	Start = function(ctx)
		ctx:Every(0.6, function()
			local target = Game:Nearest(25, { players = true, npcs = false })
			if not target then
				return
			end
			local power = ctx:Number("Power", 1200)
			local ok = pcall(function()
				target.root.AssemblyLinearVelocity = Vector3.new(power, power, power)
			end)
			if not ok then
				ctx:WarnOnce("fling", "The server owns that character, so the fling did nothing")
			end
		end)
	end,
})

define("Combat", "Auto Win Struggle", {
	Desc = "Fire the struggle remote while it exists.",
	Start = function(ctx)
		local remote = Game:Remote("struggle", "win", "mash")
		if not remote then
			return ctx:Unavailable("No struggle remote")
		end
		ctx:Every(0.1, function()
			fireAndWarn(ctx, remote, "struggle")
		end)
	end,
})

-- ==========================================================================
-- Rage
-- ==========================================================================

define("Rage", "Silent Hit", {
	Desc = "Fire the hit remote at the nearest player without moving the camera.",
	Options = {
		{ type = "slider", Name = "Delay", Min = 0.05, Max = 1, Default = 0.15, Step = 0.01, Decimals = 2, Suffix = "s" },
		{ type = "slider", Name = "Range", Min = 5, Max = 150, Default = 45, Step = 1, Suffix = " studs" },
	},
	Start = function(ctx)
		local remote = attackRemote()
		if not remote then
			return ctx:Unavailable("No attack remote in ReplicatedStorage")
		end
		ctx:Every(0.05, function()
			if os.clock() < (ctx.state.next or 0) then
				return
			end
			local target = Game:Nearest(ctx:Number("Range", 45), { ignoreFriends = true, players = true, npcs = false })
			if target then
				ctx.state.next = os.clock() + ctx:Number("Delay", 0.15)
				fireAndWarn(ctx, remote, "silenthit", target.character)
			end
		end)
	end,
})

define("Rage", "Silent Stomp", {
	Desc = "Fire the stomp remote at the nearest player without moving.",
	Start = function(ctx)
		local remote = Game:Remote("stomp", "groundpound")
		if not remote then
			return ctx:Unavailable("No stomp remote")
		end
		ctx:Every(0.3, function()
			local target = Game:Nearest(40, { players = true, npcs = false })
			if target then
				fireAndWarn(ctx, remote, "silentstomp", target.character)
			end
		end)
	end,
})

define("Rage", "Hit Through Weaves", {
	Desc = "Send hits with the ignore-weave flag when the attack remote takes one.",
	Start = function(ctx)
		local remote = attackRemote()
		if not remote then
			return ctx:Unavailable("No attack remote")
		end
		ctx:Every(0.3, function()
			local target = Game:Nearest(40, { ignoreFriends = true })
			if target then
				fireAndWarn(ctx, remote, "weavehit", target.character, true)
			end
		end)
	end,
})

define("Rage", "Auto Weave", {
	Desc = "Fire the weave remote on a timer.",
	Options = {
		{ type = "slider", Name = "Delay", Min = 0.1, Max = 2, Default = 0.5, Step = 0.01, Decimals = 2, Suffix = "s" },
	},
	Start = function(ctx)
		if not Game:CommandRemote() then
			return ctx:Unavailable("No Communicate remote")
		end
		ctx:Every(0.1, function()
			if os.clock() < (ctx.state.next or 0) then
				return
			end
			ctx.state.next = os.clock() + ctx:Number("Delay", 0.5)
			Game:SendCommand("Auto Weave", "Weave")
		end)
	end,
})

define("Rage", "Weave Glide", {
	Desc = "Dash forward while you move. Local movement, so it works without remotes.",
	Options = {
		{ type = "slider", Name = "Distance", Min = 2, Max = 60, Default = 12, Step = 1, Suffix = " studs" },
		{ type = "slider", Name = "Power", Min = 5, Max = 150, Default = 35, Step = 5 },
		{ type = "slider", Name = "Debounce", Min = 0.1, Max = 2, Default = 0.35, Step = 0.01, Decimals = 2, Suffix = "s" },
	},
	Start = function(ctx)
		ctx:Every(0.05, function()
			if os.clock() < (ctx.state.next or 0) then
				return
			end
			local humanoid = Game:Humanoid()
			local root = Game:Root()
			if not humanoid or not root or humanoid.MoveDirection.Magnitude < 0.1 then
				return
			end
			local direction = humanoid.MoveDirection.Unit
			ctx.state.next = os.clock() + ctx:Number("Debounce", 0.35)
			pcall(function()
				root.CFrame = root.CFrame + direction * ctx:Number("Distance", 12)
				root.AssemblyLinearVelocity = direction * ctx:Number("Power", 35) + Vector3.new(0, 15, 0)
			end)
			-- The game's own weave command, on the real path when it exists.
			Game:SendCommand("Weave Glide", "Weave")
		end)
	end,
})

define("Rage", "Player Throw", {
	Desc = "Fire the throw remote at the nearest player.",
	Start = function(ctx)
		if not Game:CommandRemote() then
			return ctx:Unavailable("No Communicate remote")
		end
		ctx:Every(0.6, function()
			local target = Game:Nearest(20, { players = true, npcs = false })
			if target then
				Game:Face(target.root.Position)
				Game:SendCommand("Player Throw", "Throw")
			end
		end)
	end,
})

define("Rage", "Reset Direction", {
	Desc = "Face the camera direction again after a throw.",
	Button = true,
	Action = function()
		local root = Game:Root()
		local camera = Workspace.CurrentCamera
		if not root or not camera then
			return false, "No character"
		end
		pcall(function()
			root.CFrame = CFrame.lookAt(root.Position, root.Position + camera.CFrame.LookVector)
		end)
		return true
	end,
})
-- ==========================================================================
-- Farm
-- ==========================================================================

function Game:ShopItems()
	local seen, result = {}, {}
	pcall(function()
		for _, object in ipairs(ReplicatedStorage:GetDescendants()) do
			local lower = string.lower(object.Name)
			if object:IsA("Folder") or object:IsA("Configuration") then
				if string.find(lower, "shop", 1, true) or string.find(lower, "weapon", 1, true) then
					for _, child in ipairs(object:GetChildren()) do
						if not seen[child.Name] then
							seen[child.Name] = true
							table.insert(result, child.Name)
						end
					end
				end
			end
		end
	end)
	return result
end

function Game:Rings()
	local result = {}
	local seen = {}
	pcall(function()
		for _, object in ipairs(Workspace:GetDescendants()) do
			local lower = string.lower(object.Name)
			if string.find(lower, "ring", 1, true) and not seen[object] then
				seen[object] = true
				local position = nil
				pcall(function()
					if object:IsA("BasePart") then
						position = object.Position
					elseif object:IsA("Model") then
						position = object:GetPivot().Position
					end
				end)
				if position then
					table.insert(result, { name = object.Name, position = position })
				end
			end
		end
	end)
	if #result == 0 then
		for _, location in ipairs(self:Locations()) do
			if location.key == "ring" then
				table.insert(result, { name = location.name, position = location.position })
			end
		end
	end
	return result
end

define("Farm", "Auto Farm", {
	Desc = "Kill NPCs, move to them, and stop after a set number of kills.",
	Options = {
		{ type = "toggle", Name = "Kill bots", Default = true },
		{ type = "dropdown", Name = "Travel", Values = { "Teleport to bot", "Under feet", "Above" }, Default = "Teleport to bot" },
		{ type = "slider", Name = "Attack delay", Min = 0.05, Max = 1, Default = 0.2, Step = 0.01, Decimals = 2, Suffix = "s" },
		{ type = "slider", Name = "Stop at kills", Min = 0, Max = 500, Default = 0, Step = 1 },
	},
	Start = function(ctx)
		local remote = attackRemote()
		if not remote then
			return ctx:Unavailable("No attack remote in ReplicatedStorage")
		end
		if #Game:NPCs() == 0 then
			return ctx:Unavailable("No NPCs in the map")
		end
		ctx.state.kills = 0
		ctx.state.dead = {}
		ctx:Every(0.1, function()
			local limit = ctx:Number("Stop at kills", 0)
			if limit > 0 and ctx.state.kills >= limit then
				ctx:Toast("Stopped at " .. tostring(ctx.state.kills) .. " kills", "success")
				Script.SetFeature(ctx.feature, false)
				if Script.Win then
					Script.Win:SetFlag(ctx.feature.Flag, false)
				end
				return
			end
			local target = Game:Nearest(500, { players = false, npcs = true })
			if not target then
				return
			end
			if target.humanoid.Health <= 0 then
				if not ctx.state.dead[target.character] then
					ctx.state.dead[target.character] = true
					ctx.state.kills = ctx.state.kills + 1
				end
				return
			end
			if os.clock() < (ctx.state.next or 0) then
				return
			end
			ctx.state.next = os.clock() + ctx:Number("Attack delay", 0.2)
			local mode = ctx:String("Travel", "Teleport to bot")
			local position = target.root.Position
			if mode == "Under feet" then
				position = position - Vector3.new(0, 4, 0)
			elseif mode == "Above" then
				position = position + Vector3.new(0, 6, 0)
			end
			Game:Teleport(position + Vector3.new(0, 3, 0))
			Game:Face(target.root.Position)
			fireAndWarn(ctx, remote, "farm", target.character)
		end)
	end,
})

define("Farm", "Auto Progress Styles", {
	Desc = "Cycle the styles the game lists.",
	Options = {
		{ type = "slider", Name = "Delay", Min = 1, Max = 20, Default = 4, Step = 1, Suffix = "s" },
	},
	Start = function(ctx)
		local styles = Game:Styles()
		if #styles == 0 then
			return ctx:Unavailable("No style list in ReplicatedStorage")
		end
		local remote = Game:Remote("style", "progress", "evolve")
		if not remote then
			return ctx:Unavailable("No style remote")
		end
		ctx.state.index = 1
		ctx:Every(1, function()
			if os.clock() < (ctx.state.next or 0) then
				return
			end
			ctx.state.next = os.clock() + ctx:Number("Delay", 4)
			local style = styles[ctx.state.index]
			ctx.state.index = (ctx.state.index % #styles) + 1
			fireAndWarn(ctx, remote, "style", style)
		end)
	end,
})

define("Farm", "Claim Bounty", {
	Desc = "Claim the bounty when the game has a claim remote.",
	Start = function(ctx)
		local remote = Game:Remote("bounty", "claim")
		if not remote then
			return ctx:Unavailable("No bounty remote")
		end
		ctx:Every(3, function()
			fireAndWarn(ctx, remote, "bounty")
		end)
	end,
})

define("Farm", "Auto Quest", {
	Desc = "Talk to the quest remote on a timer.",
	Start = function(ctx)
		local remote = Game:Remote("quest", "mission", "task")
		if not remote then
			return ctx:Unavailable("No quest remote")
		end
		ctx:Every(3, function()
			fireAndWarn(ctx, remote, "quest")
		end)
	end,
})

define("Farm", "Auto Buy Weapons", {
	Desc = "Buy the chosen shop item when a buy remote exists.",
	Options = {
		{ type = "slider", Name = "Delay", Min = 1, Max = 30, Default = 8, Step = 1, Suffix = "s" },
	},
	Start = function(ctx)
		local remote = Game:Remote("buy", "purchase", "shop")
		if not remote then
			return ctx:Unavailable("No buy remote")
		end
		local items = Game:ShopItems()
		if #items == 0 then
			return ctx:Unavailable("No shop list in ReplicatedStorage")
		end
		ctx.state.index = 1
		ctx:Every(1, function()
			if os.clock() < (ctx.state.next or 0) then
				return
			end
			ctx.state.next = os.clock() + ctx:Number("Delay", 8)
			local item = items[ctx.state.index]
			ctx.state.index = (ctx.state.index % #items) + 1
			fireAndWarn(ctx, remote, "buy", item)
		end)
	end,
})

define("Farm", "Respect Farm", {
	Desc = "Stand in a ring and send the respect remote.",
	Options = {
		{ type = "slider", Name = "Delay", Min = 0.5, Max = 10, Default = 2, Step = 0.5, Decimals = 1, Suffix = "s" },
	},
	Start = function(ctx)
		local rings = Game:Rings()
		if #rings == 0 then
			return ctx:Unavailable("No ring in the map")
		end
		local remote = Game:Remote("respect", "like", "rep")
		if not remote then
			return ctx:Unavailable("No respect remote")
		end
		local ring = rings[1]
		Game:Teleport(ring.position + Vector3.new(0, 3, 0))
		ctx:Every(0.5, function()
			if os.clock() < (ctx.state.next or 0) then
				return
			end
			ctx.state.next = os.clock() + ctx:Number("Delay", 2)
			Game:Teleport(ring.position + Vector3.new(0, 3, 0))
			fireAndWarn(ctx, remote, "respect")
		end)
	end,
})

define("Farm", "Pickup", {
	Desc = "Send the Pickup command on the real Communicate path.",
	Button = true,
	Action = function()
		if Game:SendCommand("Pickup", "Pickup") then
			return true, "Pickup sent"
		end
		return false, "No Communicate remote"
	end,
})

define("Farm", "Money Farmer", {
	Desc = "Collect money through the game remote.",
	Start = function(ctx)
		local remote = Game:Remote("money", "cash", "collect", "coin", "income")
		if not remote then
			return ctx:Unavailable("No money remote")
		end
		ctx:Every(2, function()
			fireAndWarn(ctx, remote, "money")
		end)
	end,
})

define("Farm", "Auto Server Hop", {
	Desc = "Move to another server when this one is quiet. Uses the same hop code as Utility.",
	Options = {
		{ type = "slider", Name = "Delay", Min = 30, Max = 900, Default = 300, Step = 30, Suffix = "s" },
	},
	Start = function(ctx)
		ctx:Every(10, function()
			if os.clock() < (ctx.state.next or 0) then
				return
			end
			ctx.state.next = os.clock() + ctx:Number("Delay", 300)
			Script.ServerHop()
		end)
	end,
})

define("Farm", "Anti-AFK", {
	Desc = "Send a small input every minute so the server does not kick you.",
	Start = function(ctx)
		local virtualUser = nil
		pcall(function()
			virtualUser = game:GetService("VirtualUser")
		end)
		if not virtualUser then
			return ctx:Unavailable("No VirtualUser service")
		end
		ctx:Every(60, function()
			pcall(function()
				virtualUser:CaptureController()
				virtualUser:ClickButton2(Vector2.new(0, 0))
			end)
		end)
	end,
})

-- ==========================================================================
-- Movement
-- ==========================================================================

local WALK_FLAG = "FIAS_WalkSpeed_Value"
local JUMP_FLAG = "FIAS_JumpPower_Value"

define("Movement", "WalkSpeed", {
	Desc = "Set walk speed. The keeper task puts it back if the game resets it.",
	NoToggle = true,
	Options = {
		{
			type = "slider", Name = "Value", Flag = WALK_FLAG, Min = 16, Max = 500, Default = 16, Step = 1,
			OnOption = function(_, value)
				local humanoid = Game:Humanoid()
				if humanoid then
					pcall(function()
						humanoid.WalkSpeed = value
					end)
				end
			end,
		},
	},
})

define("Movement", "JumpPower", {
	Desc = "Set jump power.",
	NoToggle = true,
	Options = {
		{
			type = "slider", Name = "Value", Flag = JUMP_FLAG, Min = 50, Max = 500, Default = 50, Step = 1,
			OnOption = function(_, value)
				local humanoid = Game:Humanoid()
				if humanoid then
					pcall(function()
						humanoid.UseJumpPower = true
						humanoid.JumpPower = value
					end)
				end
			end,
		},
	},
})

define("Movement", "Infinite Jump", {
	Desc = "Jump again in the air.",
	Start = function(ctx)
		local function jump()
			local humanoid = Game:Humanoid()
			if humanoid then
				pcall(function()
					humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
				end)
				pcall(function()
					humanoid.Jump = true
				end)
			end
		end
		ctx:Connect(UserInputService.JumpRequest, jump)
		ctx:Every(0.2, function()
			local humanoid = Game:Humanoid()
			if humanoid and humanoid:GetState() == Enum.HumanoidStateType.Freefall then
				pcall(function()
					humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
				end)
			end
		end)
	end,
})

define("Movement", "Flight", {
	Desc = "Fly with WASD and space. Local movement.",
	Options = {
		{ type = "slider", Name = "Speed", Min = 10, Max = 300, Default = 70, Step = 5 },
	},
	Start = function(ctx)
		local character = Game:Character()
		local root = Game:Root()
		if not character or not root then
			return ctx:Unavailable("No character")
		end
		local body = Instance.new("BodyVelocity")
		body.Name = "FIAS_Flight"
		body.MaxForce = Vector3.new(1e5, 1e5, 1e5)
		body.Velocity = Vector3.new(0, 0, 0)
		body.Parent = root
		ctx.state.body = body
		ctx:Every(0, function()
			local camera = Workspace.CurrentCamera
			if not camera then
				return
			end
			local direction = Vector3.new(0, 0, 0)
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then
				direction = direction + camera.CFrame.LookVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then
				direction = direction - camera.CFrame.LookVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then
				direction = direction - camera.CFrame.RightVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then
				direction = direction + camera.CFrame.RightVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
				direction = direction + Vector3.new(0, 1, 0)
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
				direction = direction - Vector3.new(0, 1, 0)
			end
			if direction.Magnitude > 0 then
				direction = direction.Unit
			end
			body.Velocity = direction * ctx:Number("Speed", 70)
		end)
	end,
	Stop = function(ctx)
		if ctx.state.body then
			pcall(function()
				ctx.state.body:Destroy()
			end)
		end
	end,
})

define("Movement", "Float", {
	Desc = "Hover in place.",
	Start = function(ctx)
		local root = Game:Root()
		if not root then
			return ctx:Unavailable("No character")
		end
		local body = Instance.new("BodyVelocity")
		body.Name = "FIAS_Float"
		body.MaxForce = Vector3.new(1e5, 1e5, 1e5)
		body.Velocity = Vector3.new(0, 0, 0)
		body.Parent = root
		ctx.state.body = body
	end,
	Stop = function(ctx)
		if ctx.state.body then
			pcall(function()
				ctx.state.body:Destroy()
			end)
		end
	end,
})

define("Movement", "Noclip", {
	Desc = "Walk through walls. Client side only.",
	Start = function(ctx)
		ctx:Every(0.1, function()
			local character = Game:Character()
			if not character then
				return
			end
			for _, part in ipairs(character:GetDescendants()) do
				local ok, isPart = pcall(function()
					return part:IsA("BasePart")
				end)
				if ok and isPart then
					pcall(function()
						part.CanCollide = false
					end)
				end
			end
		end)
	end,
	Stop = function(ctx)
		local character = Game:Character()
		if not character then
			return
		end
		for _, part in ipairs(character:GetDescendants()) do
			local ok, isPart = pcall(function()
				return part:IsA("BasePart")
			end)
			if ok and isPart then
				pcall(function()
					part.CanCollide = true
				end)
			end
		end
	end,
})

define("Movement", "Free Camera", {
	Desc = "Move the camera away from the body.",
	Options = {
		{ type = "slider", Name = "Speed", Min = 10, Max = 200, Default = 55, Step = 5 },
	},
	Start = function(ctx)
		local camera = Workspace.CurrentCamera
		if not camera then
			return ctx:Unavailable("No camera")
		end
		ctx.state.originalType = camera.CameraType
		pcall(function()
			camera.CameraType = Enum.CameraType.Scriptable
		end)
		ctx:Every(0, function(dt)
			local speed = ctx:Number("Speed", 55) * (dt or 0)
			local move = Vector3.new(0, 0, 0)
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then
				move = move + camera.CFrame.LookVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then
				move = move - camera.CFrame.LookVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then
				move = move - camera.CFrame.RightVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then
				move = move + camera.CFrame.RightVector
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
				move = move + Vector3.new(0, 1, 0)
			end
			pcall(function()
				camera.CFrame = camera.CFrame + move * speed
			end)
		end)
	end,
	Stop = function(ctx)
		local camera = Workspace.CurrentCamera
		if camera then
			pcall(function()
				camera.CameraType = ctx.state.originalType or Enum.CameraType.Custom
			end)
		end
	end,
})

define("Movement", "Weave Glide Distance", {
	Desc = "Sets the distance used by Rage > Weave Glide.",
	NoToggle = true,
	Options = {
		{
			type = "slider", Name = "Distance", Min = 2, Max = 60, Default = 12, Step = 1, Suffix = " studs",
			OnOption = function(_, value)
				local glide = Script.FeatureByName["Weave Glide"]
				if glide and glide._optionFlags["Distance"] and Script.Win then
					Script.Win:SetFlag(glide._optionFlags["Distance"], value)
				end
			end,
		},
	},
})

define("Movement", "Gravity", {
	Desc = "Set world gravity.",
	NoToggle = true,
	Options = {
		{
			type = "slider", Name = "Value", Flag = "FIAS_Gravity_Value", Min = 0, Max = 250, Default = 196, Step = 2,
			OnOption = function(_, value)
				pcall(function()
					Workspace.Gravity = value
				end)
			end,
		},
	},
})

define("Movement", "Stretch Resolution", {
	Desc = "Wider camera field of view presets. The screen itself cannot change size.",
	NoToggle = true,
	Options = {
		{
			type = "dropdown", Name = "Preset", Values = { "Default", "Wide", "Very wide", "Square" }, Default = "Default",
			OnOption = function(_, value)
				local presets = { Default = 70, Wide = 90, ["Very wide"] = 110, Square = 60 }
				local camera = Workspace.CurrentCamera
				if camera then
					pcall(function()
						camera.FieldOfView = presets[value] or 70
					end)
				end
			end,
		},
	},
})

-- ==========================================================================
-- Visuals
-- ==========================================================================

local function characterBillboard(character, text, color)
	local head = character and (character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart"))
	if not head then
		return nil
	end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "FIAS_ESP"
	billboard.Size = UDim2.fromOffset(180, 36)
	billboard.StudsOffset = Vector3.new(0, 2.5, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = head
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 12
	label.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0.4
	label.Text = text
	label.Parent = billboard
	return billboard
end

local function updateESP(ctx, opts)
	local drawing = rawget(ENV, "Drawing")
	local targets = Game:Targets({
		players = opts.players ~= false,
		npcs = opts.npcs == true,
		ignoreFriends = opts.ignoreFriends == true,
		ignoreKnocked = false,
	})
	local seen = {}
	for _, target in ipairs(targets) do
		local key = target.character
		seen[key] = true
		local label = nil
		if ctx.state.labels and ctx.state.labels[key] then
			label = ctx.state.labels[key]
		end
		if not label or not label.Parent then
			local humanoid = target.humanoid
			local parts = {}
			if opts.name ~= false then
				table.insert(parts, target.player and target.player.Name or target.character.Name)
			end
			if opts.health == true then
				table.insert(parts, "HP " .. tostring(math.floor(humanoid.Health)))
			end
			if opts.distance ~= false then
				table.insert(parts, tostring(math.floor(Game:Distance(target))) .. "m")
			end
			label = characterBillboard(target.character, table.concat(parts, "  "), opts.color)
			ctx.state.labels = ctx.state.labels or {}
			ctx.state.labels[key] = label
		else
			local humanoid = target.humanoid
			local parts = {}
			if opts.name ~= false then
				table.insert(parts, target.player and target.player.Name or target.character.Name)
			end
			if opts.health == true then
				table.insert(parts, "HP " .. tostring(math.floor(humanoid.Health)))
			end
			if opts.distance ~= false then
				table.insert(parts, tostring(math.floor(Game:Distance(target))) .. "m")
			end
			pcall(function()
				label.Enabled = true
			end)
			local textLabel = label:FindFirstChildOfClass("TextLabel")
			if textLabel then
				textLabel.Text = table.concat(parts, "  ")
			end
		end
	end
	if ctx.state.labels then
		for character, label in pairs(ctx.state.labels) do
			if not seen[character] then
				if label and label.Parent then
					pcall(function()
						label:Destroy()
					end)
				end
				ctx.state.labels[character] = nil
			end
		end
	end
end

-- Drawing based player ESP -------------------------------------------------

local function espTargetColor(target)
	local color = Color3.fromRGB(255, 255, 255)
	pcall(function()
		if target.player and target.player.TeamColor then
			color = target.player.TeamColor.Color
		end
	end)
	return color
end

local function espCameraBox(character)
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local viewport = camera.ViewportSize
	local cf, size = nil, nil
	pcall(function()
		cf, size = character:GetBoundingBox()
	end)
	local corners = {}
	if cf and size then
		for sx = -1, 1, 2 do
			for sy = -1, 1, 2 do
				for sz = -1, 1, 2 do
					table.insert(corners, cf * Vector3.new(size.X / 2 * sx, size.Y / 2 * sy, size.Z / 2 * sz))
				end
			end
		end
	else
		local root = character:FindFirstChild("HumanoidRootPart")
		if not root then
			return nil
		end
		table.insert(corners, root.Position + Vector3.new(1, 2, 0))
		table.insert(corners, root.Position + Vector3.new(-1, 2, 0))
		table.insert(corners, root.Position + Vector3.new(1, -1, 0))
		table.insert(corners, root.Position + Vector3.new(-1, -1, 0))
	end
	local minX, minY, maxX, maxY = nil, nil, nil, nil
	local depthSeen = false
	for _, world in ipairs(corners) do
		local screen = nil
		local onScreen = false
		local ok = pcall(function()
			screen, onScreen = camera:WorldToViewportPoint(world)
		end)
		if ok and screen and screen.Z and screen.Z > 0 then
			depthSeen = true
			minX = minX and math.min(minX, screen.X) or screen.X
			maxX = maxX and math.max(maxX, screen.X) or screen.X
			minY = minY and math.min(minY, screen.Y) or screen.Y
			maxY = maxY and math.max(maxY, screen.Y) or screen.Y
		end
	end
	if not depthSeen or not minX then
		return nil
	end
	local width = math.max(maxX - minX, 8)
	local height = math.max(maxY - minY, 14)
	if viewport then
		if maxX < 0 or minY > viewport.Y or minX > viewport.X or maxY < 0 then
			return nil
		end
	end
	return minX, minY, width, height
end

local ESP_LINE_COUNT = 8

local function newDrawingObject(kind)
	local drawing = rawget(ENV, "Drawing")
	if type(drawing) ~= "table" or type(drawing.new) ~= "function" then
		return nil
	end
	local ok, object = pcall(function()
		return drawing.new(kind)
	end)
	if ok then
		return object
	end
	return nil
end

local function setDrawing(object, key, value)
	if object then
		pcall(function()
			object[key] = value
		end)
	end
end

local function makeDrawingESP()
	local objects = { lines = {} }
	objects.box = newDrawingObject("Square")
	objects.tracer = newDrawingObject("Line")
	objects.name = newDrawingObject("Text")
	objects.distance = newDrawingObject("Text")
	objects.healthBg = newDrawingObject("Square")
	objects.healthFill = newDrawingObject("Square")
	for index = 1, ESP_LINE_COUNT do
		objects.lines[index] = newDrawingObject("Line")
	end
	if not objects.box then
		for _, object in pairs(objects) do
			if type(object) == "table" and object.Remove then
				pcall(function()
					object:Remove()
				end)
			end
		end
		return nil
	end
	setDrawing(objects.box, "Thickness", 2)
	setDrawing(objects.box, "Filled", false)
	setDrawing(objects.box, "Transparency", 1)
	setDrawing(objects.tracer, "Thickness", 1)
	setDrawing(objects.tracer, "Transparency", 1)
	setDrawing(objects.name, "Size", 13)
	setDrawing(objects.name, "Center", true)
	setDrawing(objects.name, "Outline", true)
	setDrawing(objects.name, "OutlineColor", Color3.fromRGB(0, 0, 0))
	setDrawing(objects.distance, "Size", 12)
	setDrawing(objects.distance, "Center", true)
	setDrawing(objects.distance, "Outline", true)
	setDrawing(objects.healthBg, "Filled", true)
	setDrawing(objects.healthBg, "Color", Color3.fromRGB(0, 0, 0))
	setDrawing(objects.healthBg, "Transparency", 0.35)
	setDrawing(objects.healthFill, "Filled", true)
	for _, line in ipairs(objects.lines) do
		setDrawing(line, "Thickness", 2)
		setDrawing(line, "Transparency", 1)
	end
	local drawing = rawget(ENV, "Drawing")
	if drawing and drawing.Fonts then
		setDrawing(objects.name, "Font", drawing.Fonts.UI or 0)
		setDrawing(objects.distance, "Font", drawing.Fonts.UI or 0)
	end
	return objects
end

local function removeDrawingESP(objects)
	if not objects then
		return
	end
	for key, object in pairs(objects) do
		if type(object) == "table" and object.Remove then
			pcall(function()
				object:Remove()
			end)
		elseif key == "lines" then
			for _, line in ipairs(object) do
				pcall(function()
					line:Remove()
				end)
			end
		end
	end
end

local function renderPlayerESP(ctx)
	local drawing = rawget(ENV, "Drawing")
	local camera = Workspace.CurrentCamera
	if not drawing or not camera then
		return
	end
	local viewport = camera.ViewportSize
	local showBox = ctx:Bool("Box", true)
	local cornersOnly = ctx:Bool("Corner box", false)
	local showName = ctx:Bool("Name", true)
	local showHealth = ctx:Bool("Health", true)
	local showDistance = ctx:Bool("Distance", true)
	local showTracer = ctx:Bool("Tracers", true)
	local targets = Game:Targets({
		players = true,
		npcs = false,
		ignoreFriends = ctx:Bool("Ignore friends", true),
		ignoreKnocked = true,
	})
	local seen = {}
	for _, target in ipairs(targets) do
		local character = target.character
		local humanoid = target.humanoid
		if humanoid.Health > 0 then
			local x, y, width, height = espCameraBox(character)
			if x then
				seen[character] = true
				local objects = ctx.state.objects[character]
				if not objects then
					objects = makeDrawingESP()
					ctx.state.objects[character] = objects
				end
				if objects then
					local color = espTargetColor(target)
					if objects.box then
						setDrawing(objects.box, "Color", color)
						setDrawing(objects.box, "Position", Vector2.new(x, y))
						setDrawing(objects.box, "Size", Vector2.new(width, height))
						setDrawing(objects.box, "Visible", showBox and not cornersOnly)
					end
					local length = math.max(4, math.min(width, height) * 0.2)
					local segments = {
						{ x, y, x + length, y },
						{ x, y, x, y + length },
						{ x + width - length, y, x + width, y },
						{ x + width, y, x + width, y + length },
						{ x, y + height, x + length, y + height },
						{ x, y + height - length, x, y + height },
						{ x + width - length, y + height, x + width, y + height },
						{ x + width, y + height - length, x + width, y + height },
					}
					for index, line in ipairs(objects.lines) do
						local segment = segments[index]
						setDrawing(line, "Color", color)
						setDrawing(line, "From", Vector2.new(segment[1], segment[2]))
						setDrawing(line, "To", Vector2.new(segment[3], segment[4]))
						setDrawing(line, "Visible", showBox and cornersOnly)
					end
					if objects.tracer and viewport then
						setDrawing(objects.tracer, "Color", color)
						setDrawing(objects.tracer, "From", Vector2.new(viewport.X / 2, viewport.Y))
						setDrawing(objects.tracer, "To", Vector2.new(x + width / 2, y + height))
						setDrawing(objects.tracer, "Visible", showTracer)
					end
					if objects.name then
						setDrawing(objects.name, "Color", color)
						setDrawing(objects.name, "Text", target.player and target.player.Name or character.Name)
						setDrawing(objects.name, "Position", Vector2.new(x + width / 2, y - 16))
						setDrawing(objects.name, "Visible", showName)
					end
					local ratio = 1
					pcall(function()
						local maxHealth = humanoid.MaxHealth
						if maxHealth and maxHealth > 0 then
							ratio = humanoid.Health / maxHealth
						end
					end)
					if ratio < 0 then
						ratio = 0
					elseif ratio > 1 then
						ratio = 1
					end
					local barHeight = math.max(height - 4, 2)
					if objects.healthBg then
						setDrawing(objects.healthBg, "Position", Vector2.new(x + 2, y + 2))
						setDrawing(objects.healthBg, "Size", Vector2.new(3, barHeight))
						setDrawing(objects.healthBg, "Visible", showHealth)
					end
					if objects.healthFill then
						setDrawing(objects.healthFill, "Color", Color3.fromRGB(64, 196, 120))
						setDrawing(objects.healthFill, "Position", Vector2.new(x + 2, y + 2 + barHeight * (1 - ratio)))
						setDrawing(objects.healthFill, "Size", Vector2.new(3, math.max(barHeight * ratio, 1)))
						setDrawing(objects.healthFill, "Visible", showHealth)
					end
					if objects.distance then
						setDrawing(objects.distance, "Color", color)
						setDrawing(objects.distance, "Text", tostring(math.floor(Game:Distance(target))) .. "m")
						setDrawing(objects.distance, "Position", Vector2.new(x + width / 2, y + height - 14))
						setDrawing(objects.distance, "Visible", showDistance)
					end
				end
			end
		end
	end
	for character, objects in pairs(ctx.state.objects) do
		if not seen[character] then
			removeDrawingESP(objects)
			ctx.state.objects[character] = nil
		end
	end
end

define("Visuals", "Player ESP", {
	Desc = "Drawing box, corner box, tracer, name, health bar and distance for every player.",
	Options = {
		{ type = "toggle", Name = "Box", Default = true },
		{ type = "toggle", Name = "Corner box", Default = false },
		{ type = "toggle", Name = "Tracers", Default = true },
		{ type = "toggle", Name = "Name", Default = true },
		{ type = "toggle", Name = "Health", Default = true },
		{ type = "toggle", Name = "Distance", Default = true },
		{ type = "toggle", Name = "Ignore friends", Default = true },
	},
	Start = function(ctx)
		local drawing = rawget(ENV, "Drawing")
		if type(drawing) ~= "table" or type(drawing.new) ~= "function" then
			ctx._unavailableToast = "Drawing library missing"
			return ctx:Unavailable("No Drawing library")
		end
		local probe = makeDrawingESP()
		if not probe then
			ctx._unavailableToast = "Drawing library missing"
			return ctx:Unavailable("Drawing.new returned no objects")
		end
		removeDrawingESP(probe)
		ctx.state.objects = {}
		ctx:Every(1 / 60, function()
			renderPlayerESP(ctx)
		end)
	end,
	Stop = function(ctx)
		for _, objects in pairs(ctx.state.objects or {}) do
			removeDrawingESP(objects)
		end
		ctx.state.objects = {}
	end,
})

define("Visuals", "NPC ESP", {
	Desc = "Distance above NPCs and bots.",
	Options = {
		{ type = "toggle", Name = "Name", Default = true },
		{ type = "toggle", Name = "Health", Default = true },
		{ type = "toggle", Name = "Distance", Default = true },
	},
	Start = function(ctx)
		ctx.state.labels = {}
		ctx:Every(0.5, function()
			updateESP(ctx, {
				players = false,
				npcs = true,
				name = ctx:Bool("Name", true),
				health = ctx:Bool("Health", true),
				distance = ctx:Bool("Distance", true),
				color = Color3.fromRGB(255, 196, 90),
			})
		end)
	end,
	Stop = function(ctx)
		if ctx.state.labels then
			for _, label in pairs(ctx.state.labels) do
				pcall(function()
					label:Destroy()
				end)
			end
		end
	end,
})

define("Visuals", "Chams", {
	Desc = "Colour overlay on players and NPCs.",
	Start = function(ctx)
		ctx.state.highlights = {}
		ctx:Every(1, function()
			for _, target in ipairs(Game:Targets({ players = true, npcs = true })) do
				local character = target.character
				if not ctx.state.highlights[character] then
					local highlight = nil
					pcall(function()
						highlight = Instance.new("Highlight")
						highlight.Name = "FIAS_Chams"
						highlight.FillColor = Color3.fromRGB(0, 113, 244)
						highlight.FillTransparency = 0.55
						highlight.OutlineColor = Color3.fromRGB(0, 170, 255)
						highlight.Adornee = character
						highlight.Parent = character
					end)
					ctx.state.highlights[character] = highlight
				end
			end
		end)
	end,
	Stop = function(ctx)
		for _, highlight in pairs(ctx.state.highlights or {}) do
			pcall(function()
				highlight:Destroy()
			end)
		end
	end,
})

define("Visuals", "FOV Circle", {
	Desc = "Circle that follows the camera field of view.",
	Start = function(ctx)
		local gui = nil
		pcall(function()
			gui = Instance.new("ScreenGui")
			gui.Name = "FIAS_FOV"
			gui.ResetOnSpawn = false
			gui.IgnoreGuiInset = true
			local parent = game:GetService("CoreGui")
			gui.Parent = parent
		end)
		if not gui then
			return ctx:Unavailable("No ScreenGui parent")
		end
		local circle = Instance.new("Frame")
		circle.Name = "Circle"
		circle.BackgroundTransparency = 1
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position = UDim2.fromScale(0.5, 0.5)
		circle.Size = UDim2.fromOffset(200, 200)
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(0, 113, 244)
		stroke.Thickness = 1.5
		stroke.Parent = circle
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = circle
		circle.Parent = gui
		ctx.state.gui = gui
		ctx.state.circle = circle
		ctx:Every(0.2, function()
			local camera = Workspace.CurrentCamera
			local vp = camera and camera.ViewportSize
			if not camera or not vp then
				return
			end
			local fov = camera.FieldOfView or 70
			local radius = math.tan(math.rad(fov / 2)) * (vp.Y / 2)
			pcall(function()
				circle.Size = UDim2.fromOffset(radius * 2, radius * 2)
			end)
		end)
	end,
	Stop = function(ctx)
		if ctx.state.gui then
			pcall(function()
				ctx.state.gui:Destroy()
			end)
		end
	end,
})

define("Visuals", "FOV Changer", {
	Desc = "Camera field of view.",
	NoToggle = true,
	Options = {
		{
			type = "slider", Name = "FOV", Flag = "FIAS_FOV_Value", Min = 70, Max = 120, Default = 70, Step = 1,
			OnOption = function(_, value)
				local camera = Workspace.CurrentCamera
				if camera then
					pcall(function()
						camera.FieldOfView = value
					end)
				end
			end,
		},
	},
})

define("Visuals", "Time Changer", {
	Desc = "Set the lighting clock time.",
	NoToggle = true,
	Options = {
		{
			type = "slider", Name = "Hour", Flag = "FIAS_Time_Value", Min = 0, Max = 24, Default = 14, Step = 1,
			OnOption = function(_, value)
				pcall(function()
					Lighting.ClockTime = value
				end)
			end,
		},
	},
})

define("Visuals", "FPS Booster", {
	Desc = "Lower the render quality and remove heavy post effects.",
	Start = function(ctx)
		local userSettings = nil
		pcall(function()
			userSettings = game:GetService("UserSettings")
		end)
		ctx.state.restore = {}
		pcall(function()
			ctx.state.quality = userSettings.GameSettings.SavedQualityLevel
			userSettings.GameSettings.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1
		end)
		for _, effect in ipairs(Lighting:GetChildren()) do
			local ok, isEffect = pcall(function()
				return effect:IsA("PostEffect")
			end)
			if ok and isEffect then
				ctx.state.restore[effect] = effect.Enabled
				pcall(function()
					effect.Enabled = false
				end)
			end
		end
	end,
	Stop = function(ctx)
		pcall(function()
			local userSettings = game:GetService("UserSettings")
			if ctx.state.quality then
				userSettings.GameSettings.SavedQualityLevel = ctx.state.quality
			end
		end)
		for effect, enabled in pairs(ctx.state.restore or {}) do
			pcall(function()
				effect.Enabled = enabled
			end)
		end
	end,
})

define("Visuals", "No Shadows", {
	Desc = "Turn off global shadows.",
	Start = function(ctx)
		ctx.state.shadows = Lighting.GlobalShadows
		pcall(function()
			Lighting.GlobalShadows = false
		end)
	end,
	Stop = function(ctx)
		pcall(function()
			Lighting.GlobalShadows = ctx.state.shadows ~= false
		end)
	end,
})

define("Visuals", "Remove Accessories", {
	Desc = "Remove client-side hats and accessories from every character.",
	Start = function(ctx)
		ctx:Every(1, function()
			for _, player in ipairs(Players:GetPlayers()) do
				local character = Game:Character(player)
				if character then
					for _, item in ipairs(character:GetChildren()) do
						local ok, isAccessory = pcall(function()
							return item:IsA("Accessory")
						end)
						if ok and isAccessory then
							pcall(function()
								item:Destroy()
							end)
						end
					end
				end
			end
		end)
	end,
})

define("Visuals", "Camera Sensitivity", {
	Desc = "Mouse sensitivity multiplier.",
	NoToggle = true,
	Options = {
		{
			type = "slider", Name = "Value", Flag = "FIAS_Sensitivity_Value", Min = 0.1, Max = 3, Default = 1, Step = 0.1, Decimals = 1,
			OnOption = function(_, value)
				pcall(function()
					UserInputService.MouseDeltaSensitivity = value
				end)
				pcall(function()
					local userSettings = game:GetService("UserSettings")
					userSettings.GameSettings.MouseSensitivity = value
				end)
			end,
		},
	},
})

define("Visuals", "Fullbright", {
	Desc = "Bright light everywhere, with shadows off.",
	Start = function(ctx)
		ctx.state.light = {
			Brightness = Lighting.Brightness,
			Ambient = Lighting.Ambient,
			OutdoorAmbient = Lighting.OutdoorAmbient,
			GlobalShadows = Lighting.GlobalShadows,
			ClockTime = Lighting.ClockTime,
		}
		pcall(function()
			Lighting.Brightness = 2
			Lighting.Ambient = Color3.fromRGB(178, 178, 178)
			Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
			Lighting.GlobalShadows = false
			Lighting.ClockTime = 12
		end)
	end,
	Stop = function(ctx)
		local light = ctx.state.light
		if not light then
			return
		end
		pcall(function()
			Lighting.Brightness = light.Brightness or 1
			Lighting.Ambient = light.Ambient or Color3.fromRGB(70, 70, 70)
			Lighting.OutdoorAmbient = light.OutdoorAmbient or Color3.fromRGB(128, 128, 128)
			Lighting.GlobalShadows = light.GlobalShadows ~= false
			Lighting.ClockTime = light.ClockTime or 14
		end)
	end,
})
-- ==========================================================================
-- Small helpers for the last categories
-- ==========================================================================

function Game:PlayerByName(name)
	name = string.lower(tostring(name or ""))
	if name == "" then
		return nil
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if string.lower(player.Name) == name or string.lower(player.DisplayName) == name then
			return player
		end
	end
	return nil
end

local function sendChat(message)
	message = tostring(message or "")
	if message == "" then
		return false
	end
	local textChat = nil
	pcall(function()
		textChat = game:GetService("TextChatService")
	end)
	if textChat then
		local ok = pcall(function()
			local channels = textChat:FindFirstChild("TextChannels")
			local general = channels and channels:FindFirstChild("RBXGeneral")
			if general then
				general:SendAsync(message)
				return true
			end
			return false
		end)
		if ok then
			return true
		end
	end
	local legacy = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
	if legacy then
		local say = legacy:FindFirstChild("SayMessageRequest")
		if say then
			return pcall(function()
				say:FireServer(message, "All")
			end)
		end
	end
	return false
end

local function httpRequest(options)
	local fn = nil
	pcall(function()
		local syn = rawget(ENV, "syn")
		local http = rawget(ENV, "http")
		local fluxus = rawget(ENV, "fluxus")
		fn = (syn and syn.request) or (http and http.request) or (fluxus and fluxus.request) or rawget(ENV, "http_request") or rawget(ENV, "request")
	end)
	if not fn then
		return nil
	end
	local ok, response = pcall(fn, options)
	if ok then
		return response
	end
	return nil
end

-- ==========================================================================
-- Teleport
-- ==========================================================================

Script.SavedPosition = nil

define("Teleport", "Bring Player", {
	Desc = "Ask the game to move the named player to you.",
	Options = {
		{ type = "textbox", Name = "Player", Default = "", Placeholder = "Player name" },
	},
	Start = function(ctx)
		local remote = Game:Remote("bring", "teleportplayer", "summon")
		if not remote then
			return ctx:Unavailable("No bring remote")
		end
		ctx:Every(1, function()
			fireAndWarn(ctx, remote, "bring", ctx:String("Player", ""))
		end)
	end,
})

define("Teleport", "Follow Player", {
	Desc = "Keep yourself behind the named player.",
	Options = {
		{ type = "textbox", Name = "Player", Default = "", Placeholder = "Player name" },
		{ type = "slider", Name = "Distance", Min = 2, Max = 20, Default = 6, Step = 1 },
	},
	Start = function(ctx)
		ctx:Every(0.2, function()
			local player = Game:PlayerByName(ctx:String("Player", ""))
			local target = player and Game:Root(player)
			local root = Game:Root()
			if not target or not root then
				return
			end
			local offset = target.CFrame.LookVector * -ctx:Number("Distance", 6)
			Game:Teleport(target.Position + offset + Vector3.new(0, 1, 0))
		end)
	end,
})

define("Teleport", "Save Position", {
	Desc = "Remember the spot you stand on.",
	Button = true,
	Action = function()
		local root = Game:Root()
		if not root then
			return false, "No character"
		end
		Script.SavedPosition = root.CFrame.Position
		return true, "Position saved"
	end,
})

define("Teleport", "Load Position", {
	Desc = "Go back to the saved spot.",
	Button = true,
	Action = function()
		if not Script.SavedPosition then
			return false, "No saved position"
		end
		Game:Teleport(Script.SavedPosition + Vector3.new(0, 3, 0))
		return true, "Teleported"
	end,
})

define("Teleport", "Click Teleport", {
	Desc = "Click the world to move there.",
	Start = function(ctx)
		ctx:Connect(UserInputService.InputBegan, function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local camera = Workspace.CurrentCamera
			if not camera then
				return
			end
			local ok = pcall(function()
				local mouse = UserInputService:GetMouseLocation()
				local ray = camera:ScreenPointToRay(mouse.X, mouse.Y)
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { Game:Character() }
				local result = Workspace:Raycast(ray.Origin, ray.Direction * 5000, params)
				if result then
					Game:Teleport(result.Position + Vector3.new(0, 3, 0))
				end
			end)
			if not ok then
				ctx:WarnOnce("ray", "Click teleport could not raycast in this build")
			end
		end)
	end,
})

-- ==========================================================================
-- Player
-- ==========================================================================

define("Movement", "Spin", {
	Desc = "Spin the character in place.",
	Options = {
		{ type = "slider", Name = "Speed", Min = 1, Max = 30, Default = 8, Step = 1, Suffix = " rps" },
	},
	Start = function(ctx)
		ctx:Every(0, function()
			local root = Game:Root()
			if not root then
				return
			end
			local speed = ctx:Number("Speed", 8)
			pcall(function()
				root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(speed * 6), 0)
			end)
		end)
	end,
})

define("Teleport", "Teleport To VC", {
	Desc = "Send the TeleportToVC command on the real Communicate path.",
	Button = true,
	Action = function()
		if Game:SendCommand("Teleport To VC", "TeleportToVC") then
			return true, "TeleportToVC sent"
		end
		return false, "No Communicate remote"
	end,
})

define("Teleport", "Nearest Player", {
	Desc = "Teleport to the closest other player.",
	Button = true,
	Action = function()
		local target = Game:Nearest(500, { players = true, npcs = false, ignoreKnocked = false })
		if not target or not target.root then
			return false, "No other player on this server"
		end
		local ok = Game:Teleport(target.root.Position + Vector3.new(0, 3, 0))
		if not ok then
			return false, "The character is not loaded"
		end
		return true, "Teleported to " .. tostring(target.player and target.player.Name or "the nearest player")
	end,
})

define("Teleport", "Back", {
	Desc = "Return to the place you were before the last teleport.",
	Button = true,
	Action = function()
		local spot = Script.ReturnPoint
		if not spot then
			return false, "No saved return point yet"
		end
		local ok = Game:Teleport(spot)
		if not ok then
			return false, "The character is not loaded"
		end
		return true, "Moved back"
	end,
})

define("Player", "Respawn", {
	Desc = "End the character so the game loads a new one.",
	Button = true,
	Action = function()
		local humanoid = Game:Humanoid()
		if not humanoid then
			return false, "The character is not loaded"
		end
		pcall(function()
			humanoid.Health = 0
		end)
		local ok = pcall(function()
			LP:LoadCharacter()
		end)
		if humanoid.Health and humanoid.Health <= 0 then
			return true, "Character reset"
		end
		if ok then
			return true, "Respawned"
		end
		return false, "The game does not allow a respawn from the client"
	end,
})

define("Player", "Player List", {
	Desc = "Names, health and distance in a text line.",
	Start = function(ctx)
		ctx:Every(2, function()
			local lines = {}
			for _, target in ipairs(Game:PlayerCharacters()) do
				table.insert(lines, target.player.Name .. "  " .. tostring(math.floor(target.humanoid.Health)) .. " HP  " .. tostring(math.floor(Game:Distance(target))) .. "m")
			end
			if #lines == 0 then
				table.insert(lines, "No other players")
			end
			if Script.PlayerListLabel then
				Script.PlayerListLabel.Text = table.concat(lines, "\n")
			end
		end)
	end,
})

define("Player", "Reset Character", {
	Desc = "Kill your own character so the game respawns it.",
	Button = true,
	Action = function()
		local humanoid = Game:Humanoid()
		if not humanoid then
			return false, "No character"
		end
		local ok = pcall(function()
			humanoid.Health = 0
		end)
		return ok, ok and "Character reset" or "The game refused the reset"
	end,
})

define("Player", "Freeze", {
	Desc = "Anchor your root part in place.",
	Start = function(ctx)
		local root = Game:Root()
		if not root then
			return ctx:Unavailable("No character")
		end
		ctx.state.root = root
		pcall(function()
			root.Anchored = true
		end)
	end,
	Stop = function(ctx)
		if ctx.state.root then
			pcall(function()
				ctx.state.root.Anchored = false
			end)
		end
	end,
})

define("Player", "Spectate", {
	Desc = "Move the camera to the named player.",
	Options = {
		{ type = "textbox", Name = "Player", Default = "", Placeholder = "Player name" },
	},
	Start = function(ctx)
		local camera = Workspace.CurrentCamera
		if not camera then
			return ctx:Unavailable("No camera")
		end
		ctx.state.originalType = camera.CameraType
		pcall(function()
			camera.CameraType = Enum.CameraType.Scriptable
		end)
		ctx:Every(0, function()
			local player = Game:PlayerByName(ctx:String("Player", ""))
			local target = player and Game:Root(player)
			if target then
				pcall(function()
					camera.CFrame = CFrame.lookAt(target.Position + Vector3.new(0, 4, 8), target.Position)
				end)
			end
		end)
	end,
	Stop = function(ctx)
		local camera = Workspace.CurrentCamera
		if camera then
			pcall(function()
				camera.CameraType = ctx.state.originalType or Enum.CameraType.Custom
			end)
		end
	end,
})

define("Player", "Invite Spammer", {
	Desc = "Use the game invite remote when it exists.",
	Options = {
		{ type = "slider", Name = "Delay", Min = 1, Max = 60, Default = 5, Step = 1, Suffix = "s" },
	},
	Start = function(ctx)
		local remote = Game:Remote("invite", "invitemessage", "inviteplayer")
		if not remote then
			return ctx:Unavailable("No invite remote")
		end
		ctx:Every(1, function()
			if os.clock() < (ctx.state.next or 0) then
				return
			end
			ctx.state.next = os.clock() + ctx:Number("Delay", 5)
			fireAndWarn(ctx, remote, "invite")
		end)
	end,
})

define("Player", "Chat Spammer", {
	Desc = "Send the same chat line on a timer.",
	Options = {
		{ type = "textbox", Name = "Message", Default = "ez", Placeholder = "Message" },
		{ type = "slider", Name = "Delay", Min = 0.5, Max = 20, Default = 3, Step = 0.5, Decimals = 1, Suffix = "s" },
	},
	Start = function(ctx)
		if not sendChat("test") then
			return ctx:Unavailable("No chat channel")
		end
		ctx:Every(0.5, function()
			if os.clock() < (ctx.state.next or 0) then
				return
			end
			ctx.state.next = os.clock() + ctx:Number("Delay", 3)
			local ok = sendChat(ctx:String("Message", "ez"))
			if not ok then
				ctx:WarnOnce("chat", "The chat channel refused the message")
			end
		end)
	end,
})

-- ==========================================================================
-- Utility
-- ==========================================================================

function Script.Rejoin()
	local ok = pcall(function()
		TeleportService:TeleportToPlaceInstance(GAME_ID, Game:JobId(), LP)
	end)
	if not ok then
		pcall(function()
			TeleportService:Teleport(GAME_ID, LP)
		end)
	end
	return ok
end

function Script.ServerHop()
	local response = httpRequest({
		Url = "https://games.roblox.com/v1/games/" .. tostring(GAME_ID) .. "/servers/Public?sortOrder=Asc&limit=100",
		Method = "GET",
	})
	if response and response.Body then
		local ok, data = pcall(function()
			return HttpService:JSONDecode(response.Body)
		end)
		if ok and type(data) == "table" then
			for _, server in ipairs(data.data or {}) do
				if server.id and server.id ~= Game:JobId() then
					local teleported = pcall(function()
						TeleportService:TeleportToPlaceInstance(GAME_ID, server.id, LP)
					end)
					if teleported then
						return true
					end
				end
			end
		end
	end
	pcall(function()
		TeleportService:Teleport(GAME_ID, LP)
	end)
	return false
end

function Script.SaveConfig()
	if not Script.Win then
		return nil
	end
	local data = Script.Win:SaveConfig()
	local wrote = pcall(function()
		if writefile then
			if makefolder and isfolder and not isfolder("FIAS_HUB") then
				makefolder("FIAS_HUB")
			end
			writefile("FIAS_HUB/config.json", HttpService:JSONEncode(data))
		end
	end)
	Script.Win:Notify({ Title = "Config", Content = wrote and "Saved to FIAS_HUB/config.json" or "Saved in memory", Type = "success" })
	return data
end

function Script.LoadConfig()
	if not Script.Win then
		return false
	end
	local ok, data = pcall(function()
		if readfile and isfile and isfile("FIAS_HUB/config.json") then
			return HttpService:JSONDecode(readfile("FIAS_HUB/config.json"))
		end
		return nil
	end)
	if ok and type(data) == "table" then
		Script.Win:LoadConfig(data)
		Script.Win:Notify({ Title = "Config", Content = "Loaded from file", Type = "success" })
		return true
	end
	Script.Win:Notify({ Title = "Config", Content = "No config file on this executor", Type = "warn" })
	return false
end

define("Utility", "Rejoin", {
	Desc = "Leave and come back to this server.",
	Button = true,
	Action = function()
		Script.Rejoin()
		return true, "Rejoining"
	end,
})

define("Utility", "Server Hop", {
	Desc = "Find a server with room and join it.",
	Button = true,
	Action = function()
		Script.ServerHop()
		return true, "Hopping"
	end,
})

define("Utility", "Anti-Void", {
	Desc = "Teleport back up when you fall below the map.",
	Options = {
		{ type = "slider", Name = "Height", Min = -500, Max = 0, Default = -80, Step = 5 },
	},
	Start = function(ctx)
		ctx:Every(0.5, function()
			local root = Game:Root()
			if not root then
				return
			end
			if root.Position.Y < ctx:Number("Height", -80) then
				local spawn = nil
				pcall(function()
					local location = Workspace:FindFirstChildOfClass("SpawnLocation")
					if location then
						spawn = location.Position
					end
				end)
				Game:Teleport((spawn or Script.SavedPosition or Vector3.new(0, 20, 0)) + Vector3.new(0, 3, 0))
				ctx:Toast("Anti-Void saved you", "success")
			end
		end)
	end,
})

define("Utility", "Anti-Fling", {
	Desc = "Remove force movers and unlock your body.",
	Start = function(ctx)
		ctx:Every(0.1, function()
			local character = Game:Character()
			local humanoid = Game:Humanoid()
			if humanoid then
				pcall(function()
					humanoid.PlatformStand = false
				end)
			end
			if not character then
				return
			end
			for _, item in ipairs(character:GetDescendants()) do
				local ok, remove = pcall(function()
					return item:IsA("BodyVelocity") or item:IsA("BodyAngularVelocity") or item:IsA("BodyPosition") or item:IsA("BodyGyro")
				end)
				if ok and remove then
					pcall(function()
						item:Destroy()
					end)
				end
			end
		end)
	end,
})

define("Utility", "Emote Spam", {
	Desc = "Play an emote on a timer.",
	Options = {
		{ type = "textbox", Name = "Emote", Default = "dance", Placeholder = "Emote name" },
		{ type = "slider", Name = "Delay", Min = 1, Max = 20, Default = 3, Step = 1, Suffix = "s" },
	},
	Start = function(ctx)
		local humanoid = Game:Humanoid()
		if not humanoid then
			return ctx:Unavailable("No character")
		end
		local played = pcall(function()
			humanoid:PlayEmote(ctx:String("Emote", "dance"))
		end)
		if not played then
			return ctx:Unavailable("Humanoid:PlayEmote is missing in this build")
		end
		ctx:Every(1, function()
			if os.clock() < (ctx.state.next or 0) then
				return
			end
			ctx.state.next = os.clock() + ctx:Number("Delay", 3)
			pcall(function()
				humanoid:PlayEmote(ctx:String("Emote", "dance"))
			end)
		end)
	end,
})

define("Utility", "Copy Job ID", {
	Desc = "Copy the server job id to the clipboard.",
	Button = true,
	Action = function()
		local jobId = Game:JobId()
		if jobId == "" then
			return false, "No job id"
		end
		local copied = false
		if setclipboard then
			copied = pcall(setclipboard, jobId)
		end
		return copied, copied and "Job id copied" or jobId
	end,
})

define("Utility", "Hide UI Keybind", {
	Desc = "Show or hide the window with your own key.",
	Options = {
		{ type = "keybind", Name = "Key", Default = Enum.KeyCode.RightShift },
	},
	Start = function(ctx)
		ctx:Connect(UserInputService.InputBegan, function(input)
			local key = ctx:Key("Key")
			if key and input.KeyCode == key and Script.Win then
				Script.Win:SetVisible(not Script.Win:IsVisible())
			end
		end)
	end,
})

define("Utility", "Save Config", {
	Desc = "Write every flag to FIAS_HUB/config.json when the executor allows files.",
	Button = true,
	Action = function()
		Script.SaveConfig()
		return true, "Config saved"
	end,
})

define("Utility", "Load Config", {
	Desc = "Read FIAS_HUB/config.json back into the hub.",
	Button = true,
	Action = function()
		local ok = Script.LoadConfig()
		return ok, ok and "Config loaded" or "No config file"
	end,
})

define("Utility", "Unload", {
	Desc = "Stop every feature and close the hub.",
	Button = true,
	Action = function()
		Script.Unload()
		return true, "Unloaded"
	end,
})

-- ==========================================================================
-- Settings
-- ==========================================================================

define("Settings", "Window Scale", {
	Desc = "Scale the window on top of the UI Scale row.",
	NoToggle = true,
	Options = {
		{
			type = "slider", Name = "Scale", Flag = "FIAS_UI_Scale", Min = 0.7, Max = 1.5, Default = 1, Step = 0.05, Decimals = 2, Suffix = "x",
			OnOption = function(_, value)
				if Script.Win then
					Script.Win:SetScale(value)
				end
			end,
		},
	},
})

define("Settings", "Debug readout", {
	Desc = "Show the measured layout numbers in a red box at the top of the content area.",
	Start = function()
		if Script.Win then
			Script.Win:SetDebugReadout(true)
		end
	end,
	Stop = function()
		if Script.Win then
			Script.Win:SetDebugReadout(false)
		end
	end,
})

define("Settings", "Command Style", {
	Desc = "How a command goes out: the name alone, or the name and your character.",
	NoToggle = true,
	Options = {
		{
			type = "dropdown", Name = "Command style",
			Values = { "name only", "name plus character" },
			Default = "name only", Flag = "FIAS_CommandStyle",
		},
	},
})

define("Settings", "Blur", {
	Desc = "Blur the game behind the window.",
	Default = true,
	Start = function()
		if Script.Win then
			Script.Win:SetBlur(true)
		end
	end,
	Stop = function()
		if Script.Win then
			Script.Win:SetBlur(false)
		end
	end,
})

define("Settings", "Console Button", {
	Desc = "Show the Console button in the status bar.",
	Default = true,
	Start = function()
		if Script.Win then
			Script.Win:SetConsoleButton(true)
		end
	end,
	Stop = function()
		if Script.Win then
			Script.Win:SetConsoleButton(false)
		end
	end,
})
-- ==========================================================================
-- Fault trap. One bad card must not empty the other eight categories.
-- ==========================================================================

Script.BuildErrors = {}
Script.BuildErrorLimit = 20

function Script.ReportBuildError(where, err)
	local text = tostring(err)
	where = tostring(where)
	if #Script.BuildErrors < Script.BuildErrorLimit then
		table.insert(Script.BuildErrors, { Where = where, Text = text })
	end
	warn("[FIAS HUB] build error at " .. where .. ": " .. text)
	if Script.Win then
		pcall(function()
			Script.Win:Log("[Build] " .. where .. ": " .. text, "error")
		end)
	else
		Script.QueueLog("[Build] " .. where .. ": " .. text, "error")
	end
end

Script.PendingLogs = {}

function Script.QueueLog(text, level)
	table.insert(Script.PendingLogs, { Text = tostring(text), Level = level or "info" })
	while #Script.PendingLogs > 400 do
		table.remove(Script.PendingLogs, 1)
	end
end

function Script.FlushPendingLogs()
	local win = Script.Win
	if not win then
		return
	end
	local pending = Script.PendingLogs
	Script.PendingLogs = {}
	for _, entry in ipairs(pending) do
		pcall(function()
			win:Log(entry.Text, entry.Level)
		end)
	end
end

function Script.TryBuild(where, fn, ...)
	local ok, a, b = pcall(fn, ...)
	if not ok then
		Script.ReportBuildError(where, a)
		return nil
	end
	return a, b
end

function Script.BuildErrorText()
	if #Script.BuildErrors == 0 then
		return "No build errors."
	end
	local lines = {}
	for index, entry in ipairs(Script.BuildErrors) do
		table.insert(lines, tostring(index) .. ". " .. entry.Where .. ": " .. entry.Text)
	end
	return table.concat(lines, "\n")
end

-- Last resort: when even the window cannot be made, still say why.
function Script.ShowFatal(text)
	pcall(function()
		local parent = nil
		pcall(function()
			parent = game:GetService("CoreGui")
		end)
		if not parent and LP then
			pcall(function()
				parent = LP:FindFirstChild("PlayerGui")
			end)
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "FIAS_Error"
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		local screen = Vector2.new(640, 480)
		pcall(function()
			local camera = Workspace.CurrentCamera
			if camera and camera.ViewportSize.X > 0 then
				screen = camera.ViewportSize
			end
		end)
		-- Full width minus 16 px, height from the text, never taller than the screen.
		local width = math.max(screen.X - 16, 200)
		local body = "FIAS HUB stopped:\n" .. tostring(text) .. "\n\nRun it again, then open Settings > Diagnostics."
		local perLine = math.max(math.floor((width - 20) / 6.2), 20)
		local lines = math.ceil(#body / perLine) + 3
		local height = math.min(math.max(lines * 16, 60), math.max(screen.Y - 16, 60))
		local frame = Instance.new("Frame")
		frame.Size = UDim2.fromOffset(width, height)
		frame.Position = UDim2.fromOffset(8, 8)
		frame.BackgroundColor3 = Color3.fromRGB(24, 26, 31)
		frame.BorderSizePixel = 0
		frame.Parent = gui
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -20, 1, -20)
		label.Position = UDim2.fromOffset(10, 10)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.fromRGB(238, 86, 86)
		label.TextWrapped = true
		label.TextSize = 12
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.Font = Enum.Font.Gotham
		label.Text = body
		label.Parent = frame
		gui.Parent = parent
	end)
end

-- ==========================================================================
-- Build the hub
-- ==========================================================================

do -- Stop a previous copy of this script, if one is still alive.
	local previous = rawget(ENV, "FIAS_HUB")
	if type(previous) == "table" and type(previous.Unload) == "function" then
		pcall(previous.Unload)
	end
end

local function Main()
	Script.Win = UI:CreateWindow({
		Title = "FIAS HUB",
		Version = "v" .. SCRIPT_VERSION,
		GuiName = "FIASHub",
		ConfigFolder = "FIAS_HUB",
		Keybind = Enum.KeyCode.RightShift,
		Unload = function()
			-- The window calls this only from the unload dialog; Script.Unload is
			-- the single exit path, so nothing extra belongs here.
		end,
	})
	-- Measure the remote tree before the UI is built, then again once the game
	-- has had a moment to stream its folders in.
	Game:IndexRemotes(true)
	if task and type(task.delay) == "function" then
		task.delay(3, function()
			pcall(function()
				Game:IndexRemotes(true)
			end)
		end)
	end

	local Win = Script.Win
	local diagnosticsCard = nil

	-- Copy anything logged before the window existed into the console.
	Script.FlushPendingLogs()

	-- The first line of the copied text names both versions.
	Win.consoleHeader = "FIAS HUB " .. SCRIPT_VERSION .. "  UI " .. tostring(UI.Version or "?")

	-- A rotation or a resize changes the card columns, so print the counts again.
	Win.OnModeChange = function()
		Script.LogDiagnostics(false)
	end

	Win:Log("FIAS HUB " .. SCRIPT_VERSION .. " for game " .. tostring(GAME_ID), "info")
	Win:Log("Remote index: " .. tostring(#Game.remotes) .. " remotes found", "info")

	do
		local teleportCategory = Win:GetCategory("Teleport")
		if teleportCategory then
			local spots = Game:MapLocations()
			local card = teleportCategory:CreateCard({
				Title = "Map Locations",
				Desc = #spots > 0 and (tostring(#spots) .. " places named in workspace") or "No named place in workspace yet",
			})
			for _, spot in ipairs(spots) do
				card:Button({
					Name = spot.name,
					Callback = function()
						local ok = Game:Teleport(spot.position)
						Win:Notify({
							Title = spot.name,
							Content = ok and "Moved" or "The character is not loaded",
							Type = ok and "success" or "warn",
						})
					end,
				})
			end
			if #spots == 0 then
				card:Label({
					Text = "No part or model in workspace has a place name. This card fills when the map streams in.",
					Height = 40,
				})
			end
		end
	end

	do
		local utility = Win:GetCategory("Utility")
		if utility then
			local card = utility:CreateCard({
				Title = "Remote Dump",
				Desc = "Every remote, the call shape seen so far, and the chosen mapping.",
			})
			card:Button({
				Name = "Log to console",
				Callback = function()
					local text = Game:DumpRemotes()
					for line in string.gmatch(text .. "\n", "([^\n]*)\n") do
						Win:Log(line, "info")
					end
					Win:Notify({ Title = "Remote Dump", Content = tostring(#Game.remotes) .. " remotes logged", Type = "success" })
				end,
			})
			card:Button({
				Name = "Copy to clipboard",
				Callback = function()
					local clip = ENV.setclipboard or setclipboard
					if type(clip) ~= "function" then
						Win:Notify({ Title = "Clipboard", Content = "No setclipboard in this executor", Type = "warn" })
						return
					end
					local text = Game:DumpRemotes()
					local ok = pcall(clip, text)
					Win:Notify({
						Title = "Clipboard",
						Content = ok and "Remote dump copied" or "The clipboard refused the text",
						Type = ok and "success" or "warn",
					})
				end,
			})
		end
	end
	if not Script.PlaceOk then
		Win:Notify({ Title = "Wrong place", Content = "This build targets Fight In A School (17698425045).", Type = "warn" })
	end

	local function buildOption(card, feature, option)
		local suffix = string.gsub(tostring(option.Name), "%s+", "")
		local flag = option.Flag or (tostring(feature.Flag) .. "_" .. suffix)
		feature._optionFlags = feature._optionFlags or {}
		feature._optionFlags[option.Name] = flag

		local function changed(value)
			local ctx = feature._ctx
			if not ctx then
				ctx = feature._optionCtx
				if not ctx then
					ctx = Ctx.new(feature)
					feature._optionCtx = ctx
				end
			end
			if option.OnOption then
				local ok, err = pcall(option.OnOption, ctx, value)
				if not ok then
					ctx:WarnOnce("option_" .. suffix, "Option " .. tostring(option.Name) .. " failed: " .. tostring(err))
				end
			end
			if type(feature.OptionChanged) == "function" then
				pcall(feature.OptionChanged, feature, option.Name, value)
			end
		end

		local where = "option " .. tostring(feature.Name) .. "/" .. tostring(option.Name)
		local built = nil
		Script.TryBuild(where, function()
			if option.type == "slider" then
				built = card:Slider({
					Name = option.Name,
					Desc = option.Desc,
					Flag = flag,
					Min = option.Min,
					Max = option.Max,
					Step = option.Step,
					Default = option.Default,
					Decimals = option.Decimals,
					Suffix = option.Suffix,
					Changed = changed,
				})
			elseif option.type == "toggle" then
				built = card:Toggle({
					Name = option.Name,
					Desc = option.Desc,
					Flag = flag,
					Default = option.Default == true,
					Changed = changed,
				})
			elseif option.type == "dropdown" then
				built = card:Dropdown({
					Name = option.Name,
					Desc = option.Desc,
					Flag = flag,
					Values = option.Values,
					Multi = option.Multi,
					Default = option.Default,
					Changed = changed,
				})
			elseif option.type == "keybind" then
				built = card:Keybind({
					Name = option.Name,
					Desc = option.Desc,
					Flag = flag,
					Default = option.Default,
					Changed = changed,
				})
			elseif option.type == "textbox" then
				built = card:Textbox({
					Name = option.Name,
					Desc = option.Desc,
					Flag = flag,
					Default = option.Default,
					Placeholder = option.Placeholder,
					Numeric = option.Numeric,
					Changed = changed,
				})
			elseif option.type == "color" then
				built = card:ColorPicker({
					Name = option.Name,
					Desc = option.Desc,
					Flag = flag,
					Default = option.Default,
					Changed = changed,
				})
			end
		end)
		return built
	end

	local function buildFeature(spec)
		local category = Win:GetCategory(spec.Category)
		if not category then
			Script.ReportBuildError("feature " .. tostring(spec.Name), "no category " .. tostring(spec.Category))
			return
		end
		local options = spec.Options or {}
		if spec.Button then
			local card = Script.TryBuild("card " .. tostring(spec.Name), function()
				return category:CreateCard({ Title = spec.Name, Desc = spec.Desc })
			end)
			if not card then
				return
			end
			spec.Card = card
			Script.TryBuild("button " .. tostring(spec.Name), function()
				return card:Button({
					Name = "Run",
					Primary = true,
					Callback = function()
						local ok, message = true, nil
						if type(spec.Action) == "function" then
							ok, message = spec.Action()
						end
						Win:Notify({
							Title = spec.Name,
							Content = message or (ok and "Done" or "Not available in this game build"),
							Type = ok and "success" or "warn",
						})
					end,
				})
			end)
			return
		end

		if spec.NoToggle then
			if #options == 0 then
				return
			end
			local card = Script.TryBuild("card " .. tostring(spec.Name), function()
				return category:CreateCard({ Title = spec.Name, Desc = spec.Desc })
			end)
			if not card then
				return
			end
			for _, option in ipairs(options) do
				buildOption(card, spec, option)
			end
			return
		end

		if #options == 0 then
			spec.ToggleWidget = Script.TryBuild("row " .. tostring(spec.Name), function()
				return category:Feature({
					Name = spec.Name,
					Desc = spec.Desc,
					Flag = spec.Flag,
					Default = spec.Default == true,
					Changed = function(value)
						setFeature(spec, value)
					end,
				})
			end)
			return
		end

		local card = Script.TryBuild("card " .. tostring(spec.Name), function()
			return category:CreateCard({ Title = spec.Name, Desc = spec.Desc })
		end)
		if not card then
			return
		end
		spec.Card = card
		spec.ToggleWidget = Script.TryBuild("toggle " .. tostring(spec.Name), function()
			return card:Toggle({
				Name = "Enable",
				Desc = nil,
				Flag = spec.Flag,
				Default = spec.Default == true,
				Changed = function(value)
					setFeature(spec, value)
				end,
			})
		end)
		for _, option in ipairs(options) do
			buildOption(card, spec, option)
		end
	end

	for _, spec in ipairs(Script.FeatureList) do
		Script.TryBuild("feature " .. tostring(spec.Category) .. "/" .. tostring(spec.Name), buildFeature, spec)
	end

	-- ==========================================================================
	-- Dynamic cards: map locations, player teleport, readouts, about
	-- ==========================================================================

	Script.TryBuild("teleport cards", function()
	local teleport = Win:GetCategory("Teleport")
	if teleport then
		local locations = Game:Locations()
		local card = teleport:CreateCard({ Title = "Locations", Desc = "Found in the map at run time." })
		if #locations == 0 then
			card:Label({ Text = "No named locations in this map build. Use Click Teleport instead.", Height = 34 })
		else
			for _, location in ipairs(locations) do
				card:Button({
					Name = location.name,
					Icon = "bolt",
					Callback = function()
						Game:Teleport(location.position + Vector3.new(0, 3, 0))
						Win:Notify({ Title = "Teleport", Content = "Moved to " .. location.name, Type = "success" })
					end,
				})
			end
		end

		local names = {}
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LP then
				table.insert(names, player.Name)
			end
		end
		if #names == 0 then
			table.insert(names, "No other players")
		end
		local playerCard = teleport:CreateCard({ Title = "Teleport To Player", Desc = "Pick a player from the server list." })
		playerCard:Dropdown({ Name = "Player", Values = names, Default = names[1], Flag = "FIAS_TeleportPlayer" })
		playerCard:Button({
			Name = "Teleport",
			Primary = true,
			Callback = function()
				local name = Win.flags["FIAS_TeleportPlayer"]
				local player = Game:PlayerByName(name)
				local root = player and Game:Root(player)
				if root then
					Game:Teleport(root.Position + Vector3.new(0, 3, 0))
					Win:Notify({ Title = "Teleport", Content = "Moved to " .. tostring(name), Type = "success" })
				else
					Win:Notify({ Title = "Teleport", Content = "That player has no character", Type = "warn" })
				end
			end,
		})
	end
	end)

	Script.TryBuild("server readout", function()
	local playerCategory = Win:GetCategory("Player")
	if playerCategory then
		local card = playerCategory:CreateCard({ Title = "Server Readout", Desc = "Updates twice a second while the list feature is on." })
		local listElement = card:Label({ Text = "No other players", Height = 56 })
		Script.PlayerListLabel = listElement.Frame:FindFirstChild("Label")
		local speedElement = card:Label({ Text = "WalkSpeed --", Height = 18 })
		Script.WalkSpeedLabel = speedElement.Frame:FindFirstChild("Label")
	end
	end)

	Script.TryBuild("about card", function()
	local settings = Win:GetCategory("Settings")
	if settings then
		local about = settings:CreateCard({ Title = "About", Desc = "FIAS HUB" })
		about:Label({
			Text = "FIAS HUB " .. SCRIPT_VERSION
				.. "\nTargets game build 17698425045 (Fight In A School)."
				.. "\nSome features fall back as unavailable when this build lacks the remote or value."
				.. "\nInterface: FightSchoolUI v2.3. Credit: bubothy",
			Height = 86,
		})
	end
	end)

	-- Diagnostics: counts for every category, every caught error, and a rebuild.
	function Script.CategoryCounts()
		local counts, totalCards, totalRows = {}, 0, 0
		local win = Script.Win
		for _, cat in ipairs((win and win._categories) or {}) do
			local cards = cat._cards or {}
			local rows = 0
			for _, card in ipairs(cards) do
				rows = rows + #(card._rows or {})
			end
			counts[cat.Name] = { Cards = #cards, Rows = rows }
			totalCards = totalCards + #cards
			totalRows = totalRows + rows
		end
		return counts, totalCards, totalRows
	end

	function Script.CountText()
		local win = Script.Win
		local counts, totalCards, totalRows = Script.CategoryCounts()
		local lines = {}
		for _, cat in ipairs((win and win._categories) or {}) do
			local c = counts[cat.Name] or { Cards = 0, Rows = 0 }
			if c.Cards == 0 then
				table.insert(lines, cat.Name .. ": 0 cards - nothing built")
			else
				table.insert(lines, cat.Name .. ": " .. c.Cards .. " cards / " .. c.Rows .. " rows")
			end
		end
		table.insert(lines, "Total: " .. totalCards .. " cards / " .. totalRows .. " rows")
		return table.concat(lines, "\n")
	end

	function Script.PropertyErrorText()
		local util = UI and UI.Util
		if not util then
			return "No property errors."
		end
		return util.propertyErrorText()
	end

	function Script.ReportText()
		return Script.CountText() .. "\n\nBuild errors: " .. tostring(#Script.BuildErrors) .. "\n" .. Script.BuildErrorText()
			.. "\n\n" .. Script.PropertyErrorText()
	end

	function Script.RefreshDiagnostics()
		local label = Script._diagCounts
		if label then
			pcall(function()
				label.Text = Script.CountText()
			end)
		end
		label = Script._diagErrors
		if label then
			pcall(function()
				label.Text = "Build errors: " .. tostring(#Script.BuildErrors) .. "\n" .. Script.BuildErrorText()
			end)
		end
	end

	-- One short console line per category, one per error, then the total.
function Script.AlertLines()
	local lines = {}
	for _, entry in ipairs(Script.BuildErrors) do
		if #lines >= 3 then
			break
		end
		table.insert(lines, "error: " .. tostring(entry.Where) .. ": " .. tostring(entry.Text))
	end
	local util = UI and UI.Util
	local propertyErrors = util and util.PropertyErrors or {}
	for _, entry in ipairs(propertyErrors) do
		if #lines >= 3 then
			break
		end
		table.insert(lines, "property: " .. tostring(entry.Property) .. " on " .. tostring(entry.Class))
	end
	return lines
end

function Script.LogDiagnostics(openConsole)
	local win = Script.Win
	if not win then
		return
	end
	local counts, totalCards, totalRows = Script.CategoryCounts()
	for _, cat in ipairs(win._categories or {}) do
		local c = counts[cat.Name] or { Cards = 0, Rows = 0 }
		win:Log("Diagnostics " .. cat.Name .. ": " .. c.Cards .. " cards, " .. c.Rows .. " rows", "info")
	end
	win:Log("Diagnostics total: " .. totalCards .. " cards", "info")
	local propertyErrors = (UI and UI.Util and UI.Util.PropertyErrors) or {}
	for _, entry in ipairs(propertyErrors) do
		win:Log("Property error: " .. tostring(entry.property) .. " on " .. tostring(entry.class)
			.. " " .. tostring(entry.instance) .. " (" .. tostring(entry.reason) .. ")", "error")
	end
	if #Script.BuildErrors == 0 then
		win:Log("Diagnostics errors: 0", "info")
	else
		for _, entry in ipairs(Script.BuildErrors) do
			win:Log("Diagnostics error (" .. tostring(entry.Where) .. "): " .. tostring(entry.Text), "error")
		end
	end
	if openConsole and #Script.BuildErrors > 0 then
		pcall(function()
			win:ToggleConsole(true)
		end)
	end
end

function Script.RebuildCategory(name)
		local win = Script.Win
		if not win then
			return "No window"
		end
		local cat = win:GetCategory(name)
		if not cat then
			return "No category " .. tostring(name)
		end
		local before = #Script.BuildErrors
		-- Drop only the cards that belong to features; keep hand-made cards.
		for _, spec in ipairs(Script.FeatureList) do
			if tostring(spec.Category) == tostring(cat.Name) then
				if spec.Card and spec.Card.Frame then
					pcall(function()
						spec.Card.Frame:Destroy()
					end)
				end
				spec.Card = nil
				spec.ToggleWidget = nil
				spec._optionFlags = {}
			end
		end
		if cat._featureCard and cat._featureCard.Frame then
			pcall(function()
				cat._featureCard.Frame:Destroy()
			end)
		end
		cat._featureCard = nil
		local keep = {}
		for _, card in ipairs(cat._cards or {}) do
			if card.Frame and card.Frame.Parent then
				table.insert(keep, card)
			end
		end
		cat._cards = keep
		for _, spec in ipairs(Script.FeatureList) do
			if tostring(spec.Category) == tostring(cat.Name) then
				Script.TryBuild("rebuild " .. tostring(spec.Name), buildFeature, spec)
			end
		end
		pcall(function()
			win:_stackActivePage()
		end)
		local text = "Rebuild " .. tostring(cat.Name) .. ": " .. tostring(#(cat._cards or {})) .. " cards, " .. tostring(#Script.BuildErrors - before) .. " new errors"
		pcall(function()
			win:Log(text, #Script.BuildErrors > before and "error" or "info")
		end)
		Script.RefreshDiagnostics()
		Script.LogDiagnostics(false)
		return text
	end

	-- Diagnostics sits at the bottom of Settings: on a phone the top of the
	-- window is under the game's own touch buttons.
	pcall(function()
		local settingsCategory = Win:GetCategory("Settings")
		if settingsCategory then
			diagnosticsCard = settingsCategory:CreateCard({
				Title = "Diagnostics",
				Desc = "Console lines, card counts and any error caught during the build.",
			})
			Script._diagnostics = diagnosticsCard
		end
	end)
	if diagnosticsCard then
		pcall(function()
			local countsLabel = diagnosticsCard:Label({ Text = Script.CountText(), Height = 150 })
			Script._diagCounts = countsLabel.Frame:FindFirstChild("Label")
			local errorLabel = diagnosticsCard:Label({
				Text = "Build errors: " .. tostring(#Script.BuildErrors) .. "\n" .. Script.BuildErrorText(),
				Height = 30 + 14 * math.max(1, #Script.BuildErrors),
				Color = Color3.fromRGB(238, 86, 86),
			})
			Script._diagErrors = errorLabel.Frame:FindFirstChild("Label")
			local util = UI and UI.Util
			local propertyCount = util and #util.PropertyErrors or 0
			if propertyCount > 0 then
				local propertyLabel = diagnosticsCard:Label({
					Text = Script.PropertyErrorText(),
					Height = 20 + 14 * propertyCount,
					Color = Color3.fromRGB(238, 86, 86),
				})
				Script._diagProperties = propertyLabel.Frame:FindFirstChild("Label")
			end
			diagnosticsCard:Button({
				Name = "Copy report",
				Callback = function()
					local clip = ENV.setclipboard or setclipboard
					local text = Script.ReportText()
					if type(clip) ~= "function" then
						Win:Notify({ Title = "Report", Content = "No setclipboard in this executor", Type = "warn" })
						return
					end
					local ok = pcall(clip, text)
					Win:Notify({
						Title = "Report",
						Content = ok and "Report copied" or "The clipboard refused the text",
						Type = ok and "success" or "warn",
					})
				end,
			})
			diagnosticsCard:Button({
				Name = "Copy console",
				Callback = function()
					local ok, message = Win:CopyConsole()
					Win:Notify({ Title = "Console", Content = message, Type = ok and "success" or "warn" })
				end,
			})
			diagnosticsCard:Button({
				Name = "Dump page",
				Callback = function()
					Win:PageDump()
					Win:Notify({ Title = "Dump", Content = "The dump is in the executor log", Type = "info" })
				end,
			})
			diagnosticsCard:Button({
				Name = "Notify report",
				Callback = function()
					local lines = Win:PushDiagnostics(Script.AlertLines())
					Win:Notify({
						Title = "Report",
						Content = tostring(#lines) .. " notifications sent",
						Type = "info",
					})
				end,
			})
			diagnosticsCard:Button({
				Name = "Console",
				Primary = true,
				Callback = function()
					Script.LogDiagnostics(false)
					Win:ToggleConsole(true)
				end,
			})
			local names = {}
			for _, cat in ipairs(Win._categories) do
				table.insert(names, cat.Name)
			end
			diagnosticsCard:Dropdown({
				Name = "Category",
				Values = names,
				Default = names[1],
				Flag = "FIAS_RebuildCategory",
			})
			diagnosticsCard:Button({
				Name = "Rebuild",
				Primary = true,
				Callback = function()
					local name = Win.flags["FIAS_RebuildCategory"] or names[1]
					local text = Script.RebuildCategory(name)
					Win:Notify({ Title = "Rebuild", Content = tostring(text), Type = "info" })
				end,
			})
		end)
	end

	Script.LogDiagnostics(true)

	-- No tab may be blank without a line in the console. The readout says why.
	Win:CheckRootText()
	local blankTabs = Win:CheckTabs()
	-- What is really inside the content, once, in the executor log.
	Win:PageDump()
	if #blankTabs > 0 then
		Win:Notify({
			Title = "Blank tab",
			Content = "Blank tab: " .. table.concat(blankTabs, ", ") .. ". The debug readout is on.",
			Type = "error",
		})
	end
	if #Script.BuildErrors > 0 or #blankTabs > 0 then
		Win:PushDiagnostics(Script.AlertLines())
	end
	if #Script.BuildErrors > 0 then
		local debugFeature = nil
		for _, feature in ipairs(Script.FeatureList) do
			if feature.Name == "Debug readout" then
				debugFeature = feature
			end
		end
		if debugFeature and not Win.flags[debugFeature.Flag] then
			Win:SetFlag(debugFeature.Flag, true)
		end
		local first = Script.BuildErrors[1]
		Win:Notify({
			Title = "Build error",
			Content = "Build error: " .. tostring(first.Where) .. ": " .. tostring(first.Text),
			Type = "error",
		})
	end

	-- ==========================================================================
	-- Keepers, defaults, checks and unload
	-- ==========================================================================

	local keeperFeature = { Name = "Movement keeper", Flag = "FIAS_Keeper" }
	local keeper = Ctx.new(keeperFeature)
	keeper:Every(0.5, function()
		local humanoid = Game:Humanoid()
		if not humanoid or not Win then
			return
		end
		local walk = Win.flags[WALK_FLAG]
		if type(walk) == "number" and math.abs(humanoid.WalkSpeed - walk) > 0.5 then
			pcall(function()
				humanoid.WalkSpeed = walk
			end)
		end
		local jump = Win.flags[JUMP_FLAG]
		if type(jump) == "number" and math.abs((humanoid.JumpPower or jump) - jump) > 0.5 then
			pcall(function()
				humanoid.UseJumpPower = true
				humanoid.JumpPower = jump
			end)
		end
		if Script.WalkSpeedLabel then
			Script.WalkSpeedLabel.Text = "WalkSpeed " .. tostring(math.floor(humanoid.WalkSpeed))
		end
	end)

	Scheduler:Start()

	-- Apply the two settings that start on by default.
	Win:SetFlag("FIAS_Blur", true)
	Win:SetFlag("FIAS_ConsoleButton", true)

	-- Print the overlap check with the real feature list on screen.
	for _, size in ipairs({ { 1280, 591 }, { 1920, 1080 }, { 1024, 768 }, { 375, 667 } }) do
		Win:CheckOverlaps(Vector2.new(size[1], size[2]))
	end

	function Script.Step(dt)
		Scheduler:Step(dt)
	end

	function Script.Unload()
		if Script._unloaded then
			return
		end
		Script._unloaded = true
		for _, feature in ipairs(Script.FeatureList) do
			if feature._on then
				setFeature(feature, false)
			end
		end
		Scheduler:Stop()
		if Script.Win then
			Script.Win:Destroy()
			Script.Win = nil
		end
		Script.Hub = nil
		if rawget(ENV, "FIAS_HUB") == Script then
			ENV.FIAS_HUB = nil
		end
	end

	Script.Hub = Win
	Script.Game = Game
	Script.Scheduler = Scheduler
	Script.Categories = Win._categories
	ENV.FIAS_HUB = Script
end

local okMain, mainError = xpcall(Main, function(e)
	return tostring(e)
end)
if not okMain then
	Script.ReportBuildError("script start", mainError)
	if Script.Win then
		pcall(function()
			Script.Win:Notify({ Title = "Build error", Content = "Build error: " .. tostring(mainError), Type = "error" })
		end)
	else
		Script.ShowFatal(mainError)
	end
end

print("[FIAS HUB] ready. " .. tostring(#Script.FeatureList) .. " features. Library fetched: " .. tostring(Script.LibraryFetched))

return Script
