--[[
	FightSchoolUI.lua  ·  FightSchoolUI 1.0
	A dark hub interface library for Roblox exploit scripts. No game code, no
	remote calls: the library only draws a window and gives callbacks.

	Usage
	-----
		local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/bubothy/fight-in-a-school-delta-ui/main/FightSchoolUI.lua"))()
		local Hub = UI:CreateWindow({
			Title = "FIAS HUB",
			Version = "v1.0.0",
			Keybind = Enum.KeyCode.RightShift,
			Unload = function() print("hub closed") end,
		})

		local combat = Hub:GetCategory("Combat")   -- the nine categories exist already
		local card = combat:CreateCard({ Title = "Aimbot", Desc = "Lock on to a target." })

		card:Toggle({
			Name = "Enable aimbot",
			Desc = "Snap the camera to the closest player.",
			Flag = "AimEnabled",
			Default = false,
			Keybind = Enum.KeyCode.Q,
			Changed = function(value) print("aimbot", value) end,
		})
		card:Slider({ Name = "Field of view", Min = 10, Max = 360, Step = 1, Default = 90, Flag = "AimFov" })
		card:Dropdown({ Name = "Target", Values = { "Nearest", "Lowest health", "Mouse" }, Default = "Nearest", Flag = "AimTarget" })
		card:Button({ Name = "Reset aim settings", Callback = function() Hub:RestoreDefaults() end })

		combat:Feature({ Name = "Auto parry", Default = false, Flag = "AutoParry" })  -- compact row

		Hub:Notify({ Title = "Loaded", Content = "FIAS HUB is ready.", Type = "success" })
		Hub:SetCategory("Combat")
		Hub:SaveConfig()            -- returns a table and writes it to disk if possible
		Hub:LoadConfig(saved)       -- apply a table
		Hub:RestoreDefaults()
		Hub:PrintConfig()           -- print and copy the config

	API
	---
		UI:CreateWindow(options) -> Hub
		UI.Config:Save() / Load(cfg) / Restore() / Print()
		Hub.flags                       -- flags[flag] = value
		Hub:GetCategory(name) / SetCategory(name) / CreateCategory(name, icon)
		Hub:CreateCard(categoryName, opts)   -- shortcut
		Hub:GetFlag(flag) / SetFlag(flag, value) / RestoreDefaults()
		Hub:SaveConfig() / LoadConfig(cfg) / PrintConfig()
		Hub:Notify(opts) / Log(text, level) / ClearConsole() / ToggleConsole(bool)
		Hub:SetVisible(bool) / IsVisible() / Minimize(bool)
		Hub:SetScale(0.7..1.5) / GetScale() / SetBlur(bool) / SetConsoleButton(bool)
		Hub:Destroy()
		Category:CreateCard(opts) / Feature(opts) / GetName() / Select()
		Card:Toggle / Slider / Dropdown / Keybind / Button / Textbox / Label /
		     Divider / Section / ColorPicker
		Every widget option accepts Flag, Default and Changed. Widgets return an
		element with :Get() and :Set(value).
		Keybind chips accept mouse buttons. Values save as tagged tables.

	Behaviour
	---------
		RightShift hides and shows the window. A round chevron at the screen edge
		brings it back. The window drags from the header, resizes from the bottom
		right grip, and remembers both. A second run destroys the first window.
		Every optional executor function (getgenv, setclipboard, writefile,
		readfile, thumbnails) is used only when it exists.
]]

local ENV = (getgenv and getgenv()) or _G
local VERSION = "1.3"

do -- Remove the previous run before it can fight with the new one.
	local ok, old = pcall(function()
		return rawget(ENV, "FightSchoolUI")
	end)
	if ok and type(old) == "table" and type(old.Destroy) == "function" then
		pcall(old.Destroy, old)
	end
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local Lighting = game:GetService("Lighting")

local LP = Players.LocalPlayer
local TOUCH = UIS.TouchEnabled == true

local Theme = {
	Base = Color3.fromRGB(18, 21, 26),
	Panel = Color3.fromRGB(26, 30, 37),
	Sunken = Color3.fromRGB(22, 26, 32),
	Raised = Color3.fromRGB(33, 38, 47),
	Hover = Color3.fromRGB(40, 46, 56),
	Accent = Color3.fromRGB(0, 113, 244),
	AccentDark = Color3.fromRGB(0, 86, 190),
	Text = Color3.fromRGB(236, 239, 243),
	Sub = Color3.fromRGB(150, 159, 170),
	Muted = Color3.fromRGB(110, 119, 131),
	White = Color3.fromRGB(255, 255, 255),
	Success = Color3.fromRGB(64, 196, 120),
	Warn = Color3.fromRGB(240, 180, 60),
	Error = Color3.fromRGB(238, 86, 86),
	Info = Color3.fromRGB(0, 113, 244),
	Font = Enum.Font.Gotham,
	FontMed = Enum.Font.GothamMedium,
	FontBold = Enum.Font.GothamBold,
}

local function warnErr(where, err)
	warn("[FightSchoolUI] " .. tostring(where) .. ": " .. tostring(err))
end

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Drawn line icons. Each entry holds lines (x1, y1, x2, y2) and circles
-- (cx, cy, radius) in a 0..1 box. No image assets, no fonts.
local ICONS = {
	logo = { l = { 0.58, 0.08, 0.28, 0.56, 0.56, 0.44, 0.3, 0.92, 0.44, 0.56, 0.72, 0.44 } },
	sword = { l = { 0.3, 0.82, 0.82, 0.24, 0.2, 0.62, 0.38, 0.8, 0.14, 0.88, 0.26, 0.76 } },
	flame = { l = { 0.5, 0.08, 0.74, 0.44, 0.74, 0.44, 0.6, 0.9, 0.6, 0.9, 0.3, 0.9, 0.3, 0.9, 0.24, 0.52, 0.24, 0.52, 0.44, 0.3, 0.44, 0.3, 0.5, 0.08 } },
	sprout = { l = { 0.5, 0.9, 0.5, 0.4, 0.5, 0.56, 0.78, 0.34, 0.5, 0.66, 0.22, 0.42, 0.18, 0.92, 0.82, 0.92 } },
	run = { l = { 0.52, 0.32, 0.44, 0.58, 0.44, 0.58, 0.24, 0.9, 0.44, 0.58, 0.7, 0.86, 0.52, 0.38, 0.26, 0.48, 0.52, 0.38, 0.68, 0.4 }, c = { 0.58, 0.18, 0.09 } },
	eye = { l = { 0.1, 0.5, 0.5, 0.26, 0.5, 0.26, 0.9, 0.5, 0.9, 0.5, 0.5, 0.74, 0.5, 0.74, 0.1, 0.5 }, c = { 0.5, 0.5, 0.11 } },
	bolt = { l = { 0.6, 0.08, 0.3, 0.56, 0.3, 0.56, 0.56, 0.56, 0.4, 0.94, 0.74, 0.42, 0.74, 0.42, 0.46, 0.42, 0.6, 0.08 } },
	user = { l = { 0.18, 0.86, 0.28, 0.62, 0.28, 0.62, 0.72, 0.62, 0.72, 0.62, 0.82, 0.86 }, c = { 0.5, 0.32, 0.15 } },
	sliders = { l = { 0.16, 0.26, 0.84, 0.26, 0.16, 0.5, 0.84, 0.5, 0.16, 0.74, 0.84, 0.74 }, c = { 0.34, 0.26, 0.09, 0.66, 0.5, 0.09, 0.46, 0.74, 0.09 } },
	gear = { l = { 0.5, 0.12, 0.5, 0.22, 0.5, 0.78, 0.5, 0.88, 0.12, 0.5, 0.22, 0.5, 0.78, 0.5, 0.88, 0.5 }, c = { 0.5, 0.5, 0.22 } },
	search = { l = { 0.62, 0.62, 0.87, 0.87 }, c = { 0.44, 0.44, 0.26 } },
	close = { l = { 0.26, 0.26, 0.74, 0.74, 0.74, 0.26, 0.26, 0.74 } },
	minimize = { l = { 0.2, 0.5, 0.8, 0.5 } },
	terminal = { l = { 0.14, 0.14, 0.86, 0.14, 0.86, 0.14, 0.86, 0.86, 0.86, 0.86, 0.14, 0.86, 0.14, 0.86, 0.14, 0.14, 0.24, 0.32, 0.42, 0.46, 0.42, 0.46, 0.24, 0.6 } },
	copy = { l = { 0.4, 0.16, 0.84, 0.16, 0.84, 0.16, 0.84, 0.6, 0.84, 0.6, 0.4, 0.6, 0.4, 0.6, 0.4, 0.16, 0.16, 0.4, 0.16, 0.4, 0.16, 0.4, 0.16, 0.84, 0.16, 0.84, 0.6, 0.84 } },
	chevron = { l = { 0.3, 0.4, 0.5, 0.6, 0.5, 0.6, 0.7, 0.4 } },
	check = { l = { 0.2, 0.54, 0.42, 0.76, 0.42, 0.76, 0.8, 0.28 } },
	refresh = { l = { 0.2, 0.4, 0.5, 0.14, 0.5, 0.14, 0.8, 0.4, 0.8, 0.4, 0.8, 0.78, 0.8, 0.78, 0.5, 0.86, 0.5, 0.86, 0.24, 0.72 } },
	plus = { l = { 0.5, 0.22, 0.5, 0.78, 0.22, 0.5, 0.78, 0.5 } },
	trash = { l = { 0.24, 0.28, 0.76, 0.28, 0.32, 0.28, 0.36, 0.86, 0.36, 0.86, 0.64, 0.86, 0.64, 0.86, 0.68, 0.28, 0.4, 0.16, 0.6, 0.16 } },
		resize = { l = { 0.7, 0.3, 0.3, 0.7, 0.86, 0.46, 0.46, 0.86, 0.96, 0.64, 0.64, 0.96 } },
}

local Icons = {}

function Icons.draw(parent, name, size, color)
	local holder = Instance.new("Frame")
	holder.Name = "Icon_" .. tostring(name)
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Size = UDim2.fromOffset(size, size)
	holder.ZIndex = parent.ZIndex + 1
	holder.Parent = parent

	local data = ICONS[name]
	if not data then
		local letter = Instance.new("TextLabel")
		letter.BackgroundTransparency = 1
		letter.Size = UDim2.fromScale(1, 1)
		letter.Text = string.upper(string.sub(tostring(name), 1, 1))
		letter.TextColor3 = color
		letter.TextSize = math.max(9, size * 0.6)
		letter.Font = Theme.FontBold
		letter.Parent = holder
		return holder
	end

	local thickness = math.max(1.4, size * 0.1)
	local lines = data.l or {}
	for i = 1, #lines - 3, 4 do
		local x1, y1, x2, y2 = lines[i], lines[i + 1], lines[i + 2], lines[i + 3]
		local dx, dy = (x2 - x1) * size, (y2 - y1) * size
		local length = math.sqrt(dx * dx + dy * dy)
		local seg = Instance.new("Frame")
		seg.AnchorPoint = Vector2.new(0.5, 0.5)
		seg.Position = UDim2.fromOffset(((x1 + x2) / 2) * size, ((y1 + y2) / 2) * size)
		seg.Size = UDim2.fromOffset(length + thickness, thickness)
		seg.Rotation = math.deg(math.atan(dy, dx))
		seg.BackgroundColor3 = color
		seg.BorderSizePixel = 0
		seg.ZIndex = holder.ZIndex
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = seg
		seg.Parent = holder
	end

	local circles = data.c or {}
	for i = 1, #circles - 2, 3 do
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(circles[i], circles[i + 1])
		dot.Size = UDim2.fromOffset(circles[i + 2] * 2 * size, circles[i + 2] * 2 * size)
		dot.BackgroundTransparency = 1
		dot.BorderSizePixel = 0
		dot.ZIndex = holder.ZIndex
		local ring = Instance.new("UIStroke")
		ring.Color = color
		ring.Thickness = thickness
		ring.Parent = dot
		dot.Parent = holder
	end
	return holder
end

local Util = {}

function Util.new(class, props, parent)
	local inst = Instance.new(class)
	if props then
		for key, value in pairs(props) do
			if key ~= "Parent" then
				pcall(function()
					inst[key] = value
				end)
			end
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function Util.corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

function Util.stroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.White
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0.9
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function Util.padding(parent, x, y)
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, x)
	p.PaddingRight = UDim.new(0, x)
	p.PaddingTop = UDim.new(0, y)
	p.PaddingBottom = UDim.new(0, y)
	p.Parent = parent
	return p
end

function Util.clamp(value, lo, hi)
	if value < lo then
		return lo
	elseif value > hi then
		return hi
	end
	return value
end

function Util.round(value)
	return math.floor(value + 0.5)
end

function Util.lerp(a, b, t)
	return a + (b - a) * t
end

function Util.measure(text, size, bold)
	text = tostring(text == nil and "" or text)
	local ok, result = pcall(function()
		return TextService:GetTextSize(text, size, bold and Theme.FontBold or Theme.Font, Vector2.new(4096, 4096))
	end)
	if ok and type(result) == "table" and type(result.X) == "number" then
		return result.X
	end
	return #text * size * 0.55
end

