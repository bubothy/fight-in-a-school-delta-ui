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

	local searchBox = mk("Frame", {
		Name = "Search",
		BackgroundColor3 = theme.surface,
		BackgroundTransparency = 0.25,
		Size = UDim2.new(1, -24, 0, searchH),
		Position = UDim2.fromOffset(12, 64),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, root)
	corner(searchBox, 10)
	bind(win, searchBox, "BackgroundColor3", "surface")
	local searchIcon = icon(searchBox, "search", 16, theme.sub, UDim2.fromOffset(11, 0), Vector2.new(0, 0.5))
	bindIcon(win, searchIcon, "sub")
	local searchInput = mk("TextBox", {
		Name = "Input",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -44, 1, 0),
		Position = UDim2.fromOffset(35, 0),
		Font = FONT,
		Text = "",
		PlaceholderText = "Search settings",
		PlaceholderColor3 = theme.sub,
		TextColor3 = theme.text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, searchBox)
	win._searchInput = searchInput
	bind(win, searchInput, "TextColor3", "text")
	searchInput:GetPropertyChangedSignal("Text"):Connect(function()
		win:_applySearch(searchInput.Text)
	end)

	local tabBar = mk("ScrollingFrame", {
		Name = "TabBar",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -24, 0, tabH + 4),
		Position = UDim2.fromOffset(12, tabY),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ClipsDescendants = true,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, root)
	mk("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, tabBar)

	local content = mk("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -24, 1, -(contentY + footerH + 24)),
		Position = UDim2.fromOffset(12, contentY),
		ClipsDescendants = true,
	}, root)
	win._content = content

	local footer = mk("Frame", {
		Name = "Footer",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -24, 0, footerH),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -12),
	}, root)
	win._footer = footer
	mk("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, footer)

	local saveBtn = makeButton(footer, {
		text = "Save config",
		icon = "save",
		primary = true,
		size = UDim2.fromOffset(TOUCH and 118 or 128, footerH),
		height = footerH,
		bg = theme.accent,
	})
	saveBtn.Frame.LayoutOrder = 1
	bind(win, saveBtn.Frame, "BackgroundColor3", "accent")
	saveBtn.Frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			win:SaveConfig(win._lastConfig or "default")
		end
	end)

	local loadBtn = makeButton(footer, {
		text = "Load",
		size = UDim2.fromOffset(TOUCH and 74 or 84, footerH),
		height = footerH,
		bg = theme.surface2,
	})
	loadBtn.Frame.LayoutOrder = 2
	bind(win, loadBtn.Frame, "BackgroundColor3", "surface2")
	loadBtn.Frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			win:LoadConfig(win._lastConfig or "default")
		end
	end)

	local hideBtn = makeButton(footer, {
		text = TOUCH and "Hide" or "Hide menu",
		bg = theme.surface2,
		size = UDim2.fromOffset(TOUCH and 100 or 112, footerH),
		height = footerH,
	})
	hideBtn.Frame.LayoutOrder = 3
	hideBtn.Frame.AnchorPoint = Vector2.new(1, 0)
	hideBtn.Frame.Position = UDim2.new(1, 0, 0, 0)
	bind(win, hideBtn.Frame, "BackgroundColor3", "surface2")
	hideBtn.Frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			win:SetVisible(false)
		end
	end)

	local fab = mk("Frame", {
		Name = "FloatingButton",
		BackgroundColor3 = theme.accent,
		Size = UDim2.fromOffset(46, 46),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 14),
		ZIndex = 60,
		BorderSizePixel = 0,
	}, gui)
	corner(fab, 23)
	win._fab = fab
	bind(win, fab, "BackgroundColor3", "accent")
	stroke(fab, Color3.fromRGB(0, 0, 0), 1, 0.7)
	mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Font = FONT_BOLD,
		Text = "Δ",
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextSize = 22,
		ZIndex = 61,
	}, fab)
	fab.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			win:SetVisible(not win._visible)
		end
	end)

	local function fit()
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local wantW = options.Width or BASE_W
		local wantH = options.Height or BASE_H
		if TOUCH or vp.X < 700 then
			local desired = math.clamp(math.min(vp.X / 720, vp.Y / 520), 0.7, 1)
			win._scaleObj.Scale = math.min(win._scale, desired)
			local s = math.max(win._scaleObj.Scale, 0.01)
			wantW = math.min(wantW, (vp.X - 14) / s)
			wantH = math.min(wantH, (vp.Y - 96) / s)
		else
			win._scaleObj.Scale = win._scale
		end
		local collapsed = win._collapsed == true
		root.Size = UDim2.fromOffset(wantW, collapsed and 60 or wantH)
		holder.Size = UDim2.fromOffset(wantW + 18, (collapsed and 60 or wantH) + 18)
		tabBar.Visible = not collapsed
		searchBox.Visible = not collapsed
		content.Visible = not collapsed
		footer.Visible = not collapsed
		if TOUCH then
			fab.AnchorPoint = Vector2.new(0, 1)
			fab.Position = UDim2.new(0, 14, 1, -14)
		else
			fab.Position = UDim2.new(1, -14, 0, collapsed and 78 or 14)
		end
		local scaleNow = win._scaleObj.Scale
		local szX = (wantW + 18) * scaleNow
		local szY = ((collapsed and 60 or wantH) + 18) * scaleNow
		if not win._placed then
			win._placed = true
			moveTo((vp.X - szX) / 2, math.max(48, (vp.Y - szY) / 2 - 8))
		else
			moveTo(holder.Position.X.Offset, holder.Position.Y.Offset)
		end
	end
	win._fit = fit
	pcall(fit)

	local cam = workspace.CurrentCamera
	if cam then
		table.insert(win._conns, cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			pcall(fit)
		end))
	end

	local frames, accum = 0, 0
	table.insert(win._conns, RunService.Heartbeat:Connect(function(dt)
		frames = frames + 1
		accum = accum + dt
		if accum >= 0.5 then
			local fps = round(frames / accum)
			win._fps = fps
			pcall(function()
				fpsLabel.Text = string.format("%d FPS", fps)
			end)
			frames, accum = 0, 0
		end
	end))

	local stats = nil
	pcall(function()
		stats = game:GetService("Stats")
	end)
	task.spawn(function()
		while not win._destroyed do
			local ping = nil
			if stats then
				pcall(function()
					local item = stats.Network.ServerStatsItem["Data Ping"]
					if item then
						ping = item:GetValue()
					end
				end)
			end
			if ping then
				win._ping = ping
				pcall(function()
					pingLabel.Text = string.format("%d ms", round(ping))
				end)
			end
			task.wait(0.5)
		end
	end)

	table.insert(win._conns, UIS.InputBegan:Connect(function(input, busy)
		if busy or win._capturing then
			return
		end
		if win._toggleKey and input.KeyCode == win._toggleKey then
			win:SetVisible(not win._visible)
		end
	end))

	win._pillRow = pillRow
	win._tabBar = tabBar
	win._searchBox = searchBox
	return win
