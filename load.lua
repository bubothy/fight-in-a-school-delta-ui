--[[ FIAS mobile hub loader. Run:
	loadstring(game:HttpGet("https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/load.lua?t=" .. tostring(os.time())))()
]]
local BASE = "https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/MobileHub.lua"
local ok, source = pcall(function()
	return game:HttpGet(BASE .. "?t=" .. tostring(os.time()) .. "_" .. tostring(math.random(100000, 999999)))
end)
if not ok or type(source) ~= "string" or #source < 500 then
	warn("[MOBILE] Download failed: " .. tostring(source))
	return
end
local compiled, chunk = pcall(loadstring or load, source, "MobileHub")
if not compiled or type(chunk) ~= "function" then
	warn("[MOBILE] Compile failed: " .. tostring(chunk))
	return
end
local ran, hub = pcall(chunk)
if not ran or type(hub) ~= "table" then
	warn("[MOBILE] Load failed: " .. tostring(hub))
	return
end
local started, err = pcall(hub.Run)
if not started then
	warn("[MOBILE] Start failed: " .. tostring(err))
end
