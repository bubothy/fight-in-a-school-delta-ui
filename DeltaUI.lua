--[[
	DeltaUI.lua  ·  Delta Executor style interface library for Roblox
	One file. No external assets. Every icon is drawn with Frames.

	Load:
		local Delta = loadstring(game:HttpGet("https://raw.githubusercontent.com/USER/REPO/main/DeltaUI.lua"))()
		local Win = Delta:CreateWindow({ Title = "My Script", Subtitle = "Delta UI" })

	Read README.md for the full API table.
]]

local ENV = (getgenv and getgenv()) or _G

do -- Destroy the previous run of this library, if one exists.
	local ok, old = pcall(function()
		return ENV.DeltaUIInstance
	end)
	if ok and type(old) == "table" then
		pcall(function()
			old:Destroy()
		end)
	end
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")

local LP = Players.LocalPlayer
local TOUCH = UIS.TouchEnabled
local FONT = Enum.Font.Gotham
local FONT_MED = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

local TOUCH_MIN = 44
local ROW_H = TOUCH and 58 or 54
local CTL_H = TOUCH and 44 or 34

local function warnErr(where, err)
	warn("[DeltaUI] " .. tostring(where) .. ": " .. tostring(err))
end

local function safe(where, fn, ...)
	local ok, a, b, c = pcall(fn, ...)
	if not ok then
		warnErr(where, a)
		return false, a
	end
	return true, a, b, c
end

local function mk(class, props, parent)
	local inst = Instance.new(class)
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then
				inst[k] = v
			end
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function corner(inst, r)
	return mk("UICorner", { CornerRadius = UDim.new(0, r or 8) }, inst)
end

local function stroke(inst, color, thickness, transparency)
	return mk("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, inst)
end

local function pad(inst, l, t, r, b)
	return mk("UIPadding", {
		PaddingLeft = UDim.new(0, l or 0),
		PaddingTop = UDim.new(0, t or 0),
		PaddingRight = UDim.new(0, r or 0),
		PaddingBottom = UDim.new(0, b or 0),
	}, inst)
end

local function hex(s)
	s = tostring(s or "FFFFFF"):gsub("#", "")
	local r = tonumber(s:sub(1, 2), 16) or 255
	local g = tonumber(s:sub(3, 4), 16) or 255
	local b = tonumber(s:sub(5, 6), 16) or 255
	return Color3.fromRGB(r, g, b)
end

local function toHex(c)
	local r = math.floor(math.clamp(c.R * 255 + 0.5, 0, 255))
	local g = math.floor(math.clamp(c.G * 255 + 0.5, 0, 255))
	local b = math.floor(math.clamp(c.B * 255 + 0.5, 0, 255))
	return string.format("%02X%02X%02X", r, g, b)
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function clamp(v, lo, hi)
	if v < lo then
		return lo
	elseif v > hi then
		return hi
	end
	return v
end

local function round(v)
	return math.floor(v + 0.5)
end

local warnings = {}

local function softWarn(msg)
	if not warnings[msg] then
		warnings[msg] = true
		warn("[DeltaUI] " .. msg)
	end
end

--------------------------------------------------------------------------------
-- Themes
--------------------------------------------------------------------------------

local THEME_DEFS = {
	Delta = {
		accent = "2F7FF6",
		bg = "16181C",
		surface = "1E2126",
		surface2 = "262A31",
		text = "F2F4F7",
		sub = "9AA0A6",
		track = "2E333B",
		success = "34C759",
		warn = "F5A524",
		danger = "F05252",
	},
	Violet = {
		accent = "8B5CF6",
		bg = "15131C",
		surface = "1E1B28",
		surface2 = "282435",
		text = "F4F1FB",
		sub = "A29CB4",
		track = "332E42",
		success = "34C759",
		warn = "F5A524",
		danger = "F05252",
	},
	Emerald = {
		accent = "22C55E",
		bg = "101714",
		surface = "17211C",
		surface2 = "1F2B25",
		text = "EFF7F2",
		sub = "94A89C",
		track = "2A3A32",
		success = "34C759",
		warn = "F5A524",
		danger = "F05252",
	},
	Rose = {
		accent = "F43F5E",
		bg = "1A1214",
		surface = "241A1D",
		surface2 = "2F2125",
		text = "FDF1F3",
		sub = "B29AA0",
		track = "3B2A2F",
		success = "34C759",
		warn = "F5A524",
		danger = "F05252",
	},
	Amber = {
		accent = "F5A524",
		bg = "17140E",
		surface = "211D15",
		surface2 = "2C261B",
		text = "FBF6EC",
		sub = "ADA18C",
		track = "3A3324",
		success = "34C759",
		warn = "F5A524",
		danger = "F05252",
	},
}

local THEMES = {}
for name, def in pairs(THEME_DEFS) do
	THEMES[name] = {}
	for k, v in pairs(def) do
		THEMES[name][k] = hex(v)
	end
	THEMES[name].name = name
end

local THEME_ORDER = { "Delta", "Violet", "Emerald", "Rose", "Amber" }

--------------------------------------------------------------------------------
-- Icons: every glyph is built from Frames
--------------------------------------------------------------------------------

local function ipart(holder, x, y, w, h, rot, color, radius)
	local f = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		Rotation = rot or 0,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	}, holder)
	if radius and radius > 0 then
		corner(f, radius)
	end
	return f