end

--------------------------------------------------------------------------------
-- Rows and element blocks
--------------------------------------------------------------------------------

local function addBlock(tab, height, searchText)
	local block = mk("Frame", {
		Name = "Block",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, height or 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BorderSizePixel = 0,
	}, tab.Body)
	mk("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 0),
	}, block)
	table.insert(tab._items, { kind = "row", block = block, text = (searchText or ""):lower() })
	return block
end

local function addRow(tab, title, desc, ctlWidth, height)
	local win = tab.Win
	local h = height or ROW_H
	local block = addBlock(tab, 0, (title or "") .. " " .. (desc or ""))
	local row = mk("Frame", {
		Name = "Row",
		BackgroundColor3 = THEMES[win._theme].surface2,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, h),
		LayoutOrder = 1,
		BorderSizePixel = 0,
	}, block)
	corner(row, 8)

	local titleLabel = mk("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -(ctlWidth or 0) - 36, 0, desc and 18 or h),
		Position = UDim2.fromOffset(12, desc and 9 or 0),
		Font = FONT_BOLD,
		Text = tostring(title or ""),
		TextColor3 = THEMES[win._theme].text,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, row)
	bind(win, titleLabel, "TextColor3", "text")

	local descLabel = nil
	if desc and desc ~= "" then
		descLabel = mk("TextLabel", {
			Name = "Desc",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -(ctlWidth or 0) - 36, 0, 15),
			Position = UDim2.fromOffset(12, 27),
			Font = FONT,
			Text = tostring(desc),
			TextColor3 = THEMES[win._theme].sub,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, row)
		bind(win, descLabel, "TextColor3", "sub")
	end

	local ctl = mk("Frame", {
		Name = "Control",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, ctlWidth or 0, 0, h),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
	}, row)

	local line = mk("Frame", {
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.93,
		Size = UDim2.new(1, -24, 0, 1),
		Position = UDim2.fromOffset(12, h - 1),
		BorderSizePixel = 0,
	}, row)

	if MOUSE then
		row.MouseEnter:Connect(function()
			row.BackgroundTransparency = 0.9
		end)
		row.MouseLeave:Connect(function()
			row.BackgroundTransparency = 1
		end)
	end

	return row, ctl, titleLabel, descLabel, block, line