function Util.tween(obj, props, time, style, direction)
	if not obj then
		return
	end
	local ok = pcall(function()
		local info = TweenInfo.new(time or 0.18, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
		local tween = TweenService:Create(obj, info, props)
		tween:Play()
	end)
	if not ok then
		for key, value in pairs(props) do
			pcall(function()
				obj[key] = value
			end)
		end
	end
end

function Util.mousePosition(input)
	if input and input.Position then
		return Vector2.new(input.Position.X, input.Position.Y)
	end
	local ok, pos = pcall(function()
		return UIS:GetMouseLocation()
	end)
	if ok and type(pos) == "table" then
		return Vector2.new(pos.X, pos.Y)
	end
	return Vector2.new(0, 0)
end

function Util.inRect(rect, x, y)
	return rect and x >= rect.x and x <= rect.x + rect.w and y >= rect.y and y <= rect.y + rect.h
end

function Util.hex(color)
	return string.format("#%02X%02X%02X", Util.round(color.R * 255), Util.round(color.G * 255), Util.round(color.B * 255))
end

function Util.hsv(h, s, v)
	h = (h % 1) * 6
	local i = math.floor(h)
	local f = h - i
	local p = v * (1 - s)
	local q = v * (1 - s * f)
	local t = v * (1 - s * (1 - f))
	local r, g, b
	if i == 0 then
		r, g, b = v, t, p
	elseif i == 1 then
		r, g, b = q, v, p
	elseif i == 2 then
		r, g, b = p, v, t
	elseif i == 3 then
		r, g, b = p, q, v
	elseif i == 4 then
		r, g, b = t, p, v
	else
		r, g, b = v, p, q
	end
	return Color3.fromRGB(Util.round(r * 255), Util.round(g * 255), Util.round(b * 255))
end

function Util.toHSV(color)
	local r, g, b = color.R, color.G, color.B
	local max = math.max(r, g, b)
	local min = math.min(r, g, b)
	local d = max - min
	local h, s = 0, 0
	if max > 0 then
		s = d / max
	end
	if d > 0 then
		if max == r then
			h = ((g - b) / d) % 6
		elseif max == g then
			h = (b - r) / d + 2
		else
			h = (r - g) / d + 4
		end
		h = h / 6
	end
	return h, s, max
end

function Util.ripple(parent, color)
	local size = 0
	pcall(function()
		size = parent.AbsoluteSize.X
	end)
	if size <= 0 then
		size = 120
	end
	local dot = Instance.new("Frame")
	dot.Name = "Ripple"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(4, 4)
	dot.BackgroundColor3 = color or Theme.Accent
	dot.BackgroundTransparency = 0.55
	dot.BorderSizePixel = 0
	dot.ZIndex = parent.ZIndex + 4
	dot.Parent = parent
	Util.corner(dot, 999)
	Util.tween(dot, { Size = UDim2.fromOffset(size * 2.2, size * 2.2), BackgroundTransparency = 1 }, 0.45)
	task.delay(0.5, function()
		if dot and dot.Parent then
			dot:Destroy()
		end
	end)
end

function Util.setter(el, fn)
	return function(a, b, c)
		if a == el then
			return fn(b, c)
		end
		return fn(a, b)
	end
end

function Util.copy(value)
	local kind = type(value)
	if typeof then
		local ok, name = pcall(typeof, value)
		if ok then
			kind = name
		end
	end
	if kind == "Color3" then
		return Color3.new(value.R, value.G, value.B)
	end
	if kind ~= "table" then
		return value
	end
	local copy = {}
	for key, item in pairs(value) do
		copy[key] = Util.copy(item)
	end
	return copy
end

function Icons.paint(holder, color)
	local ok, list = pcall(function()
		return holder:GetDescendants()
	end)
	if not ok or not list then
		return
	end
	for _, item in ipairs(list) do
		if item:IsA("Frame") then
			local transparency = item.BackgroundTransparency
			if transparency == nil then
				transparency = 0
			end
			if transparency < 1 then
				item.BackgroundColor3 = color
			end
			local stroke = item:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Color = color
			end
		elseif item:IsA("TextLabel") then
			item.TextColor3 = color
		end
	end
end

function Util.titleLabel(parent, props)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.RichText = false
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Font = Theme.Font
	label.TextColor3 = Theme.Text
	for key, value in pairs(props or {}) do
		pcall(function()
			label[key] = value
		end)
	end
	label.Parent = parent
	return label
end
-- ==========================================================================
-- Layout numbers. Every block is measured in design pixels here, so the same
-- code draws the window at every screen size.
-- ==========================================================================

local Metrics = {
	HEADER = 52,
	STATUS = 34,
	SIDEBAR = 170,
	CHIPS = 58,
	PAD = 12,
	GAP = 12,
	DESKTOP_W = 700,
	DESKTOP_H = 460,
	PHONE_W = 340,
	PHONE_H = 600,
	MIN_W = 560,
	MIN_H = 380,
	MAX_W = 980,
	MAX_H = 660,
	PHONE_MIN_W = 300,
	PHONE_MIN_H = 440,
	PHONE_MAX_W = 430,
	PHONE_MAX_H = 660,
}

function Metrics.rect(name, x, y, w, h)
	return { name = name, x = x, y = y, w = w, h = h }
end

function Metrics.viewport()
	local ok, vp = pcall(function()
		return workspace.CurrentCamera.ViewportSize
	end)
	if ok and type(vp) == "table" and vp.X > 0 and vp.Y > 0 then
		return Vector2.new(vp.X, vp.Y)
	end
	return Vector2.new(1280, 720)
end

function Metrics.isPhone(vp)
	if vp.X < 600 then
		return true
	end
	local touch = false
	pcall(function()
		touch = UIS.TouchEnabled == true and UIS.KeyboardEnabled ~= true
	end)
	return touch
end

function Metrics.scaleFor(vp, phone, mul)
	local scale
	if phone then
		scale = vp.X / 700 * 0.92
	else
		scale = math.min(vp.X / 700, vp.Y / 460)
	end
	return Util.clamp(scale, 0.62, 1.35) * (mul or 1)
end

function Metrics.geometry(dw, dh, vp, mul)
	local phone = Metrics.isPhone(vp)
	local scale = Metrics.scaleFor(vp, phone, mul)
	local fitW = vp.X / math.max(scale, 0.01)
	local fitH = vp.Y / math.max(scale, 0.01)
	if phone then
		dw = math.max(300, math.min(fitW * 0.96, 700))
		dh = math.max(300, math.min(fitH * (vp.Y < 500 and 0.94 or 0.62), 460))
	else
		dw = Util.clamp(fitW * 0.96, Metrics.MIN_W, Metrics.MAX_W)
		dh = Util.clamp(fitH * 0.95, Metrics.MIN_H, Metrics.MAX_H)
	end
	local blocks = {}
	blocks.header = Metrics.rect("Header", 0, 0, dw, Metrics.HEADER)
	if phone then
		blocks.chips = Metrics.rect("CategoryChips", 0, Metrics.HEADER, dw, Metrics.CHIPS)
		blocks.content = Metrics.rect("Content", 0, Metrics.HEADER + Metrics.CHIPS, dw, math.max(dh - Metrics.HEADER - Metrics.CHIPS - Metrics.STATUS, 120))
	else
		blocks.sidebar = Metrics.rect("Sidebar", 0, Metrics.HEADER, Metrics.SIDEBAR, dh - Metrics.HEADER - Metrics.STATUS)
		blocks.content = Metrics.rect("Content", Metrics.SIDEBAR, Metrics.HEADER, math.max(dw - Metrics.SIDEBAR, 120), math.max(dh - Metrics.HEADER - Metrics.STATUS, 120))
	end
	blocks.status = Metrics.rect("StatusBar", 0, dh - Metrics.STATUS, dw, Metrics.STATUS)
	return {
		phone = phone,
		dw = dw,
		dh = dh,
		scale = scale,
		blocks = blocks,
	}
end

function Metrics.intersect(a, b)
	local x = math.max(a.x, b.x)
	local y = math.max(a.y, b.y)
	local x2 = math.min(a.x + a.w, b.x + b.w)
	local y2 = math.min(a.y + a.h, b.y + b.h)
	if x2 - x <= 0.5 or y2 - y <= 0.5 then
		return nil
	end
	return Metrics.rect(a.name .. "+" .. b.name, x, y, x2 - x, y2 - y)
end

local function rectLabel(rect)
	return string.format("%s (%d,%d %dx%d)", rect.name, Util.round(rect.x), Util.round(rect.y), Util.round(rect.w), Util.round(rect.h))
end

-- ==========================================================================
-- Window
-- ==========================================================================

local Window = {}
Window.__index = Window

function Window:_init(opts)
	opts = opts or {}
	self.Title = tostring(opts.Title or "FIAS HUB")
	self.Version = tostring(opts.Version or ("v" .. VERSION))
	self._unload = opts.Unload
	self._toggleKey = opts.Keybind or Enum.KeyCode.RightShift
	self._guiName = tostring(opts.GuiName or "FightSchoolUI")
	self._configFolder = tostring(opts.ConfigFolder or "FightSchoolUI")
	self._playerName = opts.PlayerName
	self._displayOrder = tonumber(opts.DisplayOrder) or 999

	self.flags = {}
	self._widgets = {}
	self._categories = {}
	self._categoryByName = {}
	self._conns = {}
	self._dead = false
	self._visible = true
	self._minimized = false
	self._consoleOpen = false
	self._search = ""
	self._logLines = {}
	self._toasts = {}
	self._searchPage = nil
	self._searchEntries = nil

	self._dw = Metrics.DESKTOP_W
	self._dh = Metrics.DESKTOP_H
	self._ox = 0
	self._oy = 0
	self._scale = 1
	self._phone = false
	self._scaleMul = 1
	self._blurEnabled = true

	self:_loadLayout()
	self:_buildGui()
	self:_createDefaultCategories()
	self:_selectCategory("Combat", true)
	self:_applyLayout()
	self:_bindLayoutSignals()
	self:_startLoops()
	self:_bindGlobalKeys()
end

function Window:_freshGui(name)
	local parent = nil
	local ok, hui = pcall(function()
		if gethui then
			return gethui()
		end
		return nil
	end)
	if ok and hui then
		parent = hui
	else
		local ok2, cg = pcall(function()
			return game:GetService("CoreGui")
		end)
		if ok2 and cg then
			parent = cg
		end
	end
	if not parent and LP then
		local ok3, pg = pcall(function()
			return LP:WaitForChild("PlayerGui")
		end)
		if ok3 then
			parent = pg
		end
	end
	if not parent then
		parent = game:GetService("Players")
	end

	local ok4, existing = pcall(function()
		return parent:FindFirstChild(name)
	end)
	if ok4 and existing then
		pcall(function()
			existing:Destroy()
		end)
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = self._displayOrder
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent
	return gui
end

function Window:_buildGui()
	self.gui = self:_freshGui(self._guiName)
	self.root = Util.new("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
	}, self.gui)

	-- Blur behind the game screen. One effect, removed on destroy.
	local okBlur, blur = pcall(function()
		for _, child in ipairs(Lighting:GetChildren()) do
			if child.Name == "FIAS_HUB_Blur" then
				child:Destroy()
			end
		end
		local b = Instance.new("BlurEffect")
		b.Name = "FIAS_HUB_Blur"
		b.Size = 14
		b.Parent = Lighting
		return b
	end)
	self.blur = okBlur and blur or nil

	self.shadow = Util.new("Frame", {
		Name = "DropShadow",
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(self._dw + 24, self._dh + 24),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 1,
	}, self.root)
	Util.corner(self.shadow, 18)

	self.win = Util.new("Frame", {
		Name = "Window",
		BackgroundColor3 = Theme.Base,
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(self._dw, self._dh),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 2,
	}, self.root)
	Util.corner(self.win, 12)
	Util.stroke(self.win, Theme.Line, 1, 0.9)

	self._scaleObj = Util.new("UIScale", {
		Scale = 1,
	}, self.win)

	self.header = Util.new("Frame", {
		Name = "Header",
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, Metrics.HEADER),
		ZIndex = 10,
	}, self.win)
	Util.corner(self.header, 12)
	self.headerLine = Util.new("Frame", {
		Name = "HeaderRule",
		BackgroundColor3 = Theme.Line,
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 11,
	}, self.header)

	self:_buildHeader()
	self:_buildSidebar()
	self:_buildStatus()
	self:_buildConsole()
	self:_buildContent()
	self:_buildToasts()
end

function Window:_buildHeader()
	local logo = Util.new("Frame", {
		Name = "Logo",
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(14, 12),
		Size = UDim2.fromOffset(28, 28),
		ZIndex = 12,
	}, self.header)
	Util.corner(logo, 8)
	local gradient = Util.new("UIGradient", {
		Color = ColorSequence.new(Theme.Accent, Theme.AccentDark),
		Rotation = 45,
	}, logo)
	self._logoGradient = gradient
	Icons.draw(logo, "logo", 16, Theme.White).Position = UDim2.fromOffset(6, 6)

	self.titleLabel = Util.titleLabel(self.header, {
		Name = "Title",
		Text = self.Title,
		Font = Theme.FontBold,
		TextSize = 15,
		Position = UDim2.fromOffset(50, 10),
		Size = UDim2.fromOffset(180, 18),
		ZIndex = 12,
	})
	self.versionLabel = Util.titleLabel(self.header, {
		Name = "Version",
		Text = self.Version,
		TextSize = 10,
		TextColor3 = Theme.Sub,
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 0.4,
		Position = UDim2.fromOffset(50 + Util.measure(self.Title, 15, true) + 8, 13),
		Size = UDim2.fromOffset(Util.measure(self.Version, 10) + 12, 15),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 12,
	})
	Util.corner(self.versionLabel, 4)

	-- Search box
	self.searchBox = Util.new("Frame", {
		Name = "SearchBox",
		BackgroundColor3 = Theme.Sunken,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(245, 10),
		Size = UDim2.fromOffset(210, 32),
		ZIndex = 12,
	}, self.header)
	Util.corner(self.searchBox, 8)
	Util.stroke(self.searchBox, Theme.Line, 1, 0.92)
	Icons.draw(self.searchBox, "search", 13, Theme.Muted).Position = UDim2.fromOffset(10, 9)
	self.searchInput = Util.new("TextBox", {
		Name = "SearchInput",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(30, 0),
		Size = UDim2.new(1, -38, 1, 0),
		Font = Theme.Font,
		TextSize = 12,
		TextColor3 = Theme.Text,
		PlaceholderText = "Search features...",
		PlaceholderColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		ClearTextOnFocus = false,
		ZIndex = 13,
	}, self.searchBox)
	self.searchInput:GetPropertyChangedSignal("Text"):Connect(function()
		if self._dead then
			return
		end
		self._search = tostring(self.searchInput.Text or "")
		self:_applySearch()
	end)

	self.minButton = self:_headerButton("Minimize", "minimize", 0)
	self.closeButton = self:_headerButton("Close", "close", 0)

	-- Ripple on the header buttons.
	for _, btn in ipairs({ self.minButton, self.closeButton }) do
		btn.MouseButton1Click:Connect(function()
			Util.ripple(btn, btn == self.closeButton and Theme.Error or Theme.White)
		end)
	end

	self.minButton.MouseButton1Click:Connect(function()
		if not self._dead then
			self:Minimize(not self._minimized)
		end
	end)
	self.closeButton.MouseButton1Click:Connect(function()
		if not self._dead then
			self:_confirmUnload()
		end
	end)

	self:_makeDraggable(self.header)

	-- Avatar lives in the header so it never floats over the content area.
	self.avatar = Util.new("ImageLabel", {
		Name = "Avatar",
		BackgroundColor3 = Theme.Raised,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -84, 0, 12),
		Size = UDim2.fromOffset(28, 28),
		Image = "",
		ZIndex = 12,
	}, self.header)
	Util.corner(self.avatar, 14)
	Util.stroke(self.avatar, Theme.Accent, 1, 0.55)
	self.avatarLetter = Util.titleLabel(self.avatar, {
		Name = "AvatarLetter",
		Text = "?",
		Font = Theme.FontBold,
		TextSize = 12,
		TextColor3 = Theme.Text,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 13,
	})
end

function Window:_headerButton(name, iconName, _unused)
	local btn = Util.new("TextButton", {
		Name = name,
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -48, 0, 13),
		Size = UDim2.fromOffset(26, 26),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 12,
	}, self.header)
	Util.corner(btn, 6)
	Icons.draw(btn, iconName, 14, Theme.Sub).Position = UDim2.fromOffset(6, 6)
	btn.MouseEnter:Connect(function()
		if self._dead then
			return
		end
		Util.tween(btn, { BackgroundTransparency = 0.85 }, 0.12)
	end)
	btn.MouseLeave:Connect(function()
		if self._dead then
			return
		end
		Util.tween(btn, { BackgroundTransparency = 1 }, 0.12)
	end)
	return btn
end

function Window:_buildSidebar()
	self.sidebar = Util.new("Frame", {
		Name = "Sidebar",
		BackgroundColor3 = Color3.fromRGB(22, 26, 33),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, Metrics.HEADER),
		Size = UDim2.new(0, Metrics.SIDEBAR, 0, self._dh - Metrics.HEADER - Metrics.STATUS),
		ZIndex = 6,
	}, self.win)

	self.playerLabel = Util.titleLabel(self.sidebar, {
		Name = "PlayerName",
		Text = self._playerName or (LP and LP.DisplayName) or (LP and LP.Name) or "Player",
		Font = Theme.FontBold,
		TextSize = 12,
		Position = UDim2.fromOffset(14, 14),
		Size = UDim2.new(1, -28, 0, 16),
		ZIndex = 7,
	})
	self.playerSub = Util.titleLabel(self.sidebar, {
		Name = "PlayerSub",
		Text = "Fight In A School",
		TextSize = 10,
		TextColor3 = Theme.Muted,
		Position = UDim2.fromOffset(14, 31),
		Size = UDim2.new(1, -28, 0, 14),
		ZIndex = 7,
	})

	Util.new("Frame", {
		Name = "SidebarRule",
		BackgroundColor3 = Theme.Line,
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 66),
		Size = UDim2.new(1, -24, 0, 1),
		ZIndex = 7,
	}, self.sidebar)

	self.categoryList = Util.new("ScrollingFrame", {
		Name = "CategoryList",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 76),
		Size = UDim2.new(1, 0, 1, -84),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Sub,
		ScrollBarImageTransparency = 0.6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 7,
	}, self.sidebar)

	self.chipList = Util.new("ScrollingFrame", {
		Name = "CategoryChips",
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, Metrics.HEADER),
		Size = UDim2.new(1, 0, 0, Metrics.CHIPS),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ZIndex = 8,
	}, self.win)
	self.chipList.Visible = false

	self:_loadAvatar()
end

function Window:_loadAvatar()
	local letter = "?"
	local name = self._playerName or (LP and LP.DisplayName) or (LP and LP.Name) or "?"
	letter = string.upper(string.sub(name, 1, 1))
	if self.avatarLetter then
		self.avatarLetter.Text = letter
	end
	if not LP then
		return
	end
	local ok, image = pcall(function()
		return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
	end)
	if ok and type(image) == "string" and image ~= "" then
		self.avatar.Image = image
		self.avatarLetter.Visible = false
		local preloadOk = pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({ self.avatar })
		end)
		if not preloadOk then
			self.avatar.Image = ""
			self.avatarLetter.Visible = true
		end
	else
		self.avatar.Image = ""
		self.avatarLetter.Visible = true
	end
end

