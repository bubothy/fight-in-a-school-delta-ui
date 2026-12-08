		}, block)
		local label = block:FindFirstChildOfClass("TextLabel")
		if label then
			bind(win, label, "TextColor3", "sub")
		end
		table.insert(self._items, { kind = "section", block = block, text = tostring(title or ""):lower() })
		return block
	end

	function tab:CreateToggle(c)
		return createToggle(self, c or {})
	end
	function tab:CreateSlider(c)
		return createSlider(self, c or {})
	end
	function tab:CreateDropdown(c)
		return createDropdown(self, c or {})
	end
	function tab:CreateKeybind(c)
		return createKeybind(self, c or {})
	end
	function tab:CreateTextbox(c)
		return createTextbox(self, c or {})
	end
	function tab:CreateButton(c)
		if type(c) == "string" then
			c = { Name = c }
		end
		return createButton(self, c or {})
	end
	function tab:CreateLabel(c)
		if type(c) == "string" then
			c = { Name = c }
		end
		return createLabel(self, c or {})
	end
	function tab:CreateParagraph(c)
		if type(c) == "string" then
			c = { Name = c }
		end
		return createParagraph(self, c or {})
	end
	function tab:CreateDivider()
		return createDivider(self)
	end
	function tab:CreateColorPicker(c)
		return createColorPicker(self, c or {})
	end

	function tab:Close()
		local index = nil
		for i, t in ipairs(win._tabs) do
			if t == self then
				index = i
			end
		end
		if not index then
			return
		end
		local wasActive = win._activeTab == self
		table.remove(win._tabs, index)
		for i, p in ipairs(win._pages) do
			if p == self._page then
				table.remove(win._pages, i)
				break
			end
		end
		pcall(function()
			self._page:Destroy()
			self._button:Destroy()
		end)
		if wasActive then
			win._activeTab = nil
			if win._tabs[1] then
				win:SelectTab(win._tabs[1])
			end
		end
	end

	function tab:GetPage()
		return self._page
	end

	table.insert(win._tabs, tab)
	table.insert(win._pages, page)
	win:SelectTab(win._activeTab or tab)
	return tab
end

--------------------------------------------------------------------------------
-- Window API
--------------------------------------------------------------------------------

local function encodeValue(v)
	if typeof(v) == "Color3" then
		return { __type = "Color3", hex = toHex(v) }
	end
	if typeof(v) == "EnumItem" then
		return { __type = "Enum", enum = tostring(v) }
	end
	return v
end

local function decodeValue(v)
	if type(v) == "table" and v.__type == "Color3" then
		return hex(v.hex)
	end
	if type(v) == "table" and v.__type == "Enum" then
		local ok, item = pcall(function()
			local parts = string.split(tostring(v.enum), ".")
			return Enum[parts[2]][parts[3]]
		end)
		if ok then
			return item
		end
	end
	return v
end

