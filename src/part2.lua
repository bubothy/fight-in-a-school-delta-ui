		label.Size = UDim2.new(1, -24, 1, 0)
	end

	local btnObj = {}
	btnObj.Frame = btn
	btnObj.Label = label
	btnObj._enabled = true
	function btnObj:SetText(t)
		label.Text = tostring(t)
	end
	function btnObj:SetEnabled(v)
		self._enabled = v and true or false
		label.TextTransparency = self._enabled and 0 or 0.5
		btn.BackgroundTransparency = self._enabled and (primary and 0 or 0.1) or 0.6
	end
	function btnObj:SetColor(c)
		btn.BackgroundColor3 = c
	end
	function btnObj:GetFrame()
		return btn
	end

	btn.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if not btnObj._enabled then
			return
		end
		TweenService:Create(btn, TweenInfo.new(0.06), { BackgroundTransparency = 0.25 }):Play()
		if opts.onClick then
			safe("button:" .. tostring(opts.text), opts.onClick)
		end
	end)
	btn.InputEnded:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundTransparency = primary and 0 or 0.1 }):Play()
	end)
	hoverBind(btn, primary and 0.12 or 0.02, primary and 0 or 0.1)

	return btnObj
end

--------------------------------------------------------------------------------
-- Environment helpers
--------------------------------------------------------------------------------

local Delta = {
	Version = "1.0.0",
	Themes = THEME_ORDER,
}
Delta._windows = {}
ENV.DeltaUIInstance = Delta

local function guiParent()
	local ok, hui = pcall(function()
		if type(gethui) == "function" then
			return gethui()
		end
		return nil
	end)
	if ok and hui then
		return hui
	end
	local ok2, cg = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok2 and cg then
		return cg
	end
	if LP then
		local pg = LP:FindFirstChildOfClass("PlayerGui")
		if pg then
			return pg
		end
	end
	return nil
end

local function purgeGui(name)
	if not name then
		return
	end
	local containers = {}
	local ok, hui = pcall(function()
		if type(gethui) == "function" then
			return gethui()
		end
		return nil
	end)
	if ok and hui then
		table.insert(containers, hui)
	end
	local ok2, cg = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok2 and cg then
		table.insert(containers, cg)
	end
	if LP then
		local pg = LP:FindFirstChildOfClass("PlayerGui")
		if pg then
			table.insert(containers, pg)
		end
	end
	for _, container in ipairs(containers) do
		local okc, kids = pcall(function()
			return container:GetChildren()
		end)
		if okc and kids then
			for _, obj in ipairs(kids) do
				if obj.Name == name then
					pcall(function()
						obj:Destroy()
					end)
				end
			end
		end
	end
end

local function fread(path)
	local ok, data = pcall(function()
		return readfile(path)
	end)
	if ok then
		return data
	end
	return nil
end

local function fwrite(path, data)
	local ok = pcall(function()
		writefile(path, data)
	end)
	return ok
end

local function fdelete(path)
	return pcall(function()
		delfile(path)
	end)
end

local function fmakeDir(path)
	return pcall(function()
		makefolder(path)
	end)
end

local function flist(path)
	local ok, files = pcall(function()
		return listfiles(path)
	end)
	if ok and type(files) == "table" then
		return files
	end
	return {}
end

--------------------------------------------------------------------------------
-- Theme binding
--------------------------------------------------------------------------------

local function bind(win, inst, prop, role)
	table.insert(win._binds, { inst = inst, prop = prop, role = role })
	local t = THEMES[win._theme]
	if t and t[role] then
		pcall(function()
			inst[prop] = t[role]
		end)
	end
	return inst
end

local function bindIcon(win, inst, role)
	table.insert(win._iconBinds, { inst = inst, role = role })
	local t = THEMES[win._theme]
	if t and t[role] then
		pcall(repaintIcon, inst, t[role])
	end
	return inst
end

local function applyTheme(win, name)
	local theme = THEMES[name] or THEMES.Delta
	win._theme = theme.name
	for _, b in ipairs(win._binds) do
		if b.inst and b.inst.Parent then
			pcall(function()
				b.inst[b.prop] = theme[b.role]
			end)
		end
	end
	for _, b in ipairs(win._iconBinds) do
		if b.inst and b.inst.Parent then
			pcall(repaintIcon, b.inst, theme[b.role])
		end
	end
	if type(win._onTheme) == "function" then
		safe("theme callback", win._onTheme, win)
	end
	for _, hook in ipairs(win._themeHooks) do
		safe("theme hook", hook, win, theme)
	end