function Window:_buildStatus()
	self.status = Util.new("Frame", {
		Name = "StatusBar",
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -Metrics.STATUS),
		Size = UDim2.new(1, 0, 0, Metrics.STATUS),
		ZIndex = 20,
	}, self.win)
	Util.new("Frame", {
		Name = "StatusRule",
		BackgroundColor3 = Theme.Line,
		BackgroundTransparency = 0.94,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 21,
	}, self.status)

	local executor = "Executor"
	local okExec, name = pcall(function()
		if getexecutor then
			return getexecutor()
		end
		return nil
	end)
	if okExec and type(name) == "string" and name ~= "" then
		executor = name
	end

	self.executorLabel = Util.titleLabel(self.status, {
		Name = "Executor",
		Text = executor,
		TextSize = 11,
		TextColor3 = Theme.Sub,
		Position = UDim2.fromOffset(12, 10),
		Size = UDim2.fromOffset(150, 14),
		ZIndex = 21,
	})

	self.fpsLabel = Util.titleLabel(self.status, {
		Name = "FPS",
		Text = "FPS 60",
		TextSize = 11,
		TextColor3 = Theme.Sub,
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.fromOffset(54, 14),
		Position = UDim2.new(1, -254, 0.5, -7),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 21,
	})
	self.pingLabel = Util.titleLabel(self.status, {
		Name = "Ping",
		Text = "Ping 0",
		TextSize = 11,
		TextColor3 = Theme.Sub,
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.fromOffset(58, 14),
		Position = UDim2.new(1, -188, 0.5, -7),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 21,
	})
	self.playersLabel = Util.titleLabel(self.status, {
		Name = "Players",
		Text = "Players 1",
		TextSize = 11,
		TextColor3 = Theme.Sub,
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.fromOffset(72, 14),
		Position = UDim2.new(1, -110, 0.5, -7),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 21,
	})

	self.consoleButton = Util.new("TextButton", {
		Name = "ConsoleButton",
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -30, 0.5, -11),
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(74, 22),
		Text = "Console",
		TextColor3 = Theme.Text,
		TextSize = 11,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 21,
	}, self.status)
	Util.corner(self.consoleButton, 6)
	self.consoleButton.MouseEnter:Connect(function()
		if not self._dead then
			Util.tween(self.consoleButton, { BackgroundTransparency = 0.05 }, 0.12)
		end
	end)
	self.consoleButton.MouseLeave:Connect(function()
		if not self._dead then
			Util.tween(self.consoleButton, { BackgroundTransparency = 0.25 }, 0.12)
		end
	end)
	self.consoleButton.MouseButton1Click:Connect(function()
		if not self._dead then
			self:ToggleConsole(not self._consoleOpen)
		end
	end)

	self._statusRects = {
		Metrics.rect("StatusExecutor", 12, 0, 150, Metrics.STATUS),
		Metrics.rect("StatusFPS", self._dw - 308, 0, 54, Metrics.STATUS),
		Metrics.rect("StatusPing", self._dw - 246, 0, 58, Metrics.STATUS),
		Metrics.rect("StatusPlayers", self._dw - 182, 0, 72, Metrics.STATUS),
		Metrics.rect("StatusConsole", self._dw - 104, 0, 74, Metrics.STATUS),
	}
end

function Window:_buildConsole()
	self.console = Util.new("Frame", {
		Name = "ConsolePanel",
		BackgroundColor3 = Theme.Base,
		BackgroundTransparency = 0.02,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(10, 1000),
		Size = UDim2.fromOffset(self._dw - 20, 164),
		Visible = false,
		ZIndex = 40,
	}, self.win)
	Util.corner(self.console, 10)
	Util.stroke(self.console, Theme.Line, 1, 0.88)

	Util.titleLabel(self.console, {
		Name = "ConsoleTitle",
		Text = "Console",
		Font = Theme.FontBold,
		TextSize = 12,
		Position = UDim2.fromOffset(12, 9),
		Size = UDim2.fromOffset(120, 16),
		ZIndex = 41,
	})

	self.clearButton = Util.new("TextButton", {
		Name = "Clear",
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -72, 0, 8),
		Size = UDim2.fromOffset(48, 18),
		Text = "Clear",
		TextColor3 = Theme.Sub,
		TextSize = 10,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 42,
	}, self.console)
	Util.corner(self.clearButton, 5)
	self.clearButton.MouseButton1Click:Connect(function()
		if not self._dead then
			self:ClearConsole()
		end
	end)

	local close = Util.new("TextButton", {
		Name = "ConsoleClose",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -22, 0, 6),
		Size = UDim2.fromOffset(16, 16),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 42,
	}, self.console)
	Icons.draw(close, "close", 10, Theme.Sub).Position = UDim2.fromOffset(3, 3)
	close.MouseButton1Click:Connect(function()
		if not self._dead then
			self:ToggleConsole(false)
		end
	end)

	self.consoleList = Util.new("ScrollingFrame", {
		Name = "ConsoleLines",
		BackgroundColor3 = Theme.Sunken,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(10, 32),
		Size = UDim2.new(1, -20, 1, -42),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Sub,
		ScrollBarImageTransparency = 0.5,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 41,
	}, self.console)
	Util.corner(self.consoleList, 6)
end

function Window:_buildToasts()
	self.toastHost = Util.new("Frame", {
		Name = "Toasts",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, -(Metrics.STATUS + 12)),
		Size = UDim2.fromOffset(250, 1),
		ZIndex = 50,
	}, self.win)

	self.chevronGui = self:_freshGui(self._guiName .. "Restore")
	self.restoreButton = Util.new("TextButton", {
		Name = "Restore",
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(40, 40),
		Text = "",
		AutoButtonColor = false,
		Visible = false,
		ZIndex = 2,
	}, self.chevronGui)
	Util.corner(self.restoreButton, 20)
	Util.stroke(self.restoreButton, Theme.White, 1, 0.75)
	local icon = Icons.draw(self.restoreButton, "chevron", 18, Theme.White)
	icon.Position = UDim2.fromOffset(11, 11)
	icon.Rotation = 90
	self.restoreButton.MouseButton1Click:Connect(function()
		if not self._dead then
			self:SetVisible(true)
			self:Notify({ Title = "FIAS HUB", Content = "Window restored.", Type = "info" })
		end
	end)
end

-- ==========================================================================
-- Layout, dragging and resizing
-- ==========================================================================

function Window:_applyLayout()
	if self._dead or not self.win or self._layingOut then
		return
	end
	self._layingOut = true
	local vp = Metrics.viewport()
	local phone = Metrics.isPhone(vp)
	self._phone = phone
	local geom = Metrics.geometry(self._dw, self._dh, vp, self._scaleMul or 1)
	self._dw, self._dh = geom.dw, geom.dh
	local viewScale = geom.scale
	local fitX = (vp.X - 16) / math.max(self._dw, 1)
	local fitY = (vp.Y - 16) / math.max(self._dh, 1)
	viewScale = math.min(viewScale, fitX, fitY)
	self._scale = viewScale
	self._vp = vp
	self._geom = geom
	local b = geom.blocks

	self._scaleObj.Scale = viewScale
	self.win.ClipsDescendants = not phone
	self.win.Size = UDim2.fromOffset(self._dw, self._minimized and Metrics.HEADER or self._dh)
	self.shadow.Size = UDim2.fromOffset(self._dw + 24, (self._minimized and Metrics.HEADER or self._dh) + 24)
	self.win.AnchorPoint = phone and Vector2.new(0.5, 1) or Vector2.new(0.5, 0.5)
	self:_applyPosition()

	self.header.Size = UDim2.new(1, 0, 0, Metrics.HEADER)
	self.header.Visible = true
	self.status.Visible = not self._minimized
	self.sidebar.Visible = (not geom.phone) and (not self._minimized)
	self.chipList.Visible = geom.phone and (not self._minimized)
	self.console.Visible = self._consoleOpen and (not self._minimized)

	self.status.Position = UDim2.new(0, 0, 1, -Metrics.STATUS)
	if geom.phone then
		self.chipList.Position = UDim2.fromOffset(0, Metrics.HEADER)
		self.chipList.Size = UDim2.new(1, 0, 0, Metrics.CHIPS)
		self.content.Position = UDim2.fromOffset(b.content.x, b.content.y)
		self.content.Size = UDim2.fromOffset(b.content.w, b.content.h)
	else
		self.sidebar.Size = UDim2.new(0, Metrics.SIDEBAR, 0, b.sidebar.h)
		self.content.Position = UDim2.fromOffset(b.content.x, b.content.y)
		self.content.Size = UDim2.fromOffset(b.content.w, b.content.h)
	end

	self:_layoutHeader()
	self:_layoutStatus(vp)
	self:_layoutConsole()
	self:_stackActivePage()
	self:_layoutChips()
	self.content.Visible = true
	self:_styleText()

	if self._search ~= "" then
		self:_applySearch()
	end
	self._layingOut = false
end

function Window:_styleText()
	if not self.gui then
		return
	end
	local scale = math.max(self._scale or 1, 0.01)
	local floorSize = self._phone and (12 / scale) or 0
	local ok, list = pcall(function()
		return self.gui:GetDescendants()
	end)
	if not ok or not list then
		return
	end
	for _, item in ipairs(list) do
		local isText = false
		pcall(function()
			isText = item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox")
		end)
		if isText then
			local base = nil
			pcall(function()
				base = item:GetAttribute("FIAS_BaseTextSize")
			end)
			if not base then
				base = item.TextSize
				pcall(function()
					item:SetAttribute("FIAS_BaseTextSize", base)
				end)
			end
			if type(base) == "number" then
				pcall(function()
					item.TextSize = math.max(base, floorSize)
				end)
			end
		end
	end
end

function Window:_bindLayoutSignals()
	pcall(function()
		local camera = workspace.CurrentCamera
		if camera then
			self._vpConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				if not self._dead then
					self:_applyLayout()
				end
			end)
		end
		local gui = self.gui
		if gui then
			self._absConn = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				if not self._dead then
					self:_applyLayout()
				end
			end)
		end
	end)
	task.defer(function()
		if not self._dead then
			self:_applyLayout()
			task.delay(0.5, function()
				if not self._dead then
					self:_applyLayout()
				end
			end)
		end
	end)
end

function Window:_layoutHeader()
	local dw = self._dw
	local searchW = self._phone and 130 or 210
	local searchX = self._phone and 118 or (dw - searchW) / 2
	self.searchBox.Position = UDim2.fromOffset(searchX, 10)
	self.searchBox.Size = UDim2.fromOffset(searchW, 32)
	self.searchInput.PlaceholderText = self._phone and "Search..." or "Search features..."
	self.versionLabel.Visible = not self._phone
	if self._phone then
		self.titleLabel.TextSize = 14
		self.titleLabel.Size = UDim2.fromOffset(80, 18)
		self.titleLabel.Position = UDim2.fromOffset(48, 11)
	end
	self.minButton.Position = UDim2.new(1, -48, 0, 13)
	self.closeButton.Position = UDim2.new(1, -14, 0, 13)
end

function Window:_statusRectsFor(dw, phone)
	local consoleX = dw - 104
	if phone then
		return {
			Metrics.rect("StatusFPS", dw - 278, 0, 44, Metrics.STATUS),
			Metrics.rect("StatusPing", dw - 230, 0, 52, Metrics.STATUS),
			Metrics.rect("StatusPlayers", dw - 174, 0, 66, Metrics.STATUS),
			Metrics.rect("StatusConsole", consoleX, 0, 74, Metrics.STATUS),
		}
	end
	return {
		Metrics.rect("StatusExecutor", 12, 0, 150, Metrics.STATUS),
		Metrics.rect("StatusFPS", dw - 308, 0, 54, Metrics.STATUS),
		Metrics.rect("StatusPing", dw - 246, 0, 58, Metrics.STATUS),
		Metrics.rect("StatusPlayers", dw - 182, 0, 72, Metrics.STATUS),
		Metrics.rect("StatusConsole", consoleX, 0, 74, Metrics.STATUS),
	}
end

function Window:_layoutStatus(vp)
	local dw = self._dw
	self.consoleButton.Position = UDim2.new(1, -30, 0.5, -11)
	self.consoleButton.Size = UDim2.fromOffset(74, 22)
	self.executorLabel.Visible = not self._phone
	if self._phone then
		self.fpsLabel.AnchorPoint = Vector2.new(1, 0.5)
		self.pingLabel.AnchorPoint = Vector2.new(1, 0.5)
		self.playersLabel.AnchorPoint = Vector2.new(1, 0.5)
		self.fpsLabel.Position = UDim2.new(1, -234, 0.5, -7)
		self.pingLabel.Position = UDim2.new(1, -178, 0.5, -7)
		self.playersLabel.Position = UDim2.new(1, -108, 0.5, -7)
	else
		self.fpsLabel.Position = UDim2.new(1, -254, 0.5, -7)
		self.pingLabel.Position = UDim2.new(1, -188, 0.5, -7)
		self.playersLabel.Position = UDim2.new(1, -110, 0.5, -7)
	end
	self._statusRects = self:_statusRectsFor(dw, self._phone)
end

function Window:_layoutConsole()
	if not self.console then
		return
	end
	local w = self._dw - 20
	local h = 164
	self.console.Size = UDim2.fromOffset(w, h)
	self.console.Position = UDim2.fromOffset(10, self._dh - Metrics.STATUS - h - 10)
	self.console.Visible = self._consoleOpen and not self._minimized
end

function Window:_layoutChips()
	if not self._phone then
		return
	end
	local x = 12
	for _, cat in ipairs(self._categories) do
		local chip = cat._chip
		if chip then
			chip.Position = UDim2.fromOffset(x, 7)
			chip.Size = UDim2.fromOffset(cat._chipWidth or 96, 44)
			x = x + (cat._chipWidth or 96) + 8
		end
	end
	self.chipList.CanvasSize = UDim2.fromOffset(x + 8, 0)
end

function Window:_layoutSidebar()
	local y = 0
	for _, cat in ipairs(self._categories) do
		local btn = cat._button
		if btn then
			btn.Position = UDim2.fromOffset(10, y)
			btn.Size = UDim2.fromOffset(Metrics.SIDEBAR - 20, 28)
			y = y + 32
		end
	end
	self.categoryList.CanvasSize = UDim2.fromOffset(0, y + 4)
end

function Window:_applyPosition(animate)
	if not self.win then
		return
	end
	if self._phone then
		self.win.Position = UDim2.new(0.5, 0, 1, -6)
		self.shadow.Position = self.win.Position
		return
	end
	local vp = self._vp or Metrics.viewport()
	local s = self._scale
	local maxX = math.max(0, vp.X / s / 2 - 60)
	local maxY = math.max(0, vp.Y / s / 2 - 40)
	self._ox = Util.clamp(self._ox, -maxX, maxX)
	self._oy = Util.clamp(self._oy, -maxY, maxY)
	local pos = UDim2.new(0.5, self._ox * s, 0.5, self._oy * s)
	if animate then
		if self._posTween then
			pcall(function()
				self._posTween:Cancel()
			end)
		end
		local ok, tween = pcall(function()
			return TweenService:Create(self.win, TweenInfo.new(0.06), { Position = pos })
		end)
		if ok and tween then
			self._posTween = tween
			tween:Play()
		else
			self.win.Position = pos
		end
	else
		self.win.Position = pos
	end
	self.shadow.Position = pos
end

function Window:_makeDraggable(handle)
	local dragging = false
	local startMouse = nil
	local startX, startY = 0, 0
	local moved = false

	handle.InputBegan:Connect(function(input)
		if self._dead then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			if self._searchRect and Util.inRect(self._searchRect, input.Position.X, input.Position.Y) then
				return
			end
			dragging = true
			moved = false
			startMouse = Util.mousePosition(input)
			startX, startY = self._ox, self._oy
		end
	end)

	UIS.InputChanged:Connect(function(input)
		if self._dead or not dragging then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch then
			local now = Util.mousePosition(input)
			local dx = (now.X - startMouse.X) / self._scale
			local dy = (now.Y - startMouse.Y) / self._scale
			if math.abs(dx) + math.abs(dy) > 1 then
				moved = true
			end
			self._ox = startX + dx
			self._oy = startY + dy
			self:_applyPosition(true)
		end
	end)

	local function stop()
		if not dragging then
			return
		end
		dragging = false
		if moved then
			self:_saveLayout()
		end
	end
	UIS.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			stop()
		end
	end)