function Delta:CreateWindow(options)
	options = options or {}
	local win = {}
	win.GuiName = options.GuiName or "DeltaUI"
	win.Title = tostring(options.Title or "Delta UI")
	win.Subtitle = tostring(options.Subtitle or "Delta UI Library")
	win.ConfigFolder = tostring(options.ConfigFolder or "DeltaUI")
	win._flags = {}
	win._setters = {}
	win._binds = {}
	win._iconBinds = {}
	win._themeHooks = {}
	win._conns = {}
	win._tabs = {}
	win._pages = {}
	win._openDropdowns = {}
	win._keybinds = {}
	win._toasts = {}
	win._theme = options.Theme or "Delta"
	if not THEMES[win._theme] then
		win._theme = "Delta"
	end
	win._scale = tonumber(options.Scale) or 1
	win._visible = true
	win._collapsed = false
	win._destroyed = false
	win._notifyId = 0
	win._toggleKey = options.ToggleKey
	win._lastConfig = options.ConfigName or "default"

	-- Close windows from an earlier run with the same GuiName. Their loops must
	-- stop too, not only their ScreenGui.
	for i = #Delta._windows, 1, -1 do
		local old = Delta._windows[i]
		if old and old.GuiName == win.GuiName then
			pcall(function()
				old:Destroy()
			end)
		end
	end
	purgeGui(win.GuiName)
	table.insert(Delta._windows, win)
	buildShell(win, options)
	pcall(fmakeDir, win.ConfigFolder)

	function win:GetFlag(flag)
		return self._flags[flag]
	end

	function win:SetFlag(flag, value)
		applyFlag(self, flag, value, false)
	end

	function win:SetTheme(name)
		applyTheme(self, name)
	end

	function win:GetTheme()
		return self._theme
	end

	function win:SetToggleKey(key)
		self._toggleKey = key
	end

	function win:SetVisible(v)
		self._visible = v and true or false
		if self._holder then
			self._holder.Visible = self._visible
		end
	end

	function win:IsVisible()
		return self._visible
	end

	function win:SetCollapsed(v)
		self._collapsed = v and true or false
		if self._collapseIcon then
			self._collapseIcon:SetAttribute("IconName", self._collapsed and "chevronright" or "chevronleft")
			pcall(repaintIcon, self._collapseIcon, THEMES[self._theme].sub)
		end
		pcall(self._fit)
	end

	function win:SetScale(n)
		self._scale = clamp(tonumber(n) or 1, 0.6, 1.6)
		pcall(self._fit)
	end

	function win:GetKeybinds()
		return self._keybinds
	end

	function win:SelectTab(tab)
		self._activeTab = tab
		for _, page in ipairs(self._pages) do
			page.Visible = (page._tab == tab)
		end
		for _, t in ipairs(self._tabs) do
			renderTabButton(self, t)
		end
	end

	function win:GetActiveTab()
		return self._activeTab
	end

	function win:_openSettings()
		for _, t in ipairs(self._tabs) do
			local title = tostring(t.Title):lower()
			if title == "settings" or (t.Tag and tostring(t.Tag):lower() == "settings") then
				self:SelectTab(t)
				return t
			end
		end
		self:Notify({ Title = "Settings", Content = "No tab named Settings in this window.", Type = "Warning" })
		return nil
	end

	function win:_applySearch(query)
		query = tostring(query or ""):lower()
		local showAll = query == ""
		local activeMatches = -1
		for _, t in ipairs(self._tabs) do
			local currentSection = nil
			local sectionMatch = false
			local pageMatches = 0
			for _, item in ipairs(t._items) do
				if item.kind == "section" then
					if currentSection and currentSection.block then
						currentSection.block.Visible = showAll or sectionMatch
					end
					currentSection = item
					sectionMatch = false
					if item.block then
						item.block.Visible = showAll
					end
				else
					local match = showAll or item.text:find(query, 1, true) ~= nil
					if item.block then
						item.block.Visible = match
					end
					if match then
						pageMatches = pageMatches + 1
						sectionMatch = true
					end
				end
			end
			if currentSection and currentSection.block then
				currentSection.block.Visible = showAll or sectionMatch
			end
			t._matches = pageMatches
			if t == self._activeTab then
				activeMatches = pageMatches
			end
		end
		if not showAll and activeMatches == 0 then
			for _, t in ipairs(self._tabs) do
				if t._matches > 0 then
					self:SelectTab(t)
					break
				end
			end
		end
	end

	function win:Notify(o)
		o = o or {}
		if self._destroyed then
			return
		end
		local theme = THEMES[self._theme]
		local kind = o.Type or "Info"
		local accent = theme.accent
		if kind == "Success" then
			accent = theme.success
		elseif kind == "Warning" then
			accent = theme.warn
		elseif kind == "Error" then
			accent = theme.danger
		end
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		if not self._notifyHolder or not self._notifyHolder.Parent then
			local holder = mk("Frame", {
				Name = "Notifications",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -14, 0, 70),
				Size = UDim2.new(0, math.min(300, vp.X - 24), 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				ZIndex = 80,
			}, self.Gui)
			mk("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 8),
			}, holder)
			self._notifyHolder = holder
		end
		self._notifyId = self._notifyId + 1
		local toast = mk("Frame", {
			Name = "Toast",
			BackgroundColor3 = theme.surface,
			BackgroundTransparency = 1,
			Size = UDim2.new(0, math.min(300, vp.X - 24), 0, 54),
			AutomaticSize = Enum.AutomaticSize.Y,
			BorderSizePixel = 0,
			ZIndex = 81,
			LayoutOrder = -self._notifyId,
		}, self._notifyHolder)
		corner(toast, 12)
		stroke(toast, accent, 1, 0.35)
		pad(toast, 14, 10, 14, 12)
		mk("Frame", {
			BackgroundColor3 = accent,
			Size = UDim2.fromOffset(3, 16),
			Position = UDim2.fromOffset(0, 3),
			BorderSizePixel = 0,
		}, toast)
		local title = mk("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -10, 0, 18),
			Position = UDim2.fromOffset(10, 0),
			Font = FONT_BOLD,
			Text = tostring(o.Title or kind),
			TextColor3 = theme.text,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextTransparency = 1,
		}, toast)
		local body = mk("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -10, 0, 0),
			Position = UDim2.fromOffset(10, 20),
			AutomaticSize = Enum.AutomaticSize.Y,
			Font = FONT,
			Text = tostring(o.Content or ""),
			TextColor3 = theme.sub,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			TextTransparency = 1,
		}, toast)
		local duration = tonumber(o.Duration) or 4
		table.insert(self._toasts, toast)
		TweenService:Create(toast, TweenInfo.new(0.18), { BackgroundTransparency = 0.04 }):Play()
		TweenService:Create(title, TweenInfo.new(0.18), { TextTransparency = 0 }):Play()
		TweenService:Create(body, TweenInfo.new(0.18), { TextTransparency = 0 }):Play()
		task.delay(duration, function()
			if self._destroyed or not toast.Parent then
				return
			end
			TweenService:Create(toast, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(title, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
			TweenService:Create(body, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
			task.wait(0.24)
			pcall(function()
				toast:Destroy()
			end)
		end)
	end

	function win:SaveConfig(name)
		name = tostring(name or "default")
		if type(writefile) ~= "function" or type(makefolder) ~= "function" then
			self:Notify({ Title = "Save config", Content = "Your executor has no writefile. Changes are not saved.", Type = "Error" })
			return false
		end
		local data = { theme = self._theme, scale = self._scale, flags = {} }
		for flag, value in pairs(self._flags) do
			data.flags[flag] = encodeValue(value)
		end
		local ok, raw = pcall(function()
			return HttpService:JSONEncode(data)
		end)
		if not ok then
			self:Notify({ Title = "Save config", Content = "Could not encode the config.", Type = "Error" })
			return false
		end
		pcall(fmakeDir, self.ConfigFolder)
		local path = self.ConfigFolder .. "/" .. name .. ".json"
		local written = fwrite(path, raw)
		self._lastConfig = name
		if written then
			self:Notify({ Title = "Saved", Content = "Config saved to " .. path, Type = "Success", Duration = 2.5 })
			return true
		end
		self:Notify({ Title = "Save config", Content = "Could not write " .. path, Type = "Error" })
		return false
	end

	function win:LoadConfig(name)
		name = tostring(name or "default")
		if type(readfile) ~= "function" then
			self:Notify({ Title = "Load config", Content = "Your executor has no readfile.", Type = "Error" })
			return false
		end
		local path = self.ConfigFolder .. "/" .. name .. ".json"
		local raw = fread(path)
		if not raw then
			self:Notify({ Title = "Load config", Content = "No file at " .. path, Type = "Warning" })
			return false
		end
		local ok, data = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if not ok or type(data) ~= "table" then
			self:Notify({ Title = "Load config", Content = "That config file is not valid JSON.", Type = "Error" })
			return false
		end
		if type(data.theme) == "string" and THEMES[data.theme] then
			self:SetTheme(data.theme)
		end
		if tonumber(data.scale) then
			self:SetScale(tonumber(data.scale))
		end
		local applied, skipped = 0, 0
		if type(data.flags) == "table" then
			for flag, value in pairs(data.flags) do
				if self._setters[flag] then
					applyFlag(self, flag, decodeValue(value), false)
					applied = applied + 1
				else
					skipped = skipped + 1
				end
			end
		end
		self._lastConfig = name
		self:Notify({
			Title = "Loaded",
			Content = string.format("%d settings applied. %d unknown flags ignored.", applied, skipped),
			Type = "Success",
		})
		return true
	end

	function win:DeleteConfig(name)
		name = tostring(name or "default")
		local path = self.ConfigFolder .. "/" .. name .. ".json"
		local ok = fdelete(path)
		if ok then
			self:Notify({ Title = "Deleted", Content = path, Type = "Success", Duration = 2.5 })
		end
		return ok
	end

	function win:ListConfigs()
		local out = {}
		for _, path in ipairs(flist(self.ConfigFolder)) do
			local name = tostring(path):match("([^/\\]+)%.json$")
			if name then
				table.insert(out, name)
			end
		end
		return out
	end

	function win:CreateTab(cfg)
		if type(cfg) == "string" then
			cfg = { Title = cfg }
		end
		return makeTab(self, cfg or {})
	end

	function win:Destroy()
		if self._destroyed then
			return
		end
		self._destroyed = true
		for _, conn in ipairs(self._conns) do
			pcall(function()
				conn:Disconnect()
			end)
		end
		self._conns = {}
		for i = #Delta._windows, 1, -1 do
			if Delta._windows[i] == self then
				table.remove(Delta._windows, i)
			end
		end
		pcall(function()
			if self.Gui then
				self.Gui:Destroy()
			end
		end)
	end

	if options.Theme and THEMES[options.Theme] then
		applyTheme(win, options.Theme)
	end
	win:SetCollapsed(false)
	win:SetVisible(true)

	return win
end

function Delta:SetTheme(name)
	for _, win in ipairs(Delta._windows) do
		applyTheme(win, name)
	end
end

function Delta:GetWindows()
	return Delta._windows
end

function Delta:Destroy()
	while #Delta._windows > 0 do
		local win = Delta._windows[1]
		pcall(function()
			win:Destroy()
		end)
		if Delta._windows[1] == win then
			table.remove(Delta._windows, 1)
		end
	end
	Delta._windows = {}
end

return Delta