end

local function iring(holder, x, y, w, h, color, thickness)
	local f = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		BackgroundTransparency = 1,
	}, holder)
	corner(f, 999)
	stroke(f, color, thickness, 0)
	return f
end

local ICON_DRAW = {
	x = function(h, c)
		ipart(h, 0.5, 0.5, 0.86, 0.11, 45, c, 1)
		ipart(h, 0.5, 0.5, 0.86, 0.11, -45, c, 1)
	end,
	close = function(h, c)
		ipart(h, 0.5, 0.5, 0.86, 0.11, 45, c, 1)
		ipart(h, 0.5, 0.5, 0.86, 0.11, -45, c, 1)
	end,
	plus = function(h, c)
		ipart(h, 0.5, 0.5, 0.8, 0.11, 0, c, 1)
		ipart(h, 0.5, 0.5, 0.11, 0.8, 0, c, 1)
	end,
	search = function(h, c)
		iring(h, 0.44, 0.44, 0.62, 0.62, c, 2)
		ipart(h, 0.79, 0.79, 0.34, 0.1, 45, c, 1)
	end,
	chevronright = function(h, c)
		ipart(h, 0.44, 0.36, 0.44, 0.1, 45, c, 1)
		ipart(h, 0.44, 0.64, 0.44, 0.1, -45, c, 1)
	end,
	chevronleft = function(h, c)
		ipart(h, 0.56, 0.36, 0.44, 0.1, -45, c, 1)
		ipart(h, 0.56, 0.64, 0.44, 0.1, 45, c, 1)
	end,
	chevrondown = function(h, c)
		ipart(h, 0.34, 0.45, 0.44, 0.1, 45, c, 1)
		ipart(h, 0.66, 0.45, 0.44, 0.1, -45, c, 1)
	end,
	home = function(h, c)
		ipart(h, 0.5, 0.3, 0.44, 0.1, 36, c, 1)
		ipart(h, 0.5, 0.3, 0.44, 0.1, -36, c, 1)
		ipart(h, 0.5, 0.64, 0.56, 0.44, 0, c, 2)
		ipart(h, 0.5, 0.72, 0.18, 0.28, 0, hex("16181C"), 1)
	end,
	terminal = function(h, c)
		local f = mk("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.94, 0.76),
			BackgroundTransparency = 1,
		}, h)
		corner(f, 3)
		stroke(f, c, 2, 0)
		ipart(h, 0.36, 0.4, 0.26, 0.09, 40, c, 1)
		ipart(h, 0.36, 0.62, 0.26, 0.09, -40, c, 1)
		ipart(h, 0.66, 0.64, 0.2, 0.09, 0, c, 1)
	end,
	settings = function(h, c)
		iring(h, 0.5, 0.5, 0.56, 0.56, c, 2)
		ipart(h, 0.5, 0.12, 0.16, 0.16, 0, c, 1)
		ipart(h, 0.5, 0.88, 0.16, 0.16, 0, c, 1)
		ipart(h, 0.12, 0.5, 0.16, 0.16, 0, c, 1)
		ipart(h, 0.88, 0.5, 0.16, 0.16, 0, c, 1)
		ipart(h, 0.5, 0.5, 0.2, 0.2, 0, c, 1)
	end,
	sword = function(h, c)
		ipart(h, 0.62, 0.34, 0.13, 0.58, 45, c, 1)
		ipart(h, 0.42, 0.62, 0.46, 0.12, 45, c, 1)
		ipart(h, 0.28, 0.78, 0.12, 0.2, 45, c, 1)
	end,
	crosshair = function(h, c)
		iring(h, 0.5, 0.5, 0.62, 0.62, c, 2)
		ipart(h, 0.5, 0.1, 0.11, 0.22, 0, c, 1)
		ipart(h, 0.5, 0.9, 0.11, 0.22, 0, c, 1)
		ipart(h, 0.1, 0.5, 0.22, 0.11, 0, c, 1)
		ipart(h, 0.9, 0.5, 0.22, 0.11, 0, c, 1)
		ipart(h, 0.5, 0.5, 0.14, 0.14, 0, c, 1)
	end,
	eye = function(h, c)
		local f = mk("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.92, 0.56),
			BackgroundTransparency = 1,
		}, h)
		corner(f, 999)
		stroke(f, c, 2, 0)
		ipart(h, 0.5, 0.5, 0.22, 0.36, 0, c, 1)
	end,
	run = function(h, c)
		ipart(h, 0.3, 0.36, 0.4, 0.1, 40, c, 1)
		ipart(h, 0.3, 0.64, 0.4, 0.1, -40, c, 1)
		ipart(h, 0.66, 0.36, 0.4, 0.1, 40, c, 1)
		ipart(h, 0.66, 0.64, 0.4, 0.1, -40, c, 1)
	end,
	shield = function(h, c)
		local f = mk("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.7, 0.84),
			BackgroundTransparency = 1,
		}, h)
		corner(f, 6)
		stroke(f, c, 2, 0)
		ipart(h, 0.42, 0.46, 0.16, 0.34, 45, c, 1)
		ipart(h, 0.6, 0.5, 0.24, 0.1, 45, c, 1)
	end,
	globe = function(h, c)
		iring(h, 0.5, 0.5, 0.84, 0.84, c, 2)
		ipart(h, 0.5, 0.5, 0.84, 0.08, 0, c, 1)
		local f = mk("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.4, 0.84),
			BackgroundTransparency = 1,
		}, h)
		corner(f, 999)
		stroke(f, c, 1.6, 0)
	end,
	sliders = function(h, c)
		ipart(h, 0.5, 0.24, 0.8, 0.08, 0, c, 1)
		ipart(h, 0.5, 0.5, 0.8, 0.08, 0, c, 1)
		ipart(h, 0.5, 0.76, 0.8, 0.08, 0, c, 1)
		ipart(h, 0.32, 0.24, 0.2, 0.2, 0, c, 1)
		ipart(h, 0.68, 0.5, 0.2, 0.2, 0, c, 1)
		ipart(h, 0.42, 0.76, 0.2, 0.2, 0, c, 1)
	end,
	user = function(h, c)
		iring(h, 0.5, 0.3, 0.4, 0.4, c, 2)
		local f = mk("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.8),
			Size = UDim2.fromScale(0.66, 0.34),
			BackgroundTransparency = 1,
		}, h)
		corner(f, 8)
		stroke(f, c, 2, 0)
	end,
	signal = function(h, c)
		ipart(h, 0.24, 0.72, 0.16, 0.24, 0, c, 1)
		ipart(h, 0.5, 0.54, 0.16, 0.44, 0, c, 1)
		ipart(h, 0.76, 0.34, 0.16, 0.66, 0, c, 1)
	end,
	bolt = function(h, c)
		ipart(h, 0.56, 0.34, 0.16, 0.42, 24, c, 1)
		ipart(h, 0.44, 0.66, 0.16, 0.42, 24, c, 1)
	end,
	gauge = function(h, c)
		iring(h, 0.5, 0.56, 0.8, 0.8, c, 2)
		ipart(h, 0.5, 0.56, 0.3, 0.09, 40, c, 1)
		ipart(h, 0.5, 0.56, 0.13, 0.13, 0, c, 1)
	end,
	save = function(h, c)
		local f = mk("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.8, 0.8),
			BackgroundTransparency = 1,
		}, h)
		corner(f, 3)
		stroke(f, c, 2, 0)
		ipart(h, 0.5, 0.34, 0.42, 0.2, 0, c, 1)
		ipart(h, 0.5, 0.66, 0.34, 0.2, 0, c, 1)
	end,
	key = function(h, c)
		iring(h, 0.32, 0.36, 0.34, 0.34, c, 2)
		ipart(h, 0.62, 0.62, 0.42, 0.09, 45, c, 1)
		ipart(h, 0.78, 0.5, 0.09, 0.2, 45, c, 1)
	end,
}