end

function Window:_makeResizable(grip)
	local resizing = false
	local startMouse = nil
	local startW, startH = 0, 0

	grip.InputBegan:Connect(function(input)
		if self._dead or self._minimized then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			resizing = true
			startMouse = Util.mousePosition(input)
			startW, startH = self._dw, self._dh
		end
	end)

	UIS.InputChanged:Connect(function(input)
		if self._dead or not resizing then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch then
			local now = Util.mousePosition(input)
			self._dw = startW + (now.X - startMouse.X) / self._scale
			self._dh = startH + (now.Y - startMouse.Y) / self._scale
			self:_applyLayout()
			self:_applyPosition()
		end
	end)

	UIS.InputEnded:Connect(function(input)
		if not resizing then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			resizing = false
			self:_saveLayout()
		end
	end)
end

function Window:Minimize(state)
	state = state == true
	if self._dead or self._minimized == state then
		return
	end
	self._minimized = state
	if self.content then
		self.content.Visible = not state
	end
	if state then
		self.status.Visible = false
		self.sidebar.Visible = false
		self.chipList.Visible = false
		self.console.Visible = false
	end
	local target = state and Metrics.HEADER or self._dh
	self._scaleObj.Scale = self._scale
	Util.tween(self.win, { Size = UDim2.fromOffset(self._dw, target) }, 0.22, Enum.EasingStyle.Quart)
	self.shadow.Size = UDim2.fromOffset((self._dw + 48) * self._scale, (target + 48) * self._scale)
	if not state then
		self:_applyLayout()
	end
end

function Window:ToggleConsole(state)
	if state == nil then
		state = not self._consoleOpen
	end
	if self._dead then
		return
	end
	self._consoleOpen = state == true
	if not self.console then
		return
	end
	if self._consoleOpen then
		self.console.Visible = true
		self.console.Position = UDim2.fromOffset(10, self._dh - Metrics.STATUS)
		self:_layoutConsole()
		Util.tween(self.console, { Position = UDim2.fromOffset(10, self._dh - Metrics.STATUS - 174) }, 0.2, Enum.EasingStyle.Quart)
		self:_scrollConsole()
	else
		Util.tween(self.console, { Position = UDim2.fromOffset(10, self._dh - Metrics.STATUS) }, 0.16)
		task.delay(0.17, function()
			if not self._dead and not self._consoleOpen and self.console then
				self.console.Visible = false
			end
		end)
	end
end
-- ==========================================================================
-- Content area
-- ==========================================================================

Metrics.ROW = 46
Metrics.FEATURE = 44
Metrics.BUTTON = 44
Metrics.LABEL = 20
Metrics.DIVIDER = 14
Metrics.SECTION = 26
Metrics.CARD_PAD = 12
Metrics.CARD_GAP = 12
Metrics.ROW_GAP = 6

function Window:_buildContent()
	self.content = Util.new("ScrollingFrame", {
		Name = "Content",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(Metrics.SIDEBAR, Metrics.HEADER),
		Size = UDim2.new(0, 0, 0, 0),
		CanvasSize = UDim2.fromOffset(0, 0),
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Sub,
		ScrollBarImageTransparency = 0.55,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ClipsDescendants = true,
		ZIndex = 5,
	}, self.win)

	self.searchPage = Util.new("Frame", {
		Name = "SearchPage",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		Visible = false,
		ZIndex = 5,
	}, self.content)
	self._searchPage = self.searchPage
	self._searchEntries = {}

	self.resizeGrip = Util.new("TextButton", {
		Name = "ResizeGrip",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -4),
		Size = UDim2.fromOffset(22, 22),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 30,
	}, self.win)
	Icons.draw(self.resizeGrip, "resize", 14, Theme.Muted).Position = UDim2.fromOffset(6, 6)
	self:_makeResizable(self.resizeGrip)
end

function Window:_stackPage(category)
	if not category or not category._page then
		return 0
	end
	local page = category._page
	local y = Metrics.PAD
	for _, card in ipairs(category._cards or {}) do
		card.Frame.Position = UDim2.fromOffset(Metrics.PAD, y)
		card.Frame.Size = UDim2.new(1, -Metrics.PAD * 2, 0, card._h)
		y = y + card._h + Metrics.CARD_GAP
	end
	local total = y
	page.Size = UDim2.new(1, 0, 0, math.max(total, 1))
	page.CanvasSize = UDim2.fromOffset(0, math.max(total, 1))
	return total
end

function Window:_stackActivePage()
	if self._dead then
		return
	end
	local total = 0
	if self._search ~= "" and self._searchPage then
		total = self:_stackSearch()
	elseif self._active and self._active._page then
		total = self:_stackPage(self._active)
	end
	self.content.CanvasSize = UDim2.fromOffset(0, math.max(total, 1))
end

function Window:_scrollToTop()
	if self.content then
		self.content.CanvasPosition = Vector2.new(0, 0)
	end
end

-- ==========================================================================
-- Cards
-- ==========================================================================

local Card = {}
Card.__index = Card

function Card.new(category, opts)
	opts = opts or {}
	local self = setmetatable({}, Card)
	self._cat = category
	self._win = category._win
	self.Title = tostring(opts.Title or "")
	self.Desc = opts.Desc and tostring(opts.Desc) or nil
	self._rows = {}
	self._h = 0

	self.Frame = Util.new("Frame", {
		Name = "Card_" .. (self.Title ~= "" and self.Title or "Untitled"),
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -Metrics.PAD * 2, 0, 40),
		ZIndex = 5,
	}, category._page)
	Util.corner(self.Frame, 10)
	Util.stroke(self.Frame, Theme.Line, 1, 0.94)

	if self.Title ~= "" then
		self._titleLabel = Util.titleLabel(self.Frame, {
			Name = "CardTitle",
			Text = self.Title,
			Font = Theme.FontBold,
			TextSize = 13,
			Position = UDim2.fromOffset(12, 11),
			Size = UDim2.new(1, -24, 0, 16),
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 6,
		})
	end
	if self.Desc then
		self._descLabel = Util.titleLabel(self.Frame, {
			Name = "CardDesc",
			Text = self.Desc,
			TextSize = 10,
			TextColor3 = Theme.Muted,
			Position = UDim2.fromOffset(12, 28),
			Size = UDim2.new(1, -24, 0, 14),
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 6,
		})
	end
	table.insert(category._cards, self)
	category._cardByCard = category._cardByCard or {}
	category._cardByCard[self] = true
	self:_relayout()
	return self
end

local function rowIsMarked(frame)
	local marked = false
	pcall(function()
		marked = frame:GetAttribute("FIAS_RowAdded") == true
	end)
	return marked
end

local function markRow(frame)
	pcall(function()
		frame:SetAttribute("FIAS_RowAdded", true)
	end)
end

function Card:_addRow(frame, height)
	if rowIsMarked(frame) then
		return
	end
	markRow(frame)
	table.insert(self._rows, { frame = frame, h = height })
	self:_relayout()
end

function Card:_relayout()
	local y = Metrics.CARD_PAD
	if self._titleLabel then
		y = y + 18
	end
	if self._descLabel then
		y = y + 15
	end
	if self._titleLabel or self._descLabel then
		y = y + 8
	end
	local touch = 0
	if self._win._phone then
		touch = 44 / math.max(self._win._scale or 1, 0.01)
	end
	for _, row in ipairs(self._rows) do
		local h = math.max(row.h, touch)
		row.frame.Position = UDim2.fromOffset(Metrics.CARD_PAD, y)
		row.frame.Size = UDim2.new(1, -Metrics.CARD_PAD * 2, 0, h)
		y = y + h + Metrics.ROW_GAP
	end
	y = y + Metrics.CARD_PAD - Metrics.ROW_GAP
	self._h = math.max(y, 44)
	self.Frame.Size = UDim2.new(1, -Metrics.PAD * 2, 0, self._h)
	self._win:_stackActivePage()
end

function Card:_addWidget(el)
	if el.Frame and not rowIsMarked(el.Frame) then
		local height = tonumber(el.RowHeight) or el.Frame.Size.Y.Offset
		markRow(el.Frame)
		table.insert(self._rows, { frame = el.Frame, h = math.max(height, 1) })
		self:_relayout()
	end
	el._default = Util.copy(el.Value)
	el._hasDefault = true
	self._search = (self._search or "") .. " " .. tostring(el._search or "")
	table.insert(self._win._widgets, el)
	if el.Flag and el.Flag ~= "" then
		self._win._flagMap = self._win._flagMap or {}
		self._win._flagMap[el.Flag] = el
		self._win.flags[el.Flag] = el.Value
	end
	return el
end

function Card:_matches(query)
	local hay = string.lower(tostring(self.Title or "") .. " " .. tostring(self.Desc or "") .. " " .. tostring(self._search or ""))
	return string.find(hay, query, 1, true) ~= nil
end

function Card:_row(height)
	local row = Util.new("TextButton", {
		Name = "Row",
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, -Metrics.CARD_PAD * 2, 0, height),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 6,
	}, self.Frame)
	row.Position = UDim2.fromOffset(Metrics.CARD_PAD, 0)
	return row
end

function Card:_rowLabel(row, opts, y, color, size, bold)
	local height = opts.Desc and 18 or 16
	return Util.titleLabel(row, {
		Name = "RowTitle",
		Text = tostring(opts.Name or ""),
		Font = bold and Theme.FontBold or Theme.FontMed,
		TextSize = size or 12,
		TextColor3 = color or Theme.Text,
		Position = UDim2.fromOffset(0, y or 0),
		Size = UDim2.new(1, -120, 0, height),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 7,
	})
end

function Card:_rowDesc(row, opts, y)
	if not opts.Desc then
		return nil
	end
	return Util.titleLabel(row, {
		Name = "RowDesc",
		Text = tostring(opts.Desc),
		TextSize = 10,
		TextColor3 = Theme.Muted,
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, -120, 0, 13),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 7,
	})
end

-- ==========================================================================
-- Plain widgets: Label, Divider, Section, Button
-- ==========================================================================

function Card:Label(opts)
	opts = opts or {}
	local height = tonumber(opts.Height) or Metrics.LABEL
	local row = self:_row(height)
	row.BackgroundTransparency = 1
	row.Active = false
	Util.titleLabel(row, {
		Name = "Label",
		Text = tostring(opts.Text or opts.Name or ""),
		TextSize = tonumber(opts.Size) or 11,
		TextColor3 = opts.Color or Theme.Sub,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Center,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 1, 0),
		ZIndex = 7,
	})
	self:_addRow(row, height)
	self._search = (self._search or "") .. " " .. tostring(opts.Text or opts.Name or "")
	return {
		Kind = "Label",
		Frame = row,
		Flag = opts.Flag,
		Value = opts.Text,
		_search = tostring(opts.Text or opts.Name or ""),
	}
end

function Card:Divider()
	local row = self:_row(Metrics.DIVIDER)
	row.BackgroundTransparency = 1
	row.Active = false
	Util.new("Frame", {
		Name = "Rule",
		BackgroundColor3 = Theme.Line,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 7,
	}, row)
	self:_addRow(row, Metrics.DIVIDER)
	local el = { Kind = "Divider", Frame = row, _search = "" }
	return el
end

function Card:Section(opts)
	opts = opts or {}
	local row = self:_row(Metrics.SECTION)
	row.BackgroundTransparency = 1
	row.Active = false
	Util.new("Frame", {
		Name = "SectionBar",
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 0.5, -6),
		Size = UDim2.fromOffset(2, 12),
		ZIndex = 7,
	}, row)
	Util.titleLabel(row, {
		Name = "SectionTitle",
		Text = string.upper(tostring(opts.Text or opts.Name or "")),
		Font = Theme.FontBold,
		TextSize = 10,
		TextColor3 = Theme.Sub,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -10, 1, 0),
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 7,
	})
	self:_addRow(row, Metrics.SECTION)
	self._search = (self._search or "") .. " " .. tostring(opts.Text or opts.Name or "")
	return {
		Kind = "Section",
		Frame = row,
		_search = tostring(opts.Text or opts.Name or ""),
	}
end

function Card:Button(opts)
	opts = opts or {}
	local row = self:_row(Metrics.BUTTON)
	row.BackgroundTransparency = opts.Primary and 0 or 0.15
	row.BackgroundColor3 = opts.Primary and Theme.Accent or Theme.Raised
	Util.corner(row, 8)
	if opts.Icon then
		Icons.draw(row, opts.Icon, 14, opts.Primary and Theme.White or Theme.Sub).Position = UDim2.fromOffset(12, (Metrics.BUTTON - 14) / 2)
	end
	Util.titleLabel(row, {
		Name = "ButtonLabel",
		Text = tostring(opts.Name or opts.Text or "Button"),
		Font = Theme.FontMed,
		TextSize = 12,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(opts.Icon and 30 or 0, 0),
		Size = UDim2.new(1, opts.Icon and -34 or 0, 1, 0),
		ZIndex = 7,
	})
	row.MouseEnter:Connect(function()
		if not self._win._dead then
			Util.tween(row, { BackgroundTransparency = opts.Primary and 0.12 or 0.02 }, 0.12)
		end
	end)
	row.MouseLeave:Connect(function()
		if not self._win._dead then
			Util.tween(row, { BackgroundTransparency = opts.Primary and 0 or 0.15 }, 0.12)
		end
	end)
	row.MouseButton1Click:Connect(function()
		if self._win._dead then
			return
		end
		Util.ripple(row, opts.Primary and Theme.White or Theme.Accent)
		if type(opts.Callback) == "function" then
			local ok, err = pcall(opts.Callback)
			if not ok then
				warnErr("Button " .. tostring(opts.Name), err)
				self._win:Notify({ Title = "Error", Content = tostring(err), Type = "error" })
			end
		end
	end)
	self:_addRow(row, Metrics.BUTTON)
	self._search = (self._search or "") .. " " .. tostring(opts.Name or "") .. " " .. tostring(opts.Desc or "")
	return {
		Kind = "Button",
		Frame = row,
		Flag = opts.Flag,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
end

-- ==========================================================================
-- Toggle
-- ==========================================================================

local function buildSwitch(parent, width, height, accent)
	local track = Util.new("Frame", {
		Name = "Switch",
		BackgroundColor3 = Theme.Raised,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(width, height),
		ZIndex = 7,
	}, parent)
	Util.corner(track, height / 2)
	local knob = Util.new("Frame", {
		Name = "Knob",
		BackgroundColor3 = Theme.Sub,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.fromOffset(height - 4, height - 4),
		ZIndex = 8,
	}, track)
	Util.corner(knob, height / 2)
	return {
		track = track,
		knob = knob,
		width = width,
		height = height,
		on = false,
		accent = accent or Theme.Accent,
	}
end

local function paintSwitch(sw, on, animate)
	sw.on = on
	local color = on and sw.accent or Theme.Raised
	local knobColor = on and Theme.White or Theme.Sub
	local x = on and (sw.width - sw.height + 2) or 2
	if animate then
		Util.tween(sw.track, { BackgroundColor3 = color }, 0.14)
		Util.tween(sw.knob, { BackgroundColor3 = knobColor, Position = UDim2.fromOffset(x, 2) }, 0.14, Enum.EasingStyle.Quart)
	else
		sw.track.BackgroundColor3 = color
		sw.knob.BackgroundColor3 = knobColor
		sw.knob.Position = UDim2.fromOffset(x, 2)
	end
end

function Card:Toggle(opts)
	opts = opts or {}
	local win = self._win
	local row = self:_row(Metrics.ROW)
	local hasDesc = opts.Desc ~= nil
	local labelY = hasDesc and 5 or 0
	local nameLabel = self:_rowLabel(row, opts, labelY, Theme.Text, 12, false)
	self:_rowDesc(row, opts, 23)

	local sw = buildSwitch(row, 38, 20, opts.Color)
	local value = opts.Default == true
	local flag = opts.Flag
	local el = {
		Kind = "Toggle",
		Frame = row,
		Flag = flag,
		Value = value,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local chip = nil
	if opts.Keybind then
		chip = Util.new("TextButton", {
			Name = "BindChip",
			BackgroundColor3 = Theme.Sunken,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -44, 0.5, 0),
			Size = UDim2.fromOffset(34, 18),
			Text = tostring(opts.Keybind.Name or opts.Keybind),
			TextColor3 = Theme.Sub,
			TextSize = 9,
			Font = Theme.FontMed,
			AutoButtonColor = false,
			ZIndex = 8,
		}, row)
		Util.corner(chip, 5)
		Util.stroke(chip, Theme.Line, 1, 0.9)
		local key = opts.Keybind
		chip.MouseButton1Click:Connect(function()
			if win._dead then
				return
			end
			self:_bindChip(chip, key, function(newKey)
				key = newKey
			end)
		end)
		nameLabel.Size = UDim2.new(1, -172, 0, 16)
	end

	local function apply(newValue, silent, animate)
		newValue = newValue and true or false
		value = newValue
		el.Value = value
		if flag then
			win.flags[flag] = value
		end
		paintSwitch(sw, value, animate ~= false)
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, value)
			if not ok then
				warnErr("Toggle " .. tostring(opts.Name), err)
			end
		end
	end

	el.Set = Util.setter(el, function(newValue, silent)
		apply(newValue, silent, true)
	end)
	el.Get = function()
		return value
	end
	paintSwitch(sw, value, false)

	row.MouseButton1Click:Connect(function()
		if win._dead then
			return
		end
		apply(not value, false, true)
	end)

	return el