end

local function storeFlag(win, flag, value)
	if not flag then
		return
	end
	win._flags[flag] = value
end

local function setterFor(win, flag, fn)
	if not flag then
		return
	end
	win._setters[flag] = fn
end

local function applyFlag(win, flag, value, silent)
	if not flag then
		return
	end
	win._flags[flag] = value
	local setter = win._setters[flag]
	if setter then
		safe("set flag " .. tostring(flag), setter, value, silent == true)
	end
end

--------------------------------------------------------------------------------
-- Toggle
--------------------------------------------------------------------------------

local function createToggle(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local flag = cfg.Flag
	local state = cfg.Default and true or false
	local trackW = TOUCH and 48 or 44
	local trackH = TOUCH and 28 or 24

	local row, ctl = addRow(tab, cfg.Name or "Toggle", cfg.Desc, trackW + 4)
	local track = mk("Frame", {
		Name = "Track",
		BackgroundColor3 = THEMES[win._theme].track,
		Size = UDim2.fromOffset(trackW, trackH),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, ctl)
	corner(track, trackH / 2)
	local thumb = mk("Frame", {
		Name = "Thumb",
		BackgroundColor3 = Color3.fromRGB(235, 238, 242),
		Size = UDim2.fromOffset(trackH - 8, trackH - 8),
		Position = UDim2.fromOffset(4, 4),
		BorderSizePixel = 0,
	}, track)
	corner(thumb, (trackH - 8) / 2)

	local element = { Value = state }

	local function render(animate)
		local theme = THEMES[win._theme]
		local on = element.Value
		local target = on and (trackW - trackH + 4) or 4
		if animate then
			TweenService:Create(thumb, TweenInfo.new(0.16, Enum.EasingStyle.Quad), {
				Position = UDim2.fromOffset(target, 4),
			}):Play()
			TweenService:Create(track, TweenInfo.new(0.16), {
				BackgroundColor3 = on and theme.accent or theme.track,
			}):Play()
		else
			thumb.Position = UDim2.fromOffset(target, 4)
			track.BackgroundColor3 = on and theme.accent or theme.track
		end
		thumb.BackgroundColor3 = on and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(235, 238, 242)
	end

	function element:Set(value, silent)
		self.Value = value and true or false
		render(true)
		storeFlag(win, flag, self.Value)
		if not silent and cfg.Callback then
			safe("toggle " .. tostring(cfg.Name), cfg.Callback, self.Value)
		end
	end

	local function flip()
		element:Set(not element.Value, false)
	end
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			flip()
		end
	end)
	row.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			flip()
		end
	end)
	table.insert(win._themeHooks, function()
		render(false)
	end)

	setterFor(win, flag, function(v, silent)
		element.Value = v and true or false
		render(true)
		if not silent and cfg.Callback then
			safe("toggle " .. tostring(cfg.Name), cfg.Callback, element.Value)
		end
	end)
	element:Set(state, true)
	if cfg.Callback and state then
		storeFlag(win, flag, state)
	end
	tab._elements[#tab._elements + 1] = element
	return element
end

--------------------------------------------------------------------------------
-- Slider
--------------------------------------------------------------------------------

local function createSlider(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local flag = cfg.Flag
	local minV = tonumber(cfg.Min) or 0
	local maxV = tonumber(cfg.Max) or 100
	local decimals = cfg.Decimals or (maxV - minV <= 10 and 1 or 0)
	local value = clamp(tonumber(cfg.Default) or minV, minV, maxV)

	local row, ctl = addRow(tab, cfg.Name or "Slider", cfg.Desc, 70, 74)
	local valueLabel = mk("TextLabel", {
		Name = "Value",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(58, 20),
		Position = UDim2.fromOffset(8, 7),
		Font = FONT_MED,
		Text = "",
		TextColor3 = THEMES[win._theme].accent,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, ctl)
	bind(win, valueLabel, "TextColor3", "accent")

	local track = mk("Frame", {
		Name = "Track",
		BackgroundColor3 = THEMES[win._theme].track,
		Size = UDim2.new(1, -24, 0, 6),
		Position = UDim2.fromOffset(12, 52),
		BorderSizePixel = 0,
		ClipsDescendants = false,
	}, row)
	corner(track, 3)
	local fill = mk("Frame", {
		BackgroundColor3 = THEMES[win._theme].accent,
		Size = UDim2.new(0, 0, 1, 0),
		BorderSizePixel = 0,
	}, track)
	corner(fill, 3)
	local knob = mk("Frame", {
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		Size = UDim2.fromOffset(16, 16),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		BorderSizePixel = 0,
	}, track)
	corner(knob, 8)
	local hit = mk("Frame", {
		Name = "HitArea",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, TOUCH and 30 or 22),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
	}, track)

	local element = { Value = value }
	local function fmt(v)
		if decimals <= 0 then
			return tostring(round(v))
		end
		return string.format("%." .. decimals .. "f", v)
	end
	local function render()
		local pct = (maxV == minV) and 0 or (element.Value - minV) / (maxV - minV)
		fill.Size = UDim2.fromScale(pct, 1)
		knob.Position = UDim2.new(pct, 0, 0.5, 0)
		valueLabel.Text = fmt(element.Value)
	end
	function element:Set(v, silent)
		v = clamp(tonumber(v) or minV, minV, maxV)
		self.Value = v
		render()
		storeFlag(win, flag, v)
		if not silent and cfg.Callback then
			safe("slider " .. tostring(cfg.Name), cfg.Callback, v)
		end
	end

	local dragging = false
	local function fromInput(px)
		local abs = track.AbsolutePosition.X
		local w = math.max(1, track.AbsoluteSize.X)
		local pct = clamp((px - abs) / w, 0, 1)
		local raw = minV + pct * (maxV - minV)
		local step = cfg.Step
		if step and step > 0 then
			raw = math.floor(raw / step + 0.5) * step
		end
		element:Set(raw, false)
	end

	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromInput(input.Position.X)
		end
	end)
	row.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromInput(input.Position.X)
		end
	end)
	table.insert(win._conns, UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			fromInput(input.Position.X)
		end
	end))
	table.insert(win._conns, UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
	table.insert(win._themeHooks, render)

	setterFor(win, flag, function(v, silent)
		element.Value = clamp(tonumber(v) or minV, minV, maxV)
		render()
		if not silent and cfg.Callback then
			safe("slider " .. tostring(cfg.Name), cfg.Callback, element.Value)
		end
	end)
	render()
	storeFlag(win, flag, value)
	tab._elements[#tab._elements + 1] = element
	if cfg.Callback and cfg.ApplyDefault then
		safe("slider default", cfg.Callback, value)
	end
	return element
end

--------------------------------------------------------------------------------
-- Dropdown
--------------------------------------------------------------------------------

local function createDropdown(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local values = {}
	for _, v in ipairs(cfg.Values or {}) do
		table.insert(values, tostring(v))
	end
	local selected = cfg.Default
	if selected == nil then
		selected = values[1] or ""
	end
	selected = tostring(selected)
	local ctlW = TOUCH and 150 or 158
	local row, ctl, _, _, block = addRow(tab, cfg.Name or "Dropdown", cfg.Desc, ctlW + 4)

	local button = mk("Frame", {
		Name = "DropdownButton",
		BackgroundColor3 = THEMES[win._theme].surface2,
		BackgroundTransparency = 0.1,
		Size = UDim2.new(1, 0, 0, TOUCH and 44 or 30),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, ctl)
	corner(button, 8)
	local label = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -34, 1, 0),
		Position = UDim2.fromOffset(10, 0),
		Font = FONT_MED,
		Text = selected,
		TextColor3 = THEMES[win._theme].text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, button)
	bind(win, label, "TextColor3", "text")
	local chev = icon(button, "chevrondown", 12, THEMES[win._theme].sub, UDim2.new(1, -18, 0.5, 0), Vector2.new(0.5, 0.5))
	bindIcon(win, chev, "sub")

	local panel = mk("ScrollingFrame", {
		Name = "Options",
		BackgroundColor3 = THEMES[win._theme].surface2,
		BackgroundTransparency = 0.05,
		Size = UDim2.new(1, 0, 0, 0),
		Visible = false,
		LayoutOrder = 2,
		CanvasSize = UDim2.new(0, 0, 0, #values * 34 + 8),
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = THEMES[win._theme].sub,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, block)
	corner(panel, 10)
	pad(panel, 6, 4, 6, 4)
	mk("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 2),
	}, panel)

	local element = { Value = selected }
	local optionButtons = {}

	local function close()
		panel.Visible = false
		element.Open = false
	end
	local function refresh()
		for value, opt in pairs(optionButtons) do
			local isSel = value == element.Value
			opt.Label.TextColor3 = isSel and THEMES[win._theme].accent or THEMES[win._theme].sub
			opt.Frame.BackgroundTransparency = isSel and 0.85 or 1
		end
		label.Text = element.Value
	end
	local function open()
		for _, other in ipairs(win._openDropdowns) do
			if other ~= element then
				pcall(other.Close)
			end
		end
		panel.Size = UDim2.new(1, 0, 0, math.min(#values * 36 + 8, 190))
		panel.Visible = true
		element.Open = true
		local found = false
		for _, other in ipairs(win._openDropdowns) do
			if other == element then
				found = true
			end
		end
		if not found then
			table.insert(win._openDropdowns, element)
		end
	end

	for i, value in ipairs(values) do
		local opt = mk("Frame", {
			BackgroundColor3 = THEMES[win._theme].surface2,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 34),
			LayoutOrder = i,
			BorderSizePixel = 0,
		}, panel)
		corner(opt, 6)
		local optLabel = mk("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -16, 1, 0),
			Position = UDim2.fromOffset(8, 0),
			Font = FONT,
			Text = value,
			TextColor3 = THEMES[win._theme].sub,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, opt)
		optionButtons[value] = { Frame = opt, Label = optLabel }
		opt.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				element:Set(value, false)
				close()
			end
		end)
		if MOUSE then
			opt.MouseEnter:Connect(function()
				if element.Value ~= value then
					opt.BackgroundTransparency = 0.9
				end
			end)
			opt.MouseLeave:Connect(function()
				if element.Value ~= value then
					opt.BackgroundTransparency = 1
				end
			end)
		end
	end

	function element:Set(value, silent)
		value = tostring(value)
		self.Value = value
		refresh()
		storeFlag(win, cfg.Flag, value)
		if not silent and cfg.Callback then
			safe("dropdown " .. tostring(cfg.Name), cfg.Callback, value)
		end
	end
	element.Close = close
	element.Open = false
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			if element.Open then
				close()
			else
				open()
			end
		end
	end)
	table.insert(win._themeHooks, function()
		panel.BackgroundColor3 = THEMES[win._theme].surface2
		button.BackgroundColor3 = THEMES[win._theme].surface2
		refresh()
	end)

	setterFor(win, cfg.Flag, function(v, silent)
		element:Set(v, silent)
	end)
	refresh()
	storeFlag(win, cfg.Flag, selected)
	tab._elements[#tab._elements + 1] = element
	return element
end

--------------------------------------------------------------------------------
-- Keybind
--------------------------------------------------------------------------------

local function keyName(key)
	if key == nil then
		return "None"
	end
	if typeof(key) == "EnumItem" then
		return key.Name
	end
	return tostring(key)
end

local function createKeybind(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local key = cfg.Default
	local row, ctl = addRow(tab, cfg.Name or "Keybind", cfg.Desc, TOUCH and 124 or 112)
	local btn = mk("Frame", {
		Name = "KeyButton",
		BackgroundColor3 = THEMES[win._theme].surface2,
		BackgroundTransparency = 0.1,
		Size = UDim2.new(1, 0, 0, TOUCH and 44 or 30),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, ctl)
	corner(btn, 8)
	local label = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Font = FONT_MED,
		Text = keyName(key),
		TextColor3 = THEMES[win._theme].text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, btn)
	bind(win, label, "TextColor3", "text")

	local element = { Value = key, Listening = false }
	local function render()
		if element.Listening then
			label.Text = "Press a key"
			btn.BackgroundColor3 = THEMES[win._theme].accent
			label.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			label.Text = keyName(element.Value)
			btn.BackgroundColor3 = THEMES[win._theme].surface2
			label.TextColor3 = THEMES[win._theme].text
		end
	end

	function element:Set(newKey, silent)
		self.Value = newKey
		render()
		storeFlag(win, cfg.Flag, newKey)
		if not silent and cfg.Callback then
			safe("keybind " .. tostring(cfg.Name), cfg.Callback, newKey)
		end
	end

	btn.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			element.Listening = true
			win._capturing = true
			render()
		end
	end)
	table.insert(win._conns, UIS.InputBegan:Connect(function(input, busy)
		if not element.Listening or busy then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard then
			element.Listening = false
			win._capturing = false
			if input.KeyCode == Enum.KeyCode.Escape then
				render()
				return
			end
			element:Set(input.KeyCode, false)
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			element.Listening = false
			win._capturing = false
			element:Set(input.UserInputType, false)
		end
	end))
	table.insert(win._conns, UIS.InputBegan:Connect(function(input, busy)
		if busy or element.Listening or win._capturing then
			return
		end
		if element.Value == nil then
			return
		end
		if (element.Value == input.KeyCode and input.KeyCode ~= Enum.KeyCode.Unknown)
			or element.Value == input.UserInputType then
			if cfg.OnPressed then
				safe("keybind press " .. tostring(cfg.Name), cfg.OnPressed)
			end
		end
	end))
	table.insert(win._themeHooks, render)
	table.insert(win._keybinds, {
		Name = cfg.Name or "Keybind",
		Get = function()
			return element.Value
		end,
	})

	setterFor(win, cfg.Flag, function(v, silent)
		element.Value = v
		render()
		if not silent and cfg.Callback then
			safe("keybind " .. tostring(cfg.Name), cfg.Callback, v)
		end
	end)
	render()
	storeFlag(win, cfg.Flag, key)
	tab._elements[#tab._elements + 1] = element
	return element
end

--------------------------------------------------------------------------------
-- Textbox
--------------------------------------------------------------------------------

local function createTextbox(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local ctlW = TOUCH and 150 or 160
	local row, ctl = addRow(tab, cfg.Name or "Input", cfg.Desc, ctlW + 4)
	local box = mk("TextBox", {
		Name = "Input",
		BackgroundColor3 = THEMES[win._theme].surface2,
		BackgroundTransparency = 0.1,
		Size = UDim2.new(1, 0, 0, TOUCH and 38 or 32),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Font = FONT,
		Text = tostring(cfg.Default or ""),
		PlaceholderText = tostring(cfg.Placeholder or "Type here"),
		PlaceholderColor3 = THEMES[win._theme].sub,
		TextColor3 = THEMES[win._theme].text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
	}, ctl)
	corner(box, 8)
	pad(box, 10, 0, 10, 0)
	bind(win, box, "BackgroundColor3", "surface2")
	bind(win, box, "TextColor3", "text")
	bind(win, box, "PlaceholderColor3", "sub")

	local element = { Value = tostring(cfg.Default or "") }
	function element:Set(v, silent)
		v = tostring(v or "")
		self.Value = v
		box.Text = v
		storeFlag(win, cfg.Flag, v)
		if not silent and cfg.Callback then
			safe("textbox " .. tostring(cfg.Name), cfg.Callback, v)
		end
	end
	box.FocusLost:Connect(function(enterPressed)
		if box.Text ~= element.Value then
			element:Set(box.Text, false)
		end
	end)

	setterFor(win, cfg.Flag, function(v, silent)
		element:Set(v, silent)
	end)
	storeFlag(win, cfg.Flag, element.Value)
	tab._elements[#tab._elements + 1] = element
	return element
end

--------------------------------------------------------------------------------
-- Button, label, paragraph, divider
--------------------------------------------------------------------------------

local function createButton(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local block = addBlock(tab, 0, cfg.Name or "Button")
	local btn = makeButton(block, {
		text = cfg.Name or "Button",
		primary = cfg.Primary == true,
		icon = cfg.Icon,
		size = UDim2.new(1, 0, 0, TOUCH and 44 or 38),
		height = TOUCH and 44 or 38,
		bg = cfg.Primary and THEMES[win._theme].accent or THEMES[win._theme].surface2,
		onClick = cfg.Callback,
	})
	btn.Frame.LayoutOrder = 1
	if cfg.Primary then
		bind(win, btn.Frame, "BackgroundColor3", "accent")
	else
		bind(win, btn.Frame, "BackgroundColor3", "surface2")
	end
	pad(block, 0, 2, 0, 2)
	tab._elements[#tab._elements + 1] = btn
	return btn
end

local function createLabel(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local text = cfg.Name or cfg.Text or "Label"
	local block = addBlock(tab, 0, text)
	local label = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = FONT_MED,
		Text = tostring(text),
		TextColor3 = THEMES[win._theme].text,
		TextSize = cfg.TextSize or 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
	}, block)
	pad(block, 12, 6, 12, 6)
	bind(win, label, "TextColor3", "text")
	local element = { SetText = function(_, v)
		label.Text = tostring(v)
	end }
	tab._elements[#tab._elements + 1] = element
	return element
end

local function createParagraph(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local text = cfg.Name or cfg.Text or ""
	local block = addBlock(tab, 0, text)
	local label = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Font = FONT,
		Text = tostring(text),
		TextColor3 = THEMES[win._theme].sub,
		TextSize = cfg.TextSize or 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
	}, block)
	pad(block, 12, 5, 12, 5)
	bind(win, label, "TextColor3", "sub")
	local element = { SetText = function(_, v)
		label.Text = tostring(v)
	end }
	tab._elements[#tab._elements + 1] = element
	return element
end

local function createDivider(tab)
	local block = addBlock(tab, 17, "divider")
	local line = mk("Frame", {
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.92,
		Size = UDim2.new(1, -24, 0, 1),
		Position = UDim2.fromOffset(12, 8),
		BorderSizePixel = 0,
	}, block)
	return line
end

--------------------------------------------------------------------------------
-- Color picker
--------------------------------------------------------------------------------

local function createColorPicker(tab, cfg)
	cfg = cfg or {}
	local win = tab.Win
	local color = cfg.Default or Color3.fromRGB(47, 127, 246)
	local row, ctl, _, _, block = addRow(tab, cfg.Name or "Color", cfg.Desc, 50)
	local swatch = mk("Frame", {
		Name = "Swatch",
		BackgroundColor3 = color,
		Size = UDim2.fromOffset(TOUCH and 44 or 30, TOUCH and 44 or 30),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 2, 0.5, 0),
		BorderSizePixel = 0,
	}, ctl)
	corner(swatch, 8)
	stroke(swatch, Color3.fromRGB(255, 255, 255), 1, 0.7)

	local panel = mk("Frame", {
		Name = "Picker",
		BackgroundColor3 = THEMES[win._theme].surface2,
		BackgroundTransparency = 0.05,
		Size = UDim2.new(1, 0, 0, 0),
		Visible = false,
		LayoutOrder = 2,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, block)
	corner(panel, 10)

	local element = { Value = color, Open = false }
	local rows = {}
	local dragging = nil
	local shown, hexBox

	local function fire(silent)
		swatch.BackgroundColor3 = element.Value
		shown.Text = "#" .. toHex(element.Value)
		hexBox.Text = "#" .. toHex(element.Value)
		storeFlag(win, cfg.Flag, element.Value)
		for _, ch in ipairs(rows) do
			ch.Fill.Size = UDim2.fromScale(ch.Get() / 255, 1)
		end
		if not silent and cfg.Callback then
			safe("colorpicker " .. tostring(cfg.Name), cfg.Callback, element.Value)
		end
	end

	shown = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(90, 18),
		Position = UDim2.fromOffset(12, 8),
		Font = FONT_MED,
		Text = "",
		TextColor3 = THEMES[win._theme].sub,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, panel)
	bind(win, shown, "TextColor3", "sub")

	local function channel(y, name, get, set)
		local r = mk("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -24, 0, 24),
			Position = UDim2.fromOffset(12, y),
		}, panel)
		mk("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(14, 24),
			Font = FONT_MED,
			Text = name,
			TextColor3 = THEMES[win._theme].sub,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, r)
		local track = mk("Frame", {
			BackgroundColor3 = THEMES[win._theme].track,
			Size = UDim2.new(1, -62, 0, 5),
			Position = UDim2.fromOffset(18, 9),
			BorderSizePixel = 0,
		}, r)
		corner(track, 3)
		local fill = mk("Frame", {
			BackgroundColor3 = THEMES[win._theme].accent,
			Size = UDim2.fromScale(1, 1),
			BorderSizePixel = 0,
		}, track)
		corner(fill, 3)
		local hit = mk("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 26),
			Position = UDim2.new(0, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
		}, track)
		local entry = { Fill = fill, Get = get }
		table.insert(rows, entry)

		local function fromX(x)
			local abs = track.AbsolutePosition.X
			local w = math.max(1, track.AbsoluteSize.X)
			local pct = clamp((x - abs) / w, 0, 1)
			set(pct)
			if not element.Value then
				return
			end
			element.Value = color
			fire(false)
		end
		hit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				dragging = fromX
				fromX(input.Position.X)
			end
		end)
		return r
	end

	channel(32, "R", function()
		return color.R * 255
	end, function(p)
		color = Color3.new(p, color.G, color.B)
	end)
	channel(60, "G", function()
		return color.G * 255
	end, function(p)
		color = Color3.new(color.R, p, color.B)
	end)
	channel(88, "B", function()
		return color.B * 255
	end, function(p)
		color = Color3.new(color.R, color.G, p)
	end)

	hexBox = mk("TextBox", {
		Name = "Hex",
		BackgroundColor3 = THEMES[win._theme].surface,
		BackgroundTransparency = 0.2,
		Size = UDim2.new(1, -24, 0, 28),
		Position = UDim2.fromOffset(12, 120),
		Font = FONT,
		Text = "#" .. toHex(color),
		PlaceholderText = "#2F7FF6",
		TextColor3 = THEMES[win._theme].text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
	}, panel)
	corner(hexBox, 8)
	pad(hexBox, 10, 0, 10, 0)
	bind(win, hexBox, "TextColor3", "text")

	hexBox.FocusLost:Connect(function()
		local s = hexBox.Text:gsub("%s", ""):gsub("#", "")
		if #s == 6 and tonumber(s, 16) then
			element.Value = hex(s)
			fire(false)
		else
			hexBox.Text = "#" .. toHex(element.Value)
		end
	end)

	table.insert(win._conns, UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			dragging(input.Position.X)
		end
	end))
	table.insert(win._conns, UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = nil
		end
	end))

	function element:Set(value, silent)
		if typeof(value) == "Color3" then
			self.Value = value
		elseif type(value) == "string" then
			self.Value = hex(value)
		end
		color = self.Value
		fire(silent == true)
	end

	local function setOpen(v)
		element.Open = v
		panel.Visible = v
		panel.Size = UDim2.new(1, 0, 0, v and 160 or 0)
	end
	swatch.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			setOpen(not element.Open)
		end
	end)
	table.insert(win._themeHooks, function()
		panel.BackgroundColor3 = THEMES[win._theme].surface2
		for _, ch in ipairs(rows) do
			pcall(function()
				ch.Fill.BackgroundColor3 = THEMES[win._theme].accent
			end)
		end
	end)

	setterFor(win, cfg.Flag, function(v, silent)
		element:Set(v, silent)
	end)
	fire(true)
	tab._elements[#tab._elements + 1] = element
	return element
end

--------------------------------------------------------------------------------
-- Tabs
--------------------------------------------------------------------------------

local function renderTabButton(win, tab)
	local button = tab._button
	if not button or not button.Parent then
		return
	end
	button:ClearAllChildren()
	local active = win._activeTab == tab
	local theme = THEMES[win._theme]
	local textColor = active and Color3.fromRGB(255, 255, 255) or theme.sub
	button.BackgroundColor3 = theme.accent
	button.BackgroundTransparency = active and 0 or 1

	local tabH = win._tabH or 34
	local label = mk("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(tab._textW + 4, tabH),
		Position = UDim2.fromOffset(tab._iconW + 16, 0),
		Font = FONT_MED,
		Text = tab.Title,
		TextColor3 = textColor,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, button)

	if tab.Icon then
		tab._iconHolder = icon(button, tab.Icon, 14, textColor, UDim2.fromOffset(14, 0), Vector2.new(0, 0.5))
	end
	if active then
		local closeHit = mk("Frame", {
			Name = "CloseTab",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(24, tabH),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -4, 0, 0),
		}, button)
		local x = icon(closeHit, "x", 8, Color3.fromRGB(255, 255, 255), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		closeHit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				tab:Close()
			end
		end)
	end
end

local function makeTab(win, cfg)
	cfg = cfg or {}
	local theme = THEMES[win._theme]
	local tab = {
		Win = win,
		Title = tostring(cfg.Title or "Tab"),
		Icon = cfg.Icon,
		Tag = cfg.Tag,
		_items = {},
		_elements = {},
	}
	local size = TextService:GetTextSize(tab.Title, 12, FONT_MED, Vector2.new(500, 24))
	tab._textW = math.max(18, size.X + 2)
	tab._iconW = tab.Icon and 22 or 0

	local tabH = win._tabH or 34
	local button = mk("Frame", {
		Name = "Tab",
		BackgroundColor3 = theme.accent,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(24 + tab._textW + tab._iconW + 16, tabH),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		LayoutOrder = #win._tabs + 1,
	}, win._tabBar)
	corner(button, tabH / 2)
	tab._button = button
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			win:SelectTab(tab)
		end
	end)

	local page = mk("ScrollingFrame", {
		Name = "Page",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = theme.sub,
		ScrollBarImageTransparency = 0.5,
		BorderSizePixel = 0,
		Visible = false,
		ClipsDescendants = true,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.Never,
	}, win._content)
	mk("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 12) }, page)
	local body = mk("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, page)
	mk("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 2),
	}, body)
	tab._page = page
	tab.Body = body
	page._tab = tab

	function tab:CreateSection(title)
		if type(title) == "table" then
			title = title.Title or title.Name
		end
		local block = mk("Frame", {
			Name = "Section",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 34),
		}, self.Body)
		local bar = mk("Frame", {
			BackgroundColor3 = THEMES[win._theme].accent,
			Size = UDim2.fromOffset(3, 12),
			Position = UDim2.fromOffset(12, 11),
			BorderSizePixel = 0,
		}, block)
		corner(bar, 2)
		bind(win, bar, "BackgroundColor3", "accent")
		mk("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -34, 0, 34),
			Position = UDim2.fromOffset(22, 0),
			Font = FONT_BOLD,
			Text = tostring(title or "Section"):upper(),
			TextColor3 = THEMES[win._theme].sub,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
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