local function icon(parent, name, size, color, position, anchor)
	local holder = mk("Frame", {
		Name = "Icon_" .. tostring(name),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(size, size),
		AnchorPoint = anchor or Vector2.new(0, 0.5),
		Position = position or UDim2.new(0, 0, 0.5, 0),
	}, parent)
	holder:SetAttribute("IconName", tostring(name))
	local draw = ICON_DRAW[name]
	if draw then
		draw(holder, color)
	else
		mk("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Font = FONT_BOLD,
			Text = tostring(name):sub(1, 1):upper(),
			TextColor3 = color,
			TextSize = size * 0.62,
			TextXAlignment = Enum.TextXAlignment.Center,
		}, holder)
	end
	holder:SetAttribute("IconColor", toHex(color))
	return holder
end

local function repaintIcon(holder, color)
	local name = holder:GetAttribute("IconName")
	local size = holder.AbsoluteSize.X
	if size <= 0 then
		size = holder.Size.X.Offset
	end
	holder:ClearAllChildren()
	local draw = ICON_DRAW[name]
	if draw then
		draw(holder, color)
	else
		mk("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Font = FONT_BOLD,
			Text = tostring(name):sub(1, 1):upper(),
			TextColor3 = color,
			TextSize = size * 0.62,
			TextXAlignment = Enum.TextXAlignment.Center,
		}, holder)
	end
	holder:SetAttribute("IconColor", toHex(color))