end

-- ==========================================================================
-- Feature row: one compact line, for long lists
-- ==========================================================================

function Card:FeatureRow(opts)
	opts = opts or {}
	local win = self._win
	local row = self:_row(Metrics.FEATURE)
	row.BackgroundColor3 = Theme.Raised
	row.BackgroundTransparency = 0.55
	Util.corner(row, 8)
	Util.titleLabel(row, {
		Name = "FeatureName",
		Text = tostring(opts.Name or ""),
		Font = Theme.FontMed,
		TextSize = 11,
		TextColor3 = Theme.Text,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -80, 1, 0),
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 7,
	})
	local sw = buildSwitch(row, 30, 16, opts.Color)
	sw.track.Position = UDim2.new(1, -10, 0.5, 0)
	local value = opts.Default == true
	local flag = opts.Flag
	local el = {
		Kind = "Feature",
		Frame = row,
		Flag = flag,
		Value = value,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local function apply(newValue, silent)
		newValue = newValue and true or false
		value = newValue
		el.Value = value
		if flag then
			win.flags[flag] = value
		end
		paintSwitch(sw, value, true)
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, value)
			if not ok then
				warnErr("Feature " .. tostring(opts.Name), err)
			end
		end
	end

	el.Set = Util.setter(el, function(newValue, silent)
		apply(newValue, silent)
	end)
	el.Get = function()
		return value
	end
	paintSwitch(sw, value, false)

	row.MouseButton1Click:Connect(function()
		if win._dead then
			return
		end
		apply(not value, false)
	end)

	return el
end

-- ==========================================================================
-- Toast notifications and the console
-- ==========================================================================

local TOAST_COLORS = {
	info = Theme.Info,
	success = Theme.Success,
	warn = Theme.Warn,
	error = Theme.Error,
}

function Window:_stackToasts()
	local y = 0
	for i = #self._toasts, 1, -1 do
		local toast = self._toasts[i]
		if toast and toast.Parent then
			toast.Position = UDim2.new(1, 0, 1, -y)
			y = y + 60
		end
	end
end