end

--------------------------------------------------------------------------------
-- Small building blocks
--------------------------------------------------------------------------------

local function iconButton(parent, iconName, size, role, onClick, win)
	local b = mk("Frame", {
		Name = "IconButton",
		BackgroundColor3 = hex("FFFFFF"),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(size, size),
		BorderSizePixel = 0,
	}, parent)
	corner(b, size / 2)
	local ic = icon(b, iconName, math.floor(size * 0.48), THEMES[win._theme][role] or hex("F2F4F7"), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	bindIcon(win, ic, role)

	b.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		TweenService:Create(b, TweenInfo.new(0.08), { BackgroundColor3 = THEMES[win._theme].surface2, BackgroundTransparency = 0 }):Play()
		if onClick then
			safe("icon button", onClick)
		end
	end)
	b.InputEnded:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		TweenService:Create(b, TweenInfo.new(0.15), { BackgroundTransparency = 1 }):Play()
	end)
	if MOUSE then
		b.MouseEnter:Connect(function()
			TweenService:Create(b, TweenInfo.new(0.1), { BackgroundColor3 = THEMES[win._theme].surface2, BackgroundTransparency = 0.15 }):Play()
		end)
		b.MouseLeave:Connect(function()
			TweenService:Create(b, TweenInfo.new(0.1), { BackgroundTransparency = 1 }):Play()
		end)
	end
	return b
end

