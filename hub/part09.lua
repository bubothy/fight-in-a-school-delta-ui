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