function Window:Notify(opts)
	if self._dead or not self.toastHost then
		return nil
	end
	if type(opts) == "string" then
		opts = { Title = "Notice", Content = opts }
	end
	opts = opts or {}
	local kind = string.lower(tostring(opts.Type or "info"))
	local color = TOAST_COLORS[kind] or Theme.Info
	local duration = tonumber(opts.Duration) or 3

	local toast = Util.new("Frame", {
		Name = "Toast",
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 24, 1, 0),
		Size = UDim2.fromOffset(250, 54),
		ZIndex = 51,
	}, self.toastHost)
	Util.corner(toast, 8)
	Util.stroke(toast, Theme.Line, 1, 0.85)
	local bar = Util.new("Frame", {
		Name = "Accent",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 10),
		Size = UDim2.fromOffset(3, 34),
		ZIndex = 52,
	}, toast)
	bar.BorderSizePixel = 0
	Util.titleLabel(toast, {
		Name = "ToastTitle",
		Text = tostring(opts.Title or kind),
		Font = Theme.FontBold,
		TextSize = 11,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -20, 0, 14),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 52,
	})
	Util.titleLabel(toast, {
		Name = "ToastBody",
		Text = tostring(opts.Content or ""),
		TextSize = 10,
		TextColor3 = Theme.Sub,
		TextWrapped = true,
		Position = UDim2.fromOffset(12, 23),
		Size = UDim2.new(1, -20, 0, 26),
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 52,
	})

	table.insert(self._toasts, toast)
	if #self._toasts > 4 then
		local old = table.remove(self._toasts, 1)
		if old then
			old:Destroy()
		end
	end
	self:_stackToasts()

	Util.tween(toast, { BackgroundTransparency = 0.05, Position = UDim2.new(1, 0, 1, -(#self._toasts - 1) * 60) }, 0.22, Enum.EasingStyle.Quart)
	Util.tween(bar, { BackgroundColor3 = color }, 0.2)

	task.delay(duration, function()
		if self._dead or not toast.Parent then
			return
		end
		Util.tween(toast, { BackgroundTransparency = 1, Position = UDim2.new(1, 24, 1, toast.Position.Y.Offset) }, 0.25)
		task.delay(0.28, function()
			for i, item in ipairs(self._toasts) do
				if item == toast then
					table.remove(self._toasts, i)
					break
				end
			end
			pcall(function()
				toast:Destroy()
			end)
			self:_stackToasts()
		end)
	end)
	return toast
end

function Window:_scrollConsole()
	if not self.consoleList then
		return
	end
	pcall(function()
		self.consoleList.CanvasPosition = Vector2.new(0, math.max(0, #self._logLines * 15 - self.consoleList.AbsoluteSize.Y))
	end)
end

function Window:Log(text, level)
	if self._dead then
		return
	end
	if type(level) ~= "string" then
		level = "info"
	end
	level = string.lower(level)
	local stamp = os.date("%H:%M:%S")
	local line = { text = "[" .. stamp .. "] " .. tostring(text), level = level }
	table.insert(self._logLines, line)

	if #self._logLines > 200 then
		local removed = table.remove(self._logLines, 1)
		if removed and removed.label then
			pcall(function()
				removed.label:Destroy()
			end)
		end
	end
	while #self._logLines > 200 do
		table.remove(self._logLines, 1)
	end

	if self.consoleList then
		local label = Util.titleLabel(self.consoleList, {
			Name = "LogLine",
			Text = line.text,
			TextSize = 10,
			TextColor3 = TOAST_COLORS[level] or Theme.Sub,
			Position = UDim2.fromOffset(6, (#self._logLines - 1) * 15),
			Size = UDim2.new(1, -12, 0, 15),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 42,
		})
		line.label = label
		-- Keep the label list in step with the 200 line cap.
		local labels = {}
		for _, entry in ipairs(self._logLines) do
			if entry.label then
				table.insert(labels, entry.label)
			end
		end
		for index, item in ipairs(labels) do
			item.Position = UDim2.fromOffset(6, (index - 1) * 15)
		end
		self.consoleList.CanvasSize = UDim2.fromOffset(0, #self._logLines * 15 + 8)
	end
	self:_scrollConsole()
end

function Window:ClearConsole()
	self._logLines = {}
	if self.consoleList then
		for _, child in ipairs(self.consoleList:GetChildren()) do
			pcall(function()
				child:Destroy()
			end)
		end
		self.consoleList.CanvasSize = UDim2.fromOffset(0, 0)
	end
end

-- ==========================================================================
-- Unload confirmation
-- ==========================================================================

function Window:_confirmUnload()
	if self._dead or self._confirm then
		return
	end
	local overlay = Util.new("TextButton", {
		Name = "Confirm",
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		AutoButtonColor = false,
		Active = true,
		ZIndex = 60,
	}, self.win)
	self._confirm = overlay

	local dialog = Util.new("Frame", {
		Name = "Dialog",
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, 132),
		ZIndex = 61,
	}, overlay)
	Util.corner(dialog, 10)
	Util.stroke(dialog, Theme.Line, 1, 0.85)

	Util.titleLabel(dialog, {
		Name = "Title",
		Text = "Unload script?",
		Font = Theme.FontBold,
		TextSize = 14,
		Position = UDim2.fromOffset(16, 16),
		Size = UDim2.new(1, -32, 0, 18),
		ZIndex = 62,
	})
	Util.titleLabel(dialog, {
		Name = "Body",
		Text = "The window closes and every callback stops.",
		TextSize = 11,
		TextColor3 = Theme.Sub,
		Position = UDim2.fromOffset(16, 40),
		Size = UDim2.new(1, -32, 0, 30),
		TextWrapped = true,
		ZIndex = 62,
	})

	local function closeDialog()
		if self._confirm then
			self._confirm:Destroy()
			self._confirm = nil
		end
	end

	local cancel = Util.new("TextButton", {
		Name = "Cancel",
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -196, 1, -48),
		Size = UDim2.fromOffset(84, 32),
		Text = "Cancel",
		TextColor3 = Theme.Text,
		TextSize = 12,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 62,
	}, dialog)
	Util.corner(cancel, 7)
	cancel.MouseButton1Click:Connect(function()
		if not self._dead then
			closeDialog()
		end
	end)

	local unload = Util.new("TextButton", {
		Name = "Unload",
		BackgroundColor3 = Theme.Error,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -104, 1, -48),
		Size = UDim2.fromOffset(88, 32),
		Text = "Unload",
		TextColor3 = Theme.White,
		TextSize = 12,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 62,
	}, dialog)
	Util.corner(unload, 7)
	unload.MouseButton1Click:Connect(function()
		if self._dead then
			return
		end
		closeDialog()
		self:_shutdown()
	end)
end
-- ==========================================================================
-- Keybind chip helper (used by toggles and the Keybind widget)
-- ==========================================================================

function Card:_bindChip(chip, current, onBound)
	local win = self._win
	if win._bindStop then
		win._bindStop()
	end
	win._binding = true
	chip.Text = "Press..."
	chip.TextColor3 = Theme.Accent
	local conn = nil
	local finished = false

	local function updateText()
		if current == nil then
			chip.Text = "None"
		else
			chip.Text = tostring(current.Name or current)
		end
		chip.TextColor3 = Theme.Sub
	end

	local function stop()
		if finished then
			return
		end
		finished = true
		if conn then
			conn:Disconnect()
			conn = nil
		end
		win._binding = false
		if win._bindStop == stop then
			win._bindStop = nil
		end
		updateText()
	end
	win._bindStop = stop

	conn = UIS.InputBegan:Connect(function(input)
		if win._dead then
			stop()
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.Keyboard then
			local key = input.KeyCode
			if key == Enum.KeyCode.Escape then
				stop()
				return
			end
			if key == Enum.KeyCode.Backspace or key == Enum.KeyCode.Delete then
				current = nil
				if onBound then
					onBound(nil)
				end
				stop()
				return
			end
			current = key
			if onBound then
				onBound(key)
			end
			stop()
		elseif kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseButton2 or kind == Enum.UserInputType.MouseButton3 then
			current = kind
			if onBound then
				onBound(kind)
			end
			stop()
		end
	end)

	task.delay(5, function()
		if not finished then
			stop()
		end
	end)
end

-- ==========================================================================
-- Keybind widget
-- ==========================================================================

function Card:Keybind(opts)
	opts = opts or {}
	local win = self._win
	local row = self:_row(Metrics.ROW)
	self:_rowLabel(row, opts, opts.Desc and 5 or 0, Theme.Text, 12, false)
	self:_rowDesc(row, opts, 23)

	local key = opts.Default
	local flag = opts.Flag
	local el = {
		Kind = "Keybind",
		Frame = row,
		Flag = flag,
		Value = key,
		Key = key,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local button = Util.new("TextButton", {
		Name = "BindButton",
		BackgroundColor3 = Theme.Sunken,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(96, 26),
		Text = key and tostring(key.Name) or "None",
		TextColor3 = key and Theme.Text or Theme.Muted,
		TextSize = 11,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 8,
	}, row)
	Util.corner(button, 6)
	Util.stroke(button, Theme.Line, 1, 0.9)

	local function update()
		button.Text = key and tostring(key.Name) or "None"
		button.TextColor3 = key and Theme.Text or Theme.Muted
		el.Value = key
		el.Key = key
		if flag then
			win.flags[flag] = key
		end
	end

	local function apply(newKey, silent)
		key = newKey
		update()
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, key)
			if not ok then
				warnErr("Keybind " .. tostring(opts.Name), err)
			end
		end
	end

	el.Set = Util.setter(el, function(newKey, silent)
		apply(newKey, silent)
	end)
	el.Get = function()
		return key
	end

	button.MouseButton1Click:Connect(function()
		if win._dead then
			return
		end
		self:_bindChip(button, key, function(newKey)
			apply(newKey, false)
		end)
	end)

	win._keybinds = win._keybinds or {}
	table.insert(win._keybinds, {
		Name = opts.Name,
		Get = function()
			return key
		end,
		Element = el,
		OnPressed = opts.OnPressed,
	})
	update()
	return el
end

-- ==========================================================================
-- Slider
-- ==========================================================================

function Card:Slider(opts)
	opts = opts or {}
	local win = self._win
	local min = tonumber(opts.Min) or 0
	local max = tonumber(opts.Max) or 100
	if max < min then
		min, max = max, min
	end
	local step = tonumber(opts.Step) or 1
	if step <= 0 then
		step = 1
	end
	local decimals = tonumber(opts.Decimals)
	if decimals == nil then
		decimals = step < 1 and 2 or 0
	end
	local suffix = opts.Suffix and tostring(opts.Suffix) or ""
	local row = self:_row(Metrics.ROW + 4)
	local labelY = opts.Desc and 5 or 4
	self:_rowLabel(row, opts, labelY, Theme.Text, 12, false)
	self:_rowDesc(row, opts, 23)

	local valueBox = Util.new("TextBox", {
		Name = "ValueBox",
		BackgroundColor3 = Theme.Sunken,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 2),
		Size = UDim2.fromOffset(64, 22),
		Text = "0",
		TextColor3 = Theme.Text,
		TextSize = 10,
		Font = Theme.FontMed,
		TextXAlignment = Enum.TextXAlignment.Center,
		ClearTextOnFocus = false,
		ZIndex = 8,
	}, row)
	Util.corner(valueBox, 5)
	Util.stroke(valueBox, Theme.Line, 1, 0.9)

	local track = Util.new("Frame", {
		Name = "Track",
		BackgroundColor3 = Theme.Sunken,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -8),
		Size = UDim2.new(1, 0, 0, 4),
		ZIndex = 7,
	}, row)
	Util.corner(track, 2)
	local fill = Util.new("Frame", {
		Name = "Fill",
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		ZIndex = 8,
	}, track)
	Util.corner(fill, 2)
	local knob = Util.new("Frame", {
		Name = "Knob",
		BackgroundColor3 = Theme.White,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		ZIndex = 9,
	}, track)
	Util.corner(knob, 6)

	local value = tonumber(opts.Default) or min
	local flag = opts.Flag
	local el = {
		Kind = "Slider",
		Frame = row,
		Flag = flag,
		Value = value,
		Min = min,
		Max = max,
		Step = step,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local function quantize(raw)
		local q = min + math.floor((raw - min) / step + 0.5) * step
		if q < min then
			q = min
		elseif q > max then
			q = max
		end
		-- Remove floating point dust such as 0.30000000000000004.
		local power = 10 ^ math.max(decimals, 3)
		return math.floor(q * power + 0.5) / power
	end

	local function format()
		return string.format("%." .. tostring(decimals) .. "f", value) .. suffix
	end

	local function paint()
		local span = max - min
		local alpha = 0
		if span > 0 then
			alpha = (value - min) / span
		end
		alpha = Util.clamp(alpha, 0, 1)
		fill.Size = UDim2.fromScale(alpha, 1)
		knob.Position = UDim2.new(alpha, 0, 0.5, 0)
	end

	local function apply(raw, silent, animate)
		value = quantize(raw)
		el.Value = value
		if flag then
			win.flags[flag] = value
		end
		valueBox.Text = format()
		if animate then
			Util.tween(fill, { Size = UDim2.fromScale((value - min) / math.max(max - min, 0.0001), 1) }, 0.08)
			Util.tween(knob, { Position = UDim2.new((value - min) / math.max(max - min, 0.0001), 0, 0.5, 0) }, 0.08)
		else
			paint()
		end
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, value)
			if not ok then
				warnErr("Slider " .. tostring(opts.Name), err)
			end
		end
	end

	el.Set = Util.setter(el, function(raw, silent)
		apply(raw, silent, true)
	end)
	el.Get = function()
		return value
	end
	apply(value, true, false)

	local updatingText = false
	valueBox.FocusLost:Connect(function()
		if win._dead or updatingText then
			return
		end
		local parsed = tonumber(valueBox.Text)
		if parsed then
			apply(parsed, false, true)
		else
			valueBox.Text = format()
		end
	end)
	valueBox:GetPropertyChangedSignal("Text"):Connect(function()
		if updatingText or win._dead then
			return
		end
		local parsed = tonumber(valueBox.Text)
		if parsed then
			value = quantize(parsed)
			el.Value = value
			if flag then
				win.flags[flag] = value
			end
			paint()
			if type(opts.Changed) == "function" then
				pcall(opts.Changed, value)
			end
		end
	end)

	local dragging = false
	local function setFromInput(input)
		local ok, absX = pcall(function()
			return track.AbsolutePosition.X
		end)
		local ok2, width = pcall(function()
			return track.AbsoluteSize.X
		end)
		if not ok or not ok2 or not width or width <= 0 then
			return
		end
		local alpha = Util.clamp((input.Position.X - absX) / width, 0, 1)
		apply(min + alpha * (max - min), false, false)
	end

	track.InputBegan:Connect(function(input)
		if win._dead then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			dragging = true
			setFromInput(input)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if win._dead or not dragging then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseMovement or kind == Enum.UserInputType.Touch then
			setFromInput(input)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	return el
end

-- ==========================================================================
-- Textbox
-- ==========================================================================

function Card:Textbox(opts)
	opts = opts or {}
	local win = self._win
	local row = self:_row(Metrics.ROW)
	self:_rowLabel(row, opts, opts.Desc and 5 or 0, Theme.Text, 12, false)
	self:_rowDesc(row, opts, 23)

	local numeric = opts.Numeric == true
	local box = Util.new("TextBox", {
		Name = "Input",
		BackgroundColor3 = Theme.Sunken,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(170, 26),
		Text = "",
		PlaceholderText = tostring(opts.Placeholder or ""),
		PlaceholderColor3 = Theme.Muted,
		TextColor3 = Theme.Text,
		TextSize = 11,
		Font = Theme.Font,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = 8,
	}, row)
	Util.corner(box, 6)
	Util.stroke(box, Theme.Line, 1, 0.9)
	Util.padding(box, 8, 0)

	local default = opts.Default
	if default == nil then
		default = numeric and 0 or ""
	end
	local value = default
	local flag = opts.Flag
	local el = {
		Kind = "Textbox",
		Frame = row,
		Flag = flag,
		Value = value,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local updating = true
	box.Text = tostring(value)
	updating = false

	local function coerce(text)
		if numeric then
			local cleaned = string.gsub(tostring(text), "[^%d%.%-]", "")
			local number = tonumber(cleaned)
			if number == nil then
				number = 0
			end
			if opts.Min then
				number = math.max(number, opts.Min)
			end
			if opts.Max then
				number = math.min(number, opts.Max)
			end
			return number
		end
		return tostring(text)
	end

	local function apply(newValue, silent)
		value = coerce(newValue)
		el.Value = value
		if flag then
			win.flags[flag] = value
		end
		if not silent then
			if box.Text ~= tostring(value) then
				updating = true
				box.Text = tostring(value)
				updating = false
			end
			if type(opts.Changed) == "function" then
				local ok, err = pcall(opts.Changed, value)
				if not ok then
					warnErr("Textbox " .. tostring(opts.Name), err)
				end
			end
		end
	end

	el.Set = Util.setter(el, function(newValue, silent)
		apply(newValue, silent)
	end)
	el.Get = function()
		return value
	end

	box:GetPropertyChangedSignal("Text"):Connect(function()
		if updating or win._dead then
			return
		end
		local nextValue = numeric and (tonumber(string.gsub(box.Text, "[^%d%.%-]", "")) or 0) or box.Text
		if numeric then
			if opts.Min then
				nextValue = math.max(nextValue, opts.Min)
			end
			if opts.Max then
				nextValue = math.min(nextValue, opts.Max)
			end
		end
		value = nextValue
		el.Value = value
		if flag then
			win.flags[flag] = value
		end
		if type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, value)
			if not ok then
				warnErr("Textbox " .. tostring(opts.Name), err)
			end
		end
	end)

	box.FocusLost:Connect(function()
		if win._dead then
			return
		end
		apply(box.Text, true)
		updating = true
		box.Text = tostring(value)
		updating = false
	end)

	return el
end
-- ==========================================================================
-- Popup panels (dropdown and colour picker share the outside click logic)
-- ==========================================================================

function Window:_closePopup()
	local closer = self._popupClose
	self._popupClose = nil
	if closer then
		pcall(closer)
	end
	self:_clearPopupConn()
end

function Window:_anchorPopup(panel, anchor, width, height)
	local ax, ay, aw, ah = 0, 0, 0, 0
	pcall(function()
		local pos = anchor.AbsolutePosition
		local size = anchor.AbsoluteSize
		ax, ay, aw, ah = pos.X, pos.Y, size.X, size.Y
	end)
	local wx, wy = 0, 0
	pcall(function()
		wx = self.win.AbsolutePosition.X
		wy = self.win.AbsolutePosition.Y
	end)
	local scale = self._scale or 1
	local x = (ax - wx) / scale + aw - width
	local y = (ay - wy) / scale + ah + 6
	x = Util.clamp(x, 8, self._dw - width - 8)
	if y + height > self._dh - 8 then
		y = (ay - wy) / scale - height - 6
	end
	y = Util.clamp(y, Metrics.HEADER + 4, self._dh - height - 8)
	panel.Position = UDim2.fromOffset(x, y)
end

function Window:_openPopup(panel, anchor, width, height, closeFn)
	self:_closePopup()
	self._popupClose = closeFn
	panel.Visible = true
	panel.ZIndex = 45
	self:_anchorPopup(panel, anchor, width, height)

	local conn
	local function outside(input)
		if self._dead then
			if conn then
				conn:Disconnect()
			end
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape then
			if conn then
				conn:Disconnect()
			end
			self:_closePopup()
			return
		end
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
			return
		end
		local px, py, pw, ph = 0, 0, 0, 0
		pcall(function()
			local pos = panel.AbsolutePosition
			local size = panel.AbsoluteSize
			px, py, pw, ph = pos.X, pos.Y, size.X, size.Y
		end)
		local x = input.Position and input.Position.X or 0
		local y = input.Position and input.Position.Y or 0
		local hit = pw > 0 and ph > 0 and x >= px and x <= px + pw and y >= py and y <= py + ph
		local axp, ayp, awp, ahp = 0, 0, 0, 0
		pcall(function()
			local pos = anchor.AbsolutePosition
			local size = anchor.AbsoluteSize
			axp, ayp, awp, ahp = pos.X, pos.Y, size.X, size.Y
		end)
		local onAnchor = x >= axp and x <= axp + awp and y >= ayp and y <= ayp + ahp
		if not hit and not onAnchor then
			if conn then
				conn:Disconnect()
			end
			self:_closePopup()
		end
	end
	conn = UIS.InputBegan:Connect(outside)
	self._popupConn = conn
end

function Window:_clearPopupConn()
	if self._popupConn then
		pcall(function()
			self._popupConn:Disconnect()
		end)
		self._popupConn = nil
	end
end

-- ==========================================================================
-- Dropdown
-- ==========================================================================

function Card:Dropdown(opts)
	opts = opts or {}
	local win = self._win
	local values = {}
	for index, value in ipairs(opts.Values or {}) do
		values[index] = tostring(value)
	end
	local multi = opts.Multi == true
	local row = self:_row(Metrics.ROW)
	self:_rowLabel(row, opts, opts.Desc and 5 or 0, Theme.Text, 12, false)
	self:_rowDesc(row, opts, 23)

	local button = Util.new("TextButton", {
		Name = "DropdownButton",
		BackgroundColor3 = Theme.Sunken,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(132, 26),
		Text = "Select",
		TextColor3 = Theme.Text,
		TextSize = 10,
		Font = Theme.FontMed,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AutoButtonColor = false,
		ZIndex = 8,
	}, row)
	Util.corner(button, 6)
	Util.stroke(button, Theme.Line, 1, 0.9)
	Icons.draw(button, "chevron", 10, Theme.Muted).Position = UDim2.new(1, -18, 0.5, -5)
	button.TextXAlignment = Enum.TextXAlignment.Left
	Util.padding(button, 8, 0)

	local value
	if multi then
		value = {}
		if type(opts.Default) == "table" then
			for _, entry in ipairs(opts.Default) do
				table.insert(value, tostring(entry))
			end
		elseif opts.Default ~= nil then
			table.insert(value, tostring(opts.Default))
		end
	else
		value = opts.Default ~= nil and tostring(opts.Default) or nil
	end

	local flag = opts.Flag
	local el = {
		Kind = "Dropdown",
		Frame = row,
		Flag = flag,
		Value = value,
		Multi = multi,
		Values = values,
		Searchable = #values > 12,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local function hasValue(candidate)
		if multi then
			for _, entry in ipairs(value) do
				if entry == candidate then
					return true
				end
			end
			return false
		end
		return value == candidate
	end

	local function display()
		local text = "Select"
		if multi then
			if #value == 0 then
				text = "None"
			elseif #value == 1 then
				text = value[1]
			else
				text = tostring(#value) .. " selected"
			end
		elseif value then
			text = tostring(value)
		end
		button.Text = text
		button.TextColor3 = (value == nil or (multi and #value == 0)) and Theme.Muted or Theme.Text
	end

	local panel = Util.new("Frame", {
		Name = "DropdownPanel",
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(176, 160),
		Visible = false,
		ZIndex = 45,
	}, win.win)
	Util.corner(panel, 8)
	Util.stroke(panel, Theme.Line, 1, 0.85)

	local hasSearch = #values > 12
	local listY = 6
	local searchBox = nil
	if hasSearch then
		searchBox = Util.new("TextBox", {
			Name = "DropdownSearch",
			BackgroundColor3 = Theme.Sunken,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.new(1, -12, 0, 26),
			Text = "",
			PlaceholderText = "Search...",
			PlaceholderColor3 = Theme.Muted,
			TextColor3 = Theme.Text,
			TextSize = 10,
			Font = Theme.Font,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
			ZIndex = 46,
		}, panel)
		Util.corner(searchBox, 5)
		Util.padding(searchBox, 8, 0)
		listY = 38
	end

	local listHeight = math.min(#values, 6) * 26 + 8
	local list = Util.new("ScrollingFrame", {
		Name = "DropdownList",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(4, listY),
		Size = UDim2.new(1, -8, 1, -listY - 6),
		CanvasSize = UDim2.fromOffset(0, #values * 26 + 4),
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Sub,
		ScrollBarImageTransparency = 0.6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 46,
	}, panel)
	panel.Size = UDim2.fromOffset(176, listY + listHeight)

	local rows = {}

	local function paintRows()
		for index, entry in ipairs(rows) do
			local selected = hasValue(entry.value)
			entry.frame.BackgroundColor3 = selected and Theme.Accent or Theme.Panel
			entry.frame.BackgroundTransparency = selected and 0.75 or 1
			entry.label.TextColor3 = selected and Theme.Text or Theme.Sub
			if entry.check then
				entry.check.Visible = selected
			end
		end
	end

	local function onPick(option)
		if multi then
			local found = nil
			for index, entry in ipairs(value) do
				if entry == option then
					found = index
					break
				end
			end
			if found then
				table.remove(value, found)
			else
				table.insert(value, option)
			end
			el.Value = value
			if flag then
				win.flags[flag] = value
			end
			display()
			paintRows()
			if type(opts.Changed) == "function" then
				local ok, err = pcall(opts.Changed, value)
				if not ok then
					warnErr("Dropdown " .. tostring(opts.Name), err)
				end
			end
		else
			value = option
			el.Value = value
			if flag then
				win.flags[flag] = value
			end
			display()
			paintRows()
			win:_closePopup()
			if type(opts.Changed) == "function" then
				local ok, err = pcall(opts.Changed, value)
				if not ok then
					warnErr("Dropdown " .. tostring(opts.Name), err)
				end
			end
		end
	end

	for index, option in ipairs(values) do
		local optionRow = Util.new("TextButton", {
			Name = "Option_" .. option,
			BackgroundColor3 = Theme.Panel,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(4, 4 + (index - 1) * 26),
			Size = UDim2.new(1, -8, 0, 24),
			Text = "",
			AutoButtonColor = false,
			ZIndex = 47,
		}, list)
		Util.corner(optionRow, 5)
		local label = Util.titleLabel(optionRow, {
			Name = "OptionText",
			Text = option,
			TextSize = 10,
			TextColor3 = Theme.Sub,
			Position = UDim2.fromOffset(8, 0),
			Size = UDim2.new(1, -30, 1, 0),
			TextYAlignment = Enum.TextYAlignment.Center,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 48,
		})
		local check = Icons.draw(optionRow, "check", 12, Theme.White)
		check.Position = UDim2.new(1, -20, 0.5, -6)
		check.Visible = false
		optionRow.MouseEnter:Connect(function()
			if win._dead then
				return
			end
			Util.tween(optionRow, { BackgroundTransparency = 0.9 }, 0.1)
		end)
		optionRow.MouseLeave:Connect(function()
			if win._dead then
				return
			end
			Util.tween(optionRow, { BackgroundTransparency = hasValue(option) and 0.75 or 1 }, 0.1)
		end)
		optionRow.MouseButton1Click:Connect(function()
			if win._dead then
				return
			end
			onPick(option)
		end)
		table.insert(rows, { frame = optionRow, label = label, check = check, value = option })
	end

	if searchBox then
		searchBox:GetPropertyChangedSignal("Text"):Connect(function()
			if win._dead then
				return
			end
			local query = string.lower(tostring(searchBox.Text or ""))
			local y = 4
			for _, entry in ipairs(rows) do
				local match = query == "" or string.find(string.lower(entry.value), query, 1, true) ~= nil
				entry.frame.Visible = match
				if match then
					entry.frame.Position = UDim2.fromOffset(4, y)
					y = y + 26
				end
			end
			list.CanvasSize = UDim2.fromOffset(0, y + 4)
		end)
	end

	local function close()
		panel.Visible = false
		win:_clearPopupConn()
		win._popupClose = nil
	end

	button.MouseButton1Click:Connect(function()
		if win._dead then
			return
		end
		if panel.Visible then
			win:_closePopup()
			return
		end
		paintRows()
		win:_openPopup(panel, button, 176, panel.Size.Y.Offset, close)
		if searchBox then
			searchBox.Text = ""
			pcall(function()
				searchBox:CaptureFocus()
			end)
		end
	end)

	el.Set = Util.setter(el, function(newValue, silent)
		if multi then
			value = {}
			if type(newValue) == "table" then
				for _, entry in ipairs(newValue) do
					table.insert(value, tostring(entry))
				end
			elseif newValue ~= nil then
				table.insert(value, tostring(newValue))
			end
			el.Value = value
			if flag then
				win.flags[flag] = value
			end
		else
			value = newValue ~= nil and tostring(newValue) or nil
			el.Value = value
			if flag then
				win.flags[flag] = value
			end
		end
		display()
		paintRows()
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, value)
			if not ok then
				warnErr("Dropdown " .. tostring(opts.Name), err)
			end
		end
	end)

	el.Get = function()
		if multi then
			local copy = {}
			for _, entry in ipairs(value) do
				table.insert(copy, entry)
			end
			return copy
		end
		return value
	end

	el.Open = function(state)
		if state == false then
			win:_closePopup()
		else
			paintRows()
			win:_openPopup(panel, button, 176, panel.Size.Y.Offset, close)
		end
	end

	el._panel = panel
	display()
	paintRows()
	return el
end

-- ==========================================================================
-- Colour picker
-- ==========================================================================

function Card:ColorPicker(opts)
	opts = opts or {}
	local win = self._win
	local row = self:_row(Metrics.ROW)
	self:_rowLabel(row, opts, opts.Desc and 5 or 0, Theme.Text, 12, false)
	self:_rowDesc(row, opts, 23)

	local color = opts.Default or Theme.Accent
	local flag = opts.Flag
	local hex = Util.hex(color)
	local el = {
		Kind = "ColorPicker",
		Frame = row,
		Flag = flag,
		Value = color,
		_search = tostring(opts.Name or "") .. " " .. tostring(opts.Desc or ""),
	}
	self:_addWidget(el)

	local hexLabel = Util.titleLabel(row, {
		Name = "Hex",
		Text = hex,
		TextSize = 9,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -34, 0.5, 0),
		Size = UDim2.fromOffset(58, 14),
		ZIndex = 8,
	})
	local swatch = Util.new("TextButton", {
		Name = "Swatch",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(26, 22),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 8,
	}, row)
	Util.corner(swatch, 5)
	Util.stroke(swatch, Theme.White, 1, 0.8)

	local panel = Util.new("Frame", {
		Name = "ColorPanel",
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(184, 190),
		Visible = false,
		ZIndex = 45,
	}, win.win)
	Util.corner(panel, 8)
	Util.stroke(panel, Theme.Line, 1, 0.85)

	local sv = Util.new("Frame", {
		Name = "SaturationValue",
		BackgroundColor3 = Util.hsv(0, 1, 1),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(168, 118),
		ClipsDescendants = true,
		ZIndex = 46,
	}, panel)
	Util.corner(sv, 5)

	local whiteOverlay = Util.new("Frame", {
		Name = "White",
		BackgroundColor3 = Theme.White,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 47,
	}, sv)
	local okWhite = pcall(function()
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(Theme.White, Theme.White)
		gradient.Transparency = NumberSequence.new(0, 1)
		gradient.Parent = whiteOverlay
	end)
	if not okWhite then
		whiteOverlay.BackgroundTransparency = 0.5
	end

	local blackOverlay = Util.new("Frame", {
		Name = "Black",
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 48,
	}, sv)
	local okBlack = pcall(function()
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(Color3.fromRGB(0, 0, 0), Color3.fromRGB(0, 0, 0))
		gradient.Transparency = NumberSequence.new(1, 0)
		gradient.Rotation = 90
		gradient.Parent = blackOverlay
	end)
	if not okBlack then
		blackOverlay.BackgroundTransparency = 0.5
	end

	local svCursor = Util.new("Frame", {
		Name = "Cursor",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(10, 10),
		Position = UDim2.fromScale(1, 0),
		ZIndex = 49,
	}, sv)
	Util.corner(svCursor, 5)
	Util.stroke(svCursor, Theme.White, 2, 0)

	local hueBar = Util.new("Frame", {
		Name = "Hue",
		BackgroundColor3 = Util.hsv(0, 1, 1),
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(8, 134),
		Size = UDim2.fromOffset(168, 14),
		ClipsDescendants = true,
		ZIndex = 46,
	}, panel)
	Util.corner(hueBar, 4)
	pcall(function()
		local gradient = Instance.new("UIGradient")
		local stops = {}
		for step = 0, 6 do
			table.insert(stops, ColorSequenceKeypoint.new(step / 6, Util.hsv(step / 6, 1, 1)))
		end
		gradient.Color = ColorSequence.new(stops)
		gradient.Parent = hueBar
	end)
	local hueCursor = Util.new("Frame", {
		Name = "HueCursor",
		BackgroundColor3 = Theme.White,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(4, 18),
		ZIndex = 48,
	}, hueBar)
	Util.corner(hueCursor, 2)

	local readout = Util.titleLabel(panel, {
		Name = "Readout",
		Text = hex,
		TextSize = 10,
		TextColor3 = Theme.Sub,
		Position = UDim2.fromOffset(8, 158),
		Size = UDim2.fromOffset(100, 16),
		ZIndex = 47,
	})
	local done = Util.new("TextButton", {
		Name = "Done",
		BackgroundColor3 = Theme.Raised,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 156),
		Size = UDim2.fromOffset(52, 20),
		Text = "Done",
		TextColor3 = Theme.Sub,
		TextSize = 10,
		Font = Theme.FontMed,
		AutoButtonColor = false,
		ZIndex = 47,
	}, panel)
	Util.corner(done, 5)

	local hue, sat, val = Util.toHSV(color)

	local function paint(animate)
		local pure = Util.hsv(hue, 1, 1)
		sv.BackgroundColor3 = pure
		hueBar.BackgroundColor3 = pure
		local hexNow = Util.hex(color)
		hexLabel.Text = hexNow
		readout.Text = hexNow
		swatch.BackgroundColor3 = color
		svCursor.Position = UDim2.fromScale(sat, 1 - val)
		pcall(function()
			hueCursor.Position = UDim2.fromScale(hue, 0.5)
		end)
		if animate then
			Util.tween(swatch, { BackgroundColor3 = color }, 0.1)
		end
	end

	local function commit(silent)
		el.Value = color
		if flag then
			win.flags[flag] = color
		end
		paint(true)
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, color)
			if not ok then
				warnErr("ColorPicker " .. tostring(opts.Name), err)
			end
		end
	end

	local function fromHSV()
		color = Util.hsv(hue, sat, val)
	end

	local svDragging = false
	local hueDragging = false

	local function pointOn(frame, input)
		local x, y, w, h = 0, 0, 0, 0
		pcall(function()
			x = frame.AbsolutePosition.X
			y = frame.AbsolutePosition.Y
			w = frame.AbsoluteSize.X
			h = frame.AbsoluteSize.Y
		end)
		if w <= 0 or h <= 0 then
			return nil
		end
		return Util.clamp((input.Position.X - x) / w, 0, 1), Util.clamp((input.Position.Y - y) / h, 0, 1)
	end

	sv.InputBegan:Connect(function(input)
		if win._dead then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			svDragging = true
			local sx, sy = pointOn(sv, input)
			if sx then
				sat, val = sx, 1 - sy
				fromHSV()
				commit(false)
			end
		end
	end)
	hueBar.InputBegan:Connect(function(input)
		if win._dead then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			hueDragging = true
			local sx = pointOn(hueBar, input)
			if sx then
				hue = sx
				fromHSV()
				commit(false)
			end
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if win._dead then
			return
		end
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseMovement and kind ~= Enum.UserInputType.Touch then
			return
		end
		if svDragging then
			local sx, sy = pointOn(sv, input)
			if sx then
				sat, val = sx, 1 - sy
				fromHSV()
				commit(false)
			end
		elseif hueDragging then
			local sx = pointOn(hueBar, input)
			if sx then
				hue = sx
				fromHSV()
				commit(false)
			end
		end
	end)
	UIS.InputEnded:Connect(function(input)
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			svDragging = false
			hueDragging = false
		end
	end)

	local function close()
		panel.Visible = false
		win:_clearPopupConn()
		win._popupClose = nil
	end

	swatch.MouseButton1Click:Connect(function()
		if win._dead then
			return
		end
		if panel.Visible then
			win:_closePopup()
			return
		end
		paint(false)
		win:_openPopup(panel, swatch, 184, 190, close)
	end)
	done.MouseButton1Click:Connect(function()
		if not win._dead then
			win:_closePopup()
		end
	end)

	el.Set = Util.setter(el, function(newColor, silent)
		if typeof(newColor) == "Color3" then
			color = newColor
		end
		hue, sat, val = Util.toHSV(color)
		paint(false)
		el.Value = color
		if flag then
			win.flags[flag] = color
		end
		if not silent and type(opts.Changed) == "function" then
			local ok, err = pcall(opts.Changed, color)
			if not ok then
				warnErr("ColorPicker " .. tostring(opts.Name), err)
			end
		end
	end)
	el.Get = function()
		return color
	end
	el._panel = panel

	paint(false)
	return el
end
-- ==========================================================================
-- Categories
-- ==========================================================================

local Category = {}
Category.__index = Category

function Window:GetCategory(name)
	if name == nil then
		return nil
	end
	local direct = self._categoryByName[tostring(name)]
	if direct then
		return direct
	end
	local lower = string.lower(tostring(name))
	for _, cat in ipairs(self._categories) do
		if string.lower(cat.Name) == lower then
			return cat
		end
	end
	return nil
end

function Window:_createCategory(name, icon)
	name = tostring(name or "Category")
	local cat = setmetatable({}, Category)
	cat._win = self
	cat.Name = name
	cat.Icon = icon or "settings"

	cat._cards = {}
	cat._page = Util.new("Frame", {
		Name = "Page_" .. name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 0),
		Visible = false,
		ZIndex = 5,
	}, self.content)

	local button = Util.new("TextButton", {
		Name = "Category_" .. name,
		BackgroundColor3 = Theme.Accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.fromOffset(Metrics.SIDEBAR - 20, 28),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 8,
	}, self.categoryList)
	Util.corner(button, 7)
	cat._button = button

	cat._bar = Util.new("Frame", {
		Name = "ActiveBar",
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 6),
		Size = UDim2.fromOffset(3, 16),
		Visible = false,
		ZIndex = 9,
	}, button)
	Util.corner(cat._bar, 2)

	local iconHolder = Icons.draw(button, cat.Icon, 15, Theme.Sub)
	iconHolder.Position = UDim2.fromOffset(11, 6)
	cat._icon = iconHolder
	cat._label = Util.titleLabel(button, {
		Name = "CategoryName",
		Text = name,
		Font = Theme.FontMed,
		TextSize = 11,
		TextColor3 = Theme.Sub,
		Position = UDim2.fromOffset(34, 0),
		Size = UDim2.new(1, -38, 1, 0),
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 9,
	})

	local chip = Util.new("TextButton", {
		Name = "Chip_" .. name,
		BackgroundColor3 = Theme.Raised,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(96, 44),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 9,
	}, self.chipList)
	Util.corner(chip, 8)
	cat._chip = chip
	cat._chipIcon = Icons.draw(chip, cat.Icon, 13, Theme.Sub)
	cat._chipIcon.Position = UDim2.fromOffset(10, 15)
	cat._chipLabel = Util.titleLabel(chip, {
		Name = "ChipName",
		Text = name,
		Font = Theme.FontMed,
		TextSize = 11,
		TextColor3 = Theme.Sub,
		Position = UDim2.fromOffset(30, 0),
		Size = UDim2.new(1, -34, 1, 0),
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 10,
	})
	cat._chipWidth = 30 + Util.measure(name, 11) + 16

	local function choose()
		if not self._dead then
			self:_selectCategory(cat.Name)
		end
	end
	button.MouseButton1Click:Connect(choose)
	chip.MouseButton1Click:Connect(choose)

	button.MouseEnter:Connect(function()
		if self._dead or self._active == cat then
			return
		end
		Util.tween(button, { BackgroundTransparency = 0.9 }, 0.12)
	end)
	button.MouseLeave:Connect(function()
		if self._dead or self._active == cat then
			return
		end
		Util.tween(button, { BackgroundTransparency = 1 }, 0.12)
	end)

	table.insert(self._categories, cat)
	self._categoryByName[name] = cat
	self:_layoutSidebar()
	self:_layoutChips()
	return cat
end

function Window:CreateCategory(name, icon)
	return self:_createCategory(name, icon)
end

function Window:_createDefaultCategories()
	local defaults = {
		{ "Combat", "sword" },
		{ "Rage", "flame" },
		{ "Farm", "sprout" },
		{ "Movement", "run" },
		{ "Visuals", "eye" },
		{ "Teleport", "bolt" },
		{ "Player", "user" },
		{ "Utility", "sliders" },
		{ "Settings", "gear" },
	}
	for _, entry in ipairs(defaults) do
		self:_createCategory(entry[1], entry[2])
	end
end

function Window:_refreshSidebar()
	for _, cat in ipairs(self._categories) do
		local active = cat == self._active
		if cat._button then
			cat._button.BackgroundTransparency = active and 0.82 or 1
			cat._bar.Visible = active
			cat._label.TextColor3 = active and Theme.Text or Theme.Sub
			Icons.paint(cat._icon, active and Theme.White or Theme.Sub)
		end
		if cat._chip then
			cat._chip.BackgroundColor3 = active and Theme.Accent or Theme.Raised
			cat._chip.BackgroundTransparency = active and 0 or 0.4
			cat._chipLabel.TextColor3 = active and Theme.White or Theme.Sub
			Icons.paint(cat._chipIcon, active and Theme.White or Theme.Sub)
		end
	end
end

function Window:_selectCategory(name, silent)
	local cat = self:GetCategory(name)
	if not cat or self._dead then
		return
	end
	self._active = cat
	if self._search ~= "" then
		self._search = ""
		if self.searchInput then
			self.searchInput.Text = ""
		end
	end
	for _, item in ipairs(self._categories) do
		item._page.Visible = (item == cat)
	end
	self.searchPage.Visible = false
	self:_refreshSidebar()
	self:_stackActivePage()
	self:_scrollToTop()
end

function Category:CreateCard(opts)
	local card = Card.new(self, opts)
	self._win:_stackActivePage()
	return card
end

function Category:Feature(opts)
	if not self._featureCard then
		self._featureCard = Card.new(self, { Title = "" })
	end
	local el = self._featureCard:FeatureRow(opts)
	self._win:_stackActivePage()
	return el
end

function Category:GetName()
	return self.Name
end

function Category:Select()
	self._win:_selectCategory(self.Name)
end

-- ==========================================================================
-- Search across categories
-- ==========================================================================

function Window:_clearSearchEntries()
	for _, entry in ipairs(self._searchEntries) do
		if entry.frame and entry.frame.Parent then
			pcall(function()
				entry.frame:Destroy()
			end)
		end
	end
	self._searchEntries = {}
end

function Window:_stackSearch()
	if not self.searchPage then
		return 0
	end
	local y = Metrics.PAD
	for _, entry in ipairs(self._searchEntries) do
		entry.frame.Position = UDim2.fromOffset(Metrics.PAD, y)
		if entry.card then
			entry.frame.Size = UDim2.new(1, -Metrics.PAD * 2, 0, entry.h)
		else
			entry.frame.Size = UDim2.new(1, -Metrics.PAD * 2, 0, entry.h)
		end
		y = y + entry.h + (entry.card and Metrics.CARD_GAP or 6)
	end
	self.searchPage.Size = UDim2.new(1, 0, 0, y)
	self.content.CanvasSize = UDim2.fromOffset(0, math.max(y, 1))
	return y
end

function Window:_applySearch()
	if self._dead then
		return
	end
	local query = string.lower(string.gsub(tostring(self._search or ""), "^%s*(.-)%s*$", "%1"))
	if query == "" then
		self:_clearSearchEntries()
		self.searchPage.Visible = false
		for _, cat in ipairs(self._categories) do
			for _, card in ipairs(cat._cards) do
				if card.Frame.Parent ~= cat._page then
					card.Frame.Parent = cat._page
				end
			end
			cat._page.Visible = (cat == self._active)
		end
		self:_refreshSidebar()
		self:_stackActivePage()
		self:_scrollToTop()
		return
	end

	for _, cat in ipairs(self._categories) do
		cat._page.Visible = false
		for _, card in ipairs(cat._cards) do
			if card.Frame.Parent ~= cat._page then
				card.Frame.Parent = cat._page
			end
		end
	end
	self.searchPage.Visible = true
	self:_clearSearchEntries()

	local matches = 0
	for _, cat in ipairs(self._categories) do
		local found = {}
		local categoryMatch = string.find(string.lower(cat.Name), query, 1, true) ~= nil
		for _, card in ipairs(cat._cards) do
			if categoryMatch or card:_matches(query) then
				table.insert(found, card)
			end
		end
		if #found > 0 then
			local heading = Util.titleLabel(self.searchPage, {
				Name = "SearchHeading_" .. cat.Name,
				Text = string.upper(cat.Name),
				Font = Theme.FontBold,
				TextSize = 10,
				TextColor3 = Theme.Accent,
				Position = UDim2.fromOffset(Metrics.PAD, 0),
				Size = UDim2.new(1, -Metrics.PAD * 2, 0, 16),
				ZIndex = 6,
			})
			table.insert(self._searchEntries, { frame = heading, h = 16, card = false })
			for _, card in ipairs(found) do
				card.Frame.Parent = self.searchPage
				table.insert(self._searchEntries, { frame = card.Frame, h = card._h, card = true })
				matches = matches + 1
			end
		end
	end

	if matches == 0 then
		local empty = Util.titleLabel(self.searchPage, {
			Name = "NoResults",
			Text = "No features match \"" .. tostring(self._search) .. "\"",
			TextSize = 11,
			TextColor3 = Theme.Muted,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(0, 20),
			Size = UDim2.new(1, 0, 0, 40),
			ZIndex = 6,
		})
		table.insert(self._searchEntries, { frame = empty, h = 40, card = false })
	end
	self:_stackSearch()
	self:_scrollToTop()
end

-- ==========================================================================
-- Config values and the Config API
-- ==========================================================================

local function typeName(value)
	if typeof then
		local ok, name = pcall(typeof, value)
		if ok then
			return name
		end
	end
	return type(value)
end

local function encodeValue(value)
	if value == nil then
		return { __type = "None" }
	end
	local kind = typeName(value)
	if kind == "Color3" then
		return {
			__type = "Color3",
			r = Util.round(value.R * 255),
			g = Util.round(value.G * 255),
			b = Util.round(value.B * 255),
		}
	end
	if kind == "EnumItem" then
		local text = tostring(value)
		local enumName = string.match(text, "Enum%.([%w_]+)%.")
		if not enumName and value.EnumType then
			enumName = string.match(tostring(value.EnumType), "Enum%.([%w_]+)")
		end
		return { __type = "Enum", enum = enumName, name = value.Name }
	end
	if kind == "table" then
		local list = {}
		for _, item in ipairs(value) do
			table.insert(list, encodeValue(item))
		end
		return { __type = "Array", value = list }
	end
	if kind == "boolean" or kind == "number" or kind == "string" then
		return value
	end
	return { __type = "None" }
end

local function decodeValue(value)
	if type(value) ~= "table" then
		return value
	end
	local kind = value.__type
	if kind == "None" then
		return nil
	elseif kind == "Color3" then
		return Color3.fromRGB(tonumber(value.r) or 0, tonumber(value.g) or 0, tonumber(value.b) or 0)
	elseif kind == "Enum" then
		if not value.enum or not value.name then
			return nil
		end
		local ok, item = pcall(function()
			return Enum[value.enum][value.name]
		end)
		if ok then
			return item
		end
		return nil
	elseif kind == "Array" then
		local list = {}
		for _, item in ipairs(value.value or {}) do
			table.insert(list, decodeValue(item))
		end
		return list
	end
	return value
end

local Config = {}
Config.__index = Config

function Config.new(win)
	return setmetatable({ _win = win }, Config)
end

function Config:Save()
	local data = {
		__type = "FIASConfig",
		Version = 1,
		Flags = {},
		Window = {
			x = self._win._ox,
			y = self._win._oy,
			w = self._win._dw,
			h = self._win._dh,
			phone = self._win._phone == true,
		},
	}
	for flag, value in pairs(self._win.flags) do
		data.Flags[flag] = encodeValue(value)
	end
	self._win._lastConfig = data
	return data
end

function Config:Load(cfg)
	if type(cfg) == "string" then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(cfg)
		end)
		if ok and type(decoded) == "table" then
			cfg = decoded
		end
	end
	if type(cfg) ~= "table" then
		return 0
	end
	local flags = cfg.Flags or cfg.flags or cfg
	local applied = 0
	for flag, raw in pairs(flags) do
		if flag ~= "__type" and flag ~= "Version" and flag ~= "Window" and flag ~= "Flags" then
			local el = self._win._flagMap and self._win._flagMap[flag]
			if el and el.Set then
				el.Set(decodeValue(raw), false)
				applied = applied + 1
			end
		end
	end
	local window = cfg.Window or cfg.window
	if type(window) == "table" then
		if tonumber(window.x) then
			self._win._ox = tonumber(window.x)
		end
		if tonumber(window.y) then
			self._win._oy = tonumber(window.y)
		end
		if tonumber(window.w) then
			self._win._dw = tonumber(window.w)
		end
		if tonumber(window.h) then
			self._win._dh = tonumber(window.h)
		end
		self._win:_applyLayout()
	end
	return applied
end

function Config:Restore()
	local count = 0
	for _, el in ipairs(self._win._widgets) do
		if el._hasDefault and el.Set then
			el.Set(Util.copy(el._default), false)
			count = count + 1
		end
	end
	return count
end

function Config:Print()
	local data = self:Save()
	local ok, text = pcall(function()
		return HttpService:JSONEncode(data)
	end)
	if not ok or type(text) ~= "string" then
		text = "{}"
	end
	local copied = false
	if setclipboard then
		copied = pcall(setclipboard, text)
	end
	print("[FightSchoolUI] Config for " .. tostring(self._win.Title) .. (copied and " (copied to the clipboard)" or "") .. ":")
	print(text)
	if self._win.Notify then
		self._win:Notify({ Title = "Config", Content = copied and "Copied to the clipboard." or "Printed to the console.", Type = "success" })
	end
	return data
end

function Window:SaveConfig()
	return self.Config:Save()
end

function Window:LoadConfig(cfg)
	return self.Config:Load(cfg)
end

function Window:RestoreDefaults()
	return self.Config:Restore()
end

function Window:PrintConfig()
	return self.Config:Print()
end

function Window:GetFlag(flag)
	return self.flags[flag]
end

function Window:SetFlag(flag, value)
	local el = self._flagMap and self._flagMap[flag]
	if el and el.Set then
		el.Set(value, false)
	else
		self.flags[flag] = value
	end
end

function Window:GetKeybinds()
	local list = {}
	for _, entry in ipairs(self._keybinds or {}) do
		table.insert(list, entry)
	end
	return list
end

-- ==========================================================================
-- Layout memory
-- ==========================================================================

function Window:_splitLayoutPath()
	return tostring(self._configFolder) .. "/layout.json"
end

function Window:_saveLayout()
	local data = {
		x = self._ox,
		y = self._oy,
		w = self._dw,
		h = self._dh,
		phone = self._phone == true,
	}
	ENV.FightSchoolUILayout = data
	pcall(function()
		if makefolder and isfolder and not isfolder(tostring(self._configFolder)) then
			makefolder(tostring(self._configFolder))
		end
		if writefile then
			writefile(self:_splitLayoutPath(), HttpService:JSONEncode(data))
		end
	end)
end

function Window:_loadLayout()
	local data = rawget(ENV, "FightSchoolUILayout")
	if type(data) ~= "table" then
		local ok, decoded = pcall(function()
			if readfile and isfile and isfile(tostring(self._configFolder) .. "/layout.json") then
				return HttpService:JSONDecode(readfile(tostring(self._configFolder) .. "/layout.json"))
			end
			return nil
		end)
		if ok and type(decoded) == "table" then
			data = decoded
		end
	end
	if type(data) ~= "table" then
		return
	end
	local vp = Metrics.viewport()
	local phone = vp.X < 760
	if (data.phone == true) ~= phone then
		return
	end
	if tonumber(data.w) then
		self._dw = tonumber(data.w)
	end
	if tonumber(data.h) then
		self._dh = tonumber(data.h)
	end
	if tonumber(data.x) then
		self._ox = tonumber(data.x)
	end
	if tonumber(data.y) then
		self._oy = tonumber(data.y)
	end
	self._phone = phone
end

-- ==========================================================================
-- Live status, visibility and the hide key
-- ==========================================================================

function Window:_updateStatus()
	if self._dead then
		return
	end
	local ping = 0
	pcall(function()
		local stats = game:GetService("Stats")
		ping = stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	local players = 0
	pcall(function()
		players = #Players:GetPlayers()
	end)
	local fps = math.floor((self._fps or 60) + 0.5)
	if self.fpsLabel then
		self.fpsLabel.Text = "FPS " .. tostring(fps)
	end
	if self.pingLabel then
		self.pingLabel.Text = "Ping " .. tostring(math.floor(ping + 0.5))
	end
	if self.playersLabel then
		self.playersLabel.Text = "Players " .. tostring(players)
	end
end

function Window:_startLoops()
	self._fps = 60
	self._frameCount = 0
	local ok, conn = pcall(function()
		return RunService.Heartbeat:Connect(function()
			if not self._dead then
				self._frameCount = (self._frameCount or 0) + 1
			end
		end)
	end)
	if ok and conn then
		table.insert(self._conns, conn)
	end

	task.spawn(function()
		while not self._dead do
			if (self._frameCount or 0) > 0 then
				self._fps = self._frameCount
				self._frameCount = 0
			end
			self:_updateStatus()
			task.wait(1)
		end
	end)

	pcall(function()
		local camera = workspace.CurrentCamera
		if camera then
			table.insert(self._conns, camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				if not self._dead then
					self:_applyLayout()
				end
			end))
		end
	end)
	self:_updateStatus()
end

function Window:_bindGlobalKeys()
	local conn = UIS.InputBegan:Connect(function(input)
		if self._dead or self._confirm then
			return
		end
		local focused = false
		pcall(function()
			focused = UIS:GetFocusedTextBox() ~= nil
		end)
		if not focused and self._toggleKey and input.KeyCode == self._toggleKey then
			self:SetVisible(not self._visible)
			if self._visible then
				self:Log("Window shown")
			end
			return
		end
		if focused then
			return
		end
		if self._binding then
			return
		end
		for _, entry in ipairs(self._keybinds or {}) do
			local bound = entry.Get and entry.Get() or nil
			if bound ~= nil and (bound == input.KeyCode or bound == input.UserInputType) then
				if type(entry.OnPressed) == "function" then
					pcall(entry.OnPressed)
				end
			end
		end
	end)
	table.insert(self._conns, conn)
end

function Window:SetVisible(state)
	state = state ~= false
	if self._dead then
		return
	end
	self._visible = state
	if self.win then
		self.win.Visible = state
	end
	if self.shadow then
		self.shadow.Visible = state
	end
	if self.blur then
		pcall(function()
			self.blur.Enabled = state and self._blurEnabled ~= false
		end)
	end
	if self.restoreButton then
		self.restoreButton.Visible = not state
	end
	if not state then
		self:_closePopup()
	end
end

function Window:IsVisible()
	return self._visible == true
end

function Window:SetScale(multiplier)
	self._scaleMul = Util.clamp(tonumber(multiplier) or 1, 0.7, 1.5)
	self:_applyLayout()
	return self._scaleMul
end

function Window:GetScale()
	return self._scaleMul or 1
end

function Window:SetBlur(state)
	self._blurEnabled = state ~= false
	if self.blur then
		pcall(function()
			self.blur.Enabled = self._blurEnabled and self._visible ~= false
		end)
	end
	return self._blurEnabled
end

function Window:SetConsoleButton(state)
	if self.consoleButton then
		self.consoleButton.Visible = state ~= false
	end
end

function Window:CreateCard(categoryName, opts)
	local cat = self:GetCategory(categoryName)
	if not cat then
		cat = self:_createCategory(categoryName)
	end
	return cat:CreateCard(opts)
end

-- ==========================================================================
-- Overlap check
-- ==========================================================================

function Window:CheckOverlaps(vp)
	if vp == nil then
		vp = Metrics.viewport()
	elseif type(vp) == "table" and vp.X then
		vp = Vector2.new(vp.X, vp.Y or 0)
	end
	local geom = Metrics.geometry(self._dw, self._dh, vp)
	local b = geom.blocks
	local rects = {}
	local overlaps = {}

	local function add(rect)
		table.insert(rects, rect)
		return rect
	end

	local blocks = { b.header }
	if b.sidebar then
		table.insert(blocks, b.sidebar)
	end
	if b.chips then
		table.insert(blocks, b.chips)
	end
	table.insert(blocks, b.content)
	table.insert(blocks, b.status)
	for _, block in ipairs(blocks) do
		add(block)
	end

	local function clash(a, c)
		local hit = Metrics.intersect(a, c)
		if hit then
			table.insert(overlaps, a.name .. " x " .. c.name)
		end
	end

	for i = 1, #blocks do
		for j = i + 1, #blocks do
			clash(blocks[i], blocks[j])
		end
	end

	local activeCat = self._active
	if activeCat and activeCat._page then
		local y = Metrics.PAD
		local previous = nil
		for _, card in ipairs(activeCat._cards or {}) do
			local cardRect = add(Metrics.rect("Card[" .. tostring(card.Title) .. "]", b.content.x + Metrics.PAD, b.content.y + y, b.content.w - Metrics.PAD * 2, card._h))
			-- Cards scroll inside Content, so only the width and the start row
			-- must sit inside the content box. A card below the fold is clipped
			-- by the ScrollingFrame, not drawn over the status bar.
			if cardRect.x < b.content.x or cardRect.x + cardRect.w > b.content.x + b.content.w then
				table.insert(overlaps, cardRect.name .. " is outside Content width")
			end
			if cardRect.y < b.content.y + Metrics.PAD then
				table.insert(overlaps, cardRect.name .. " starts above Content")
			end
			if previous then
				clash(previous, cardRect)
			end
			previous = cardRect

			local rowPrevious = nil
			for _, row in ipairs(card._rows) do
				local rowY = cardRect.y + row.frame.Position.Y.Offset
				local rowRect = add(Metrics.rect("Row", cardRect.x + Metrics.CARD_PAD, rowY, cardRect.w - Metrics.CARD_PAD * 2, row.h))
				if rowRect.x < cardRect.x or rowRect.x + rowRect.w > cardRect.x + cardRect.w then
					table.insert(overlaps, "Row wider than " .. cardRect.name)
				end
				if rowY < cardRect.y or rowY + row.h > cardRect.y + cardRect.h then
					table.insert(overlaps, "Row taller than " .. cardRect.name)
				end
				if rowPrevious then
					clash(rowPrevious, rowRect)
				end
				rowPrevious = rowRect
			end
			y = y + card._h + Metrics.CARD_GAP
		end
	end

	local statusY = geom.dh - Metrics.STATUS
	local statusPrevious = nil
	for _, item in ipairs(self:_statusRectsFor(geom.dw, geom.phone)) do
		local rect = add(Metrics.rect(item.name, item.x, statusY, item.w, Metrics.STATUS))
		if rect.x < 0 or rect.x + rect.w > geom.dw then
			table.insert(overlaps, item.name .. " is outside StatusBar")
		end
		if statusPrevious then
			clash(statusPrevious, rect)
		end
		statusPrevious = rect
	end

	print(string.format("[FightSchoolUI] Overlap %dx%d: %d overlaps, %d rects", Util.round(vp.X), Util.round(vp.Y), #overlaps, #rects))
	for _, message in ipairs(overlaps) do
		print("  ! " .. message)
	end
	self._lastCheck = overlaps
	return overlaps
end

function Window:_selfCheck()
	for _, size in ipairs({ { 1280, 591 }, { 1920, 1080 }, { 1024, 768 }, { 375, 667 } }) do
		self:CheckOverlaps(Vector2.new(size[1], size[2]))
	end
end

-- ==========================================================================
-- Destroy and the public API
-- ==========================================================================

function Window:Destroy()
	if self._dead then
		return
	end
	self._dead = true
	self:_saveLayout()
	self:_closePopup()
	for _, conn in ipairs(self._conns) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	self._conns = {}
	if self.blur then
		pcall(function()
			self.blur:Destroy()
		end)
		self.blur = nil
	end
	if self.gui then
		pcall(function()
			self.gui:Destroy()
		end)
		self.gui = nil
	end
	if self.chevronGui then
		pcall(function()
			self.chevronGui:Destroy()
		end)
		self.chevronGui = nil
	end
	if rawget(ENV, "FightSchoolUI") == self then
		ENV.FightSchoolUI = nil
	end
end

function Window:_shutdown()
	if self._dead then
		return
	end
	self:Log("Hub unloaded", "warn")
	if type(self._unload) == "function" then
		local ok, err = pcall(self._unload)
		if not ok then
			warnErr("Unload", err)
		end
	end
	self:Destroy()
end

local Hub = {}
Hub.__index = Hub
Hub.Version = VERSION

function Hub:CreateWindow(opts)
	opts = opts or {}
	local win = setmetatable({}, Window)
	win:_init(opts)
	win.Config = Config.new(win)
	win:Log("FIAS HUB " .. tostring(win.Version) .. " ready", "success")
	win:_selfCheck()
	ENV.FightSchoolUI = win
	return win
end

function Window:SetCategory(name)
	self:_selectCategory(name)
end

function Window:GetActiveCategory()
	if self._active then
		return self._active.Name
	end
	return nil
end

ENV.FightSchoolUI_Library = Hub
return Hub
