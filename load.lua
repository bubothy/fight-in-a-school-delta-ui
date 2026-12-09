--[[ load.lua - fetch the hub parts, join them and run the hub.
	Run it with: loadstring(game:HttpGet("https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/load.lua?" .. tostring(os.time())))()
	The parts are joined with a newline. A missing or short part stops with
	one error that names the part number, so half a hub never runs. ]]

local BASE = "https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/hub/part"
local PARTS = 9
local SIZES = { 6944, 6968, 6998, 6964, 6988, 6945, 6888, 6957, 1437 }
local stamp = tostring(os.time())
local pieces = {}

for index = 1, PARTS do
	local url = BASE .. string.format("%02d", index) .. ".lua?t=" .. stamp
	local ok, body = pcall(function()
		return game:HttpGet(url, true)
	end)
	if not ok or type(body) ~= "string" then
		error("MOBILE load: part " .. index .. " did not download", 0)
	end
	if #body ~= SIZES[index] then
		error("MOBILE load: part " .. index .. " is " .. tostring(#body) .. " bytes, expected " .. SIZES[index], 0)
	end
	pieces[index] = body
end

local source = table.concat(pieces, "\n")
local chunk, message = loadstring(source)
if not chunk then
	error("MOBILE load: part join is not valid Lua: " .. tostring(message), 0)
end
local hub = chunk()
if type(hub) ~= "table" or type(hub.Run) ~= "function" then
	error("MOBILE load: part join did not return the hub", 0)
end
hub.Run()