local function makePill(parent, iconName, role, win)
	local pill = mk("Frame", {
		Name = "Pill",
		BackgroundColor3 = hex("000000"),
		BackgroundTransparency = 0.45,
		Size = UDim2.new(0, 0, 0, 26),
		AutomaticSize = Enum.AutomaticSize.X,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, parent)
	corner(pill, 13)
	local ic = icon(pill, iconName, 13, THEMES[win._theme][role] or hex("F2F4F7"), UDim2.fromOffset(10, 0), Vector2.new(0, 0.5))
	bindIcon(win, ic, role)
	local label = mk("TextLabel", {
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 26),
		Position = UDim2.fromOffset(26, 0),
		Font = FONT_MED,
		Text = "",
		TextColor3 = hex("E9ECEF"),
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, pill)
	pad(pill, 0, 0, 12, 0)
	return pill, label
end

--------------------------------------------------------------------------------
-- Window shell
--------------------------------------------------------------------------------

local BASE_W = 620
local BASE_H = 440

local function buildShell(win, options)
	local gui = mk("ScreenGui", {
		Name = win.GuiName,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = options.DisplayOrder or 999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = true,
	})
	local parent = guiParent()
	local ok = pcall(function()
		gui.Parent = parent
	end)
	if not ok or not gui.Parent then
		if LP then
			pcall(function()
				gui.Parent = LP:FindFirstChildOfClass("PlayerGui") or LP:WaitForChild("PlayerGui", 5)
			end)
		end
	end
	if not gui.Parent then
		softWarn("Could not parent the ScreenGui. gethui, CoreGui and PlayerGui all failed.")
	end
	win.Gui = gui
	win._conns = {}

	local theme = THEMES[win._theme]
	local holder = mk("Frame", {
		Name = "Holder",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(BASE_W + 18, BASE_H + 18),
		BorderSizePixel = 0,
	}, gui)
	win._holder = holder
	win._scaleObj = mk("UIScale", { Scale = win._scale }, holder)

	mk("Frame", {
		Name = "Shadow",
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.55,
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.fromOffset(4, 9),
		BorderSizePixel = 0,
	}, holder)

	local root = mk("Frame", {
		Name = "Root",
		BackgroundColor3 = theme.bg,
		BackgroundTransparency = 0.08,
		Size = UDim2.fromOffset(BASE_W, BASE_H),
		Position = UDim2.fromOffset(9, 6),
		BorderSizePixel = 0,
		ClipsDescendants = false,
	}, holder)
	win._root = root
	corner(root, 18)
	stroke(root, Color3.fromRGB(255, 255, 255), 1, 0.9)
	bind(win, root, "BackgroundColor3", "bg")

	local logo = mk("Frame", {
		Name = "Logo",
		BackgroundColor3 = theme.accent,
		Size = UDim2.fromOffset(32, 32),
		Position = UDim2.fromOffset(16, 14),
		BorderSizePixel = 0,
	}, root)
	corner(logo, 10)
	bind(win, logo, "BackgroundColor3", "accent")
	icon(logo, "bolt", 18, Color3.fromRGB(255, 255, 255), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))

	local ibSize = TOUCH and 44 or 32
	local titleW = 58 + ibSize * 3 + 34
	local title = mk("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -titleW, 0, 18),
		Position = UDim2.fromOffset(58, 15),
		Font = FONT_BOLD,
		Text = win.Title,
		TextColor3 = theme.text,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, root)
	win._titleLabel = title
	bind(win, title, "TextColor3", "text")

	local subtitle = mk("TextLabel", {
		Name = "Subtitle",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -titleW, 0, 14),
		Position = UDim2.fromOffset(58, 33),
		Font = FONT,
		Text = win.Subtitle,
		TextColor3 = theme.sub,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, root)
	win._subtitleLabel = subtitle
	bind(win, subtitle, "TextColor3", "sub")

	local btnRow = mk("Frame", {
		Name = "WindowButtons",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(ibSize * 3 + 8, ibSize),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, TOUCH and 8 or 12),
	}, root)
	mk("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, btnRow)

	local settingsBtn = iconButton(btnRow, "settings", ibSize, "sub", function()
		win:_openSettings()
	end, win)
	settingsBtn.LayoutOrder = 1
	local collapseBtn = iconButton(btnRow, "chevronleft", ibSize, "sub", function()
		win:SetCollapsed(not win._collapsed)
	end, win)
	collapseBtn.LayoutOrder = 2
	win._collapseIcon = collapseBtn:FindFirstChildOfClass("Frame")
	local closeBtn = iconButton(btnRow, "close", ibSize, "sub", function()
		win:SetVisible(false)
	end, win)
	closeBtn.LayoutOrder = 3

	local pillRow = mk("Frame", {
		Name = "Pills",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 0, 26),
		Position = UDim2.fromOffset(12, -28),
		AutomaticSize = Enum.AutomaticSize.XY,
	}, root)
	mk("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, pillRow)
	local pingPill, pingLabel = makePill(pillRow, "signal", "success", win)
	pingPill.LayoutOrder = 1
	local fpsPill, fpsLabel = makePill(pillRow, "gauge", "accent", win)
	fpsPill.LayoutOrder = 2
	win._pingLabel = pingLabel
	win._fpsLabel = fpsLabel

	local dragging = false
	local dragOffset = Vector2.new(0, 0)
	local function clampHolder(x, y)
		local sz = holder.AbsoluteSize
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local maxX = math.max(0, vp.X - sz.X)
		local maxY = math.max(0, vp.Y - sz.Y)
		return clamp(x, 0, maxX), clamp(y, 44, math.max(44, maxY))
	end
	local function moveTo(x, y)
		local cx, cy = clampHolder(x, y)
		holder.Position = UDim2.fromOffset(cx, cy)
	end
	win._moveTo = moveTo

	local topbar = mk("Frame", {
		Name = "TopBar",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 60),
		Position = UDim2.fromOffset(0, 0),
	}, root)

	local function beginDrag(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragOffset = Vector2.new(holder.AbsolutePosition.X - input.Position.X, holder.AbsolutePosition.Y - input.Position.Y)
		end
	end
	topbar.InputBegan:Connect(beginDrag)
	title.InputBegan:Connect(beginDrag)

	table.insert(win._conns, UIS.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			moveTo(input.Position.X + dragOffset.X, input.Position.Y + dragOffset.Y)
		end
	end))
	table.insert(win._conns, UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))

	local searchH = TOUCH and 44 or 38
	local tabH = TOUCH and 44 or 34
	local footerH = TOUCH and 44 or 40
	local tabY = 64 + searchH + 6
	local contentY = tabY + tabH + 8
	win._tabH = tabH
