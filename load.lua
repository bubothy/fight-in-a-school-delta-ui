--[[
	FIAS HUB loader. Run this one line:

		loadstring(game:HttpGet("https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/load.lua?t=" .. tostring(os.time())))()
]]

local BASE = "https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/FightInASchool.lua"
local token = tostring(os.time()) .. "_" .. tostring(math.random(100000, 999999))

local okFetch, source = pcall(function()
	return game:HttpGet(BASE .. "?t=" .. token)
end)
if not okFetch or type(source) ~= "string" or #source < 1000 then
	warn("[FIAS HUB] The script could not be downloaded: " .. tostring(source))
	return
end

local loader = loadstring or load
local okChunk, chunk = pcall(loader, source, "FightInASchool")
if not okChunk or type(chunk) ~= "function" then
	warn("[FIAS HUB] The script did not compile: " .. tostring(chunk))
	return
end

local okRun, err = pcall(chunk)
if not okRun then
	warn("[FIAS HUB] The script stopped: " .. tostring(err))
end