end

--------------------------------------------------------------------------------
-- Base buttons
--------------------------------------------------------------------------------

local MOUSE = UIS.MouseEnabled

local function hoverBind(button, onTransparency, offTransparency)
	if not MOUSE then
		return
	end
	button.MouseEnter:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12), {
			BackgroundTransparency = onTransparency,
		}):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.12), {
			BackgroundTransparency = offTransparency,
		}):Play()
	end)
end

-- Generic pill button. Returns the frame with :SetText and :SetEnabled.
local function makeButton(parent, opts)
	opts = opts or {}
	local primary = opts.primary == true
	local height = opts.height or CTL_H
	local btn = mk("Frame", {
		Name = opts.name or "Button",
		BackgroundColor3 = opts.bg or (primary and hex("2F7FF6") or hex("262A31")),
		BackgroundTransparency = primary and 0 or 0.1,
		Size = opts.size or UDim2.new(1, 0, 0, height),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, parent)
	corner(btn, opts.radius or 10)
	if opts.icon then
		local ic = icon(btn, opts.icon, math.min(18, height - 10), opts.iconColor or hex("F2F4F7"), UDim2.new(0, 12, 0, 0.5))
		ic.Name = "BtnIcon"
	end
	local label = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -32, 1, 0),
		Position = UDim2.new(0, 16, 0, 0),
		Font = FONT_MED,
		Text = opts.text or "",
		TextColor3 = opts.textColor or hex("F2F4F7"),
		TextSize = opts.textSize or 14,
		TextXAlignment = opts.align or Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, btn)
	if opts.icon and (opts.align == nil or opts.align == Enum.TextXAlignment.Center) then
		label.Position = UDim2.new(0, 12, 0, 0)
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