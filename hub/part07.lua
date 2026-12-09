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
-- Cards are split evenly, so the two cards of a row have the same height.
local function chunkRows(rows)
	local count = #rows
	local cards = math.max(1, math.ceil(count / 3))
	local perCard = math.ceil(count / cards)
	local chunks, current = {}, {}
	for _, spec in ipairs(rows) do
		current[#current + 1] = spec
		if #current == perCard then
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
				size = UDim2.new(0.5, -(COLUMN_GAP / 2), 0, height)
			else
				position = udim(0, y)
				size = UDim2.new(1, 0, 0, height)
			end
			layouts[mode][index] = { position = position, size = size, y = y, height = height, column = column }
			columnY[column] = y + height + GAP
		end
		canvases[mode] = math.max(columnY[1], columnY[2]) - GAP + BOTTOM_PAD
	end
	return layouts, canvases
end

local function buildTabCard(parent, tab, chunk, rect, cardIndex, visible)
	local cardFrame = new("Frame", {
		BackgroundColor3 = C.card, BorderSizePixel = 0, ClipsDescendants = true,
		Position = rect.position, Size = rect.size, Visible = visible,
	}, parent)
	corner(cardFrame, 14)
	local border = outline(cardFrame, 0.84, 1, H.accent)
	local head = new("Frame", { BackgroundColor3 = C.cardHead, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, CARD_TOP) }, cardFrame)
	local bar = new("Frame", { BackgroundColor3 = H.accent, BorderSizePixel = 0, Position = udim(12, 13), Size = udim(3, 14) }, head)
	corner(bar, 2)
	local title = label(head, string.upper(tab.name) .. (cardIndex > 1 and (" " .. tostring(cardIndex)) or ""), UDim2.new(1, -84, 0, CARD_TOP), udim(21, 0), C.sub, 11)
	title.Font = Enum.Font.GothamBold
	local count = new("Frame", { BackgroundColor3 = C.body, BorderSizePixel = 0, Position = UDim2.new(1, -36, 0, 12), Size = udim(20, 16) }, head)
	corner(count, 6)
	local countText = label(count, tostring(#chunk), UDim2.new(1, 0, 1, 0), udim(0, 0), C.sub, 10)
	countText.TextXAlignment = Enum.TextXAlignment.Center
	local rows = {}
	for rowIndex, spec in ipairs(chunk) do
		local ok, entry = pcall(addRow, cardFrame, CARD_TOP + (rowIndex - 1) * ROW_H, spec, tab.name, rowIndex == #chunk)
		if ok and entry then
			rows[rowIndex] = entry
		else
			fail(spec.name or "row", entry)
		end
	end
	local shade = new("Frame", {
		BackgroundColor3 = C.black, BackgroundTransparency = 0.86, BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -12), Size = UDim2.new(1, 0, 0, 12),
	}, cardFrame)
	transparencyGradient(shade, 1, 0.75)
	new("Frame", {
		BackgroundColor3 = C.black, BackgroundTransparency = 0.5, BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1),
	}, cardFrame)
	new("Frame", {
		BackgroundColor3 = C.white, BackgroundTransparency = 0.92, BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 1),
	}, cardFrame)
	addTint(function(color)
		border.Color = color
		bar.BackgroundColor3 = color
	end)
	return { frame = cardFrame, chunk = chunk, rows = rows, border = border }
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

local function headerChip(parent, position, text)
	local chip = new("Frame", { BackgroundColor3 = C.body, BorderSizePixel = 0, Position = position, Size = udim(52, 22) }, parent)
	corner(chip, 6)
	outline(chip, 0.9)
	local textLabel = label(chip, text, UDim2.new(1, 0, 1, 0), udim(0, 0), C.sub, 10)
	textLabel.Font = Enum.Font.Code
	textLabel.TextXAlignment = Enum.TextXAlignment.Center
	textLabel.TextTruncate = Enum.TextTruncate.None
	return chip, textLabel
end

local function iconButton(parent, position, kind)
	local b = button(parent, position, udim(36, 36), C.card, 10)
	iconWidget(b, kind, 16, C.sub, udim(10, 10))
	return b
end

local function buildHeader(root)
	local header = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, HEADER_H) }, root)
	local wash = new("Frame", { BackgroundColor3 = H.accent, BackgroundTransparency = 0.94, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0) }, header)
	local line = new("Frame", { BackgroundColor3 = H.accent, BorderSizePixel = 0, Position = udim(0, HEADER_H - 2), Size = UDim2.new(1, 0, 0, 2) }, header)
	local tile = new("Frame", { BackgroundColor3 = H.accent, BorderSizePixel = 0, Position = udim(8, 14), Size = udim(28, 28) }, header)
	corner(tile, 8)
	iconWidget(tile, "logo", 14, C.white, udim(7, 7))
	local title = label(header, "FIGHT IN A SCHOOL", udim(122, 18), udim(42, 9), C.text, 13)
	title.Font = Enum.Font.GothamBold
	label(header, "Mobile Hub v" .. VERSION, udim(120, 14), udim(42, 27), C.sub, 11)
	H.fpsChip, H.fpsText = headerChip(header, UDim2.new(1, -202, 0, 17), "FPS 00")
	H.pingChip, H.pingText = headerChip(header, UDim2.new(1, -146, 0, 17), "PING 00")
	local minimize = iconButton(header, UDim2.new(1, -88, 0, 10), "minimize")
	local close = iconButton(header, UDim2.new(1, -48, 0, 10), "close")
	close.Activated:Connect(function() H.destroy() end)
	minimize.Activated:Connect(function()
		H.root.Visible = false
		H.restore.Visible = true
	end)
	addTint(function(color)
		tile.BackgroundColor3 = color
		wash.BackgroundColor3 = color
		line.BackgroundColor3 = color
	end)
end

local function buildSearch(root)
	local row = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = udim(0, HEADER_H), Size = UDim2.new(1, 0, 0, SEARCH_H) }, root)
	local box = new("Frame", { BackgroundColor3 = C.body, BorderSizePixel = 0, Position = UDim2.new(0, PAD, 0, 4), Size = UDim2.new(1, -PAD * 2, 0, SEARCH_H - 8) }, row)
	corner(box, 10)
	outline(box, 0.92)
	iconWidget(box, "search", 16, C.sub, udim(12, 9))
	local input = new("TextBox", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Text = "",
		PlaceholderText = "Search options", PlaceholderColor3 = C.sub,
		TextColor3 = C.text, TextSize = 13, Font = Enum.Font.GothamMedium,