
local DW, DH = 1280, 591
local SC, OFFX, OFFY = 1, 0, 0
local TABH = 54
local L = { wx = 0, py = 0, ph = 26, rx = 0, rw = 70, gap = 12 }
d = function(n)
	return math.floor(n * SC + 0.5)
end

local function addRect(name, x, y, w, h, parent)
	R._rects[#R._rects + 1] = { name = name, x = x, y = y, w = w, h = h, parent = parent }
end
local function checkOverlaps(tag, silent)
	local bad = 0
	for i = 1, #R._rects do
		for j = i + 1, #R._rects do
			local a, b = R._rects[i], R._rects[j]
			local skip = (a.parent == b.name) or (b.parent == a.name)
			if not skip then
				local ix = math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x)
				local iy = math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
				if ix > 0 and iy > 0 then
					bad = bad + 1
					print(string.format("[DeltaReplica] OVERLAP at %s: %s / %s by %dx%d", tag, a.name, b.name, ix, iy))
				end
			end
		end
	end
	if bad == 0 and not silent then
		print(string.format("[DeltaReplica] overlaps at %s: none (%d rects)", tag, #R._rects))
	end
	return bad
end

local function placePills()
	local wPing, wFps, wClock, wKey = R._fitPills()
	local gap = L.gap
	pingPill.Position = UDim2.fromOffset(L.wx, L.py)
	fpsPill.Position = UDim2.fromOffset(L.wx + wPing + gap, L.py)
	local rightW = wClock + gap + wKey
	local rightX = L.rx + L.rw - rightW
	local leftEnd = L.wx + wPing + gap + wFps
	local ry = L.py
	if leftEnd + gap > rightX then
		ry = L.py - (L.ph + d(8))
	end
	clockPill.Position = UDim2.fromOffset(rightX, ry)
	keyPill.Position = UDim2.fromOffset(rightX + wClock + gap, ry)
	L.pillRightY = ry
end

local function doLayout(vpx, vpy)
	local cam = workspace.CurrentCamera
	local vp = Vector2.new(vpx or (cam and cam.ViewportSize.X) or DW, vpy or (cam and cam.ViewportSize.Y) or DH)
	local compact = vp.X < 760
	SC = math.min(vp.X / DW, vp.Y / DH) * (R._scale or 1)
	if compact then SC = math.max(SC, 0.42) end
	if SC <= 0 then SC = 1 end
	OFFX = math.floor((vp.X - DW * SC) / 2)
	OFFY = math.floor((vp.Y - DH * SC) / 2)
	local function v(x, cx)
		return compact and cx or d(x)
	end
	R._rects = {}

	local rw = v(70, 40)
	local ww = compact and (vp.X - math.floor(vp.X * 0.06) - rw - 6) or d(1030)
	local wh = compact and math.min(math.floor(vp.Y * 0.6), 430) or d(415)
	local wx = compact and math.floor(vp.X * 0.03) or (OFFX + d(90))
	local wy = compact and math.floor((vp.Y - wh) / 2 + 16) or (OFFY + d(160))
	local rx = compact and (wx + ww + 6) or (wx + ww + d(8))
	TABH = v(54, 40)

	win.Position = UDim2.fromOffset(wx, wy)
	win.Size = UDim2.fromOffset(ww, wh)

	-- Top bar
	local topH, xd, hd, nw, tgap = v(62, 46), v(60, 44), v(68, 46), v(284, 176), v(8, 8)
	local total = xd + tgap + hd + tgap + nw
	local topX, topY = math.floor((vp.X - total) / 2), v(14, 16)
	top.Position = UDim2.fromOffset(topX, topY)
	top.Size = UDim2.fromOffset(total, topH)
	closePill.Position = UDim2.fromOffset(0, 0)
	closePill.Size = UDim2.fromOffset(xd, topH)
	closeBtn.Size = UDim2.fromOffset(xd, topH)
	homeBtn.Position = UDim2.fromOffset(xd + tgap, 0)
	homeBtn.Size = UDim2.fromOffset(hd, topH)
	local hsz = v(24, 20)
	homeIcon.Size = UDim2.fromOffset(hsz, hsz)
	navPill.Position = UDim2.fromOffset(xd + tgap + hd + tgap, 0)
	navPill.Size = UDim2.fromOffset(nw, topH)
	local step = math.floor(nw / 4)
	local isz = math.min(step, topH) - v(6, 4)
	for i, k in ipairs(navKeys) do
		local b = navIcons[k].frame
		b.Position = UDim2.fromOffset((i - 1) * step + math.floor((step - isz) / 2), math.floor((topH - isz) / 2))
		b.Size = UDim2.fromOffset(isz, isz)
		navIcons[k].hl.Size = UDim2.fromOffset(isz, isz)
	end
	addRect("close", topX, topY, xd, topH)
	addRect("home", topX + xd + tgap, topY, hd, topH)
	addRect("nav", topX + xd + tgap + hd + tgap, topY, nw, topH)

	-- Pills
	local ph = v(26, 24)
	leftPills.Position = UDim2.fromOffset(0, 0)
	leftPills.Size = UDim2.fromScale(1, 1)
	rightPills.Position = UDim2.fromOffset(0, 0)
	rightPills.Size = UDim2.fromScale(1, 1)
	local fs = v(12, 10)
	for _, l in ipairs({ pingLabel, fpsLabel, clockLabel, keyLabel }) do
		l.TextSize = fs
	end
	for _, p in ipairs({ pingPill, fpsPill, clockPill, keyPill }) do
		p.Size = UDim2.fromOffset(p.Size.X.Offset, ph)
	end
	L = { wx = wx, py = wy - ph - v(6, 8), ph = ph, rx = rx, rw = rw, gap = v(12, 10) }
	placePills()

	-- Window contents
	local addSz = v(44, 36)
	addTab.Size = UDim2.fromOffset(addSz, addSz)
	addTab.Position = UDim2.fromOffset(ww - addSz - v(12, 10), v(16, 10))
	strip.Position = UDim2.fromOffset(v(10, 8), v(13, 8))
	strip.Size = UDim2.fromOffset(ww - v(10, 8) - addSz - v(26, 22), TABH)

	local bh = v(45, 40)
	local gap13 = v(13, 8)
	local bw = { v(146, 96), v(115, 74), v(128, 78) }
	local clipW = d(24) + v(18, 16) + d(8) + tw("Execute clipboard", v(14, 12)) + d(24)
	local twoRows = false
	local rowW = bw[1] + gap13 + bw[2] + gap13 + bw[3]
	if rowW + gap13 + clipW > ww - v(26, 20) - v(30, 10) then
		twoRows = true
	end
	local bottomH = twoRows and (bh * 2 + v(8, 6)) or bh
	local bottomY = wh - v(12, 10) - bottomH
	bottom.Position = UDim2.fromOffset(v(13, 10), bottomY)
	bottom.Size = UDim2.fromOffset(ww - v(26, 20), bottomH)
	R._bottomH = bottomH

	local function fitBtn(b, ic, lbl, w, h, x, y)
		b.Size = UDim2.fromOffset(w, h)
		b.Position = UDim2.fromOffset(x, y)
		lbl.TextSize = v(14, 12)
		local isz = v(18, 16)
		local textW = math.min(tw(lbl.Text, lbl.TextSize), w - (isz + d(8) + d(20)))
		local contentW = isz + d(8) + textW
		local x0 = math.max(d(8), math.floor((w - contentW) / 2))
		ic.Position = UDim2.fromOffset(x0, math.floor((h - isz) / 2))
		ic.Size = UDim2.fromOffset(isz, isz)
		lbl.Position = UDim2.fromOffset(x0 + isz + d(8), 0)
		lbl.Size = UDim2.fromOffset(math.max(d(10), w - (x0 + isz + d(8)) - d(8)), h)
	end
	fitBtn(execBtn, execIc, execLbl, bw[1], bh, 0, 0)
	fitBtn(clearBtn, clearIc, clearLbl, bw[2], bh, bw[1] + gap13, 0)
	fitBtn(pasteBtn, pasteIc, pasteLbl, bw[3], bh, bw[1] + bw[2] + gap13 * 2, 0)
	if twoRows then
		fitBtn(clipBtn, clipIc, clipLbl, clipW, bh, bottom.Size.X.Offset - clipW, bh + v(8, 6))
	else
		fitBtn(clipBtn, clipIc, clipLbl, clipW, bh, bottom.Size.X.Offset - v(30, 10) - clipW, 0)
	end

	local statusH = v(18, 16)
	local statusY = bottomY - v(8, 6) - statusH
	status.Position = UDim2.fromOffset(v(13, 10), statusY)
	status.Size = UDim2.fromOffset(ww - v(26, 20), statusH)
	status.TextSize = v(12, 10)

	GUTW = math.max(v(46, 32), 22)
	TABF = v(15, 11)
	LH = TABF + 4
	local codeY = v(84, 56)
	local codeH = math.max(v(60, 50), statusY - v(8, 6) - codeY)
	code.Position = UDim2.fromOffset(v(14, 10), codeY)
	code.Size = UDim2.fromOffset(ww - v(28, 20), codeH)
	panel.Position = code.Position
	panel.Size = code.Size
	body.Size = UDim2.new(1, 0, 0, 0)
	gutter.Position = UDim2.fromOffset(v(14, 8), 0)
	gutter.Size = UDim2.fromOffset(GUTW, 0)
	box.Position = UDim2.fromOffset(v(14, 8) + GUTW + d(12), 0)
	box.TextSize = TABF
	refresh()

	-- Rail
	local chevSz = v(44, 36)
	rail.Position = UDim2.fromOffset(rx, wy)
	rail.Size = UDim2.fromOffset(rw, wh)
	railAdd.Size = UDim2.fromOffset(chevSz, chevSz)
	railAdd.Position = UDim2.fromOffset(math.floor((rw - chevSz) / 2), v(10, 10))
	railChev.Size = UDim2.fromOffset(chevSz, chevSz)
	railChev.Position = UDim2.fromOffset(math.floor((rw - chevSz) / 2), math.floor(wh / 2 - chevSz / 2))

	local fabSz = v(56, 50)
	fab.Size = UDim2.fromOffset(fabSz, fabSz)
	fab.Position = UDim2.fromOffset(OFFX + d(18), math.min(vp.Y - fabSz - 12, OFFY + DH * SC - d(84)))

	rebuild()

	-- Rect table for the overlap check (stage pixels).
	local pw, pf = pingPill.Size.X.Offset, fpsPill.Size.X.Offset
	local pc, pkk = clockPill.Size.X.Offset, keyPill.Size.X.Offset
	addRect("ping", pingPill.Position.X.Offset, L.py, pw, ph)
	addRect("fps", fpsPill.Position.X.Offset, L.py, pf, ph)
	addRect("clock", clockPill.Position.X.Offset, L.pillRightY, pc, ph)
	addRect("key", keyPill.Position.X.Offset, L.pillRightY, pkk, ph)
	addRect("win", wx, wy, ww, wh)
	addRect("addTab", wx + addTab.Position.X.Offset, wy + addTab.Position.Y.Offset, addSz, addSz, "win")
	addRect("tabs", wx + strip.Position.X.Offset, wy + strip.Position.Y.Offset, strip.Size.X.Offset, TABH, "win")
	addRect("editor", wx + code.Position.X.Offset, wy + code.Position.Y.Offset, code.Size.X.Offset, codeH, "win")
	addRect("console", wx + status.Position.X.Offset, wy + statusY, ww - v(26, 20), statusH, "win")
	addRect("exec", wx + v(13, 10), wy + bottomY, bw[1], bh, "win")
	addRect("clear", wx + v(13, 10) + bw[1] + gap13, wy + bottomY, bw[2], bh, "win")
	addRect("paste", wx + v(13, 10) + bw[1] + bw[2] + gap13 * 2, wy + bottomY, bw[3], bh, "win")
	local clipX = wx + v(13, 10) + clipBtn.Position.X.Offset
	local clipY = wy + bottomY + clipBtn.Position.Y.Offset
	addRect("clip", clipX, clipY, clipW, bh, "win")
	addRect("rail", rx, wy, rw, wh)
	addRect("railAdd", rx + railAdd.Position.X.Offset, wy + railAdd.Position.Y.Offset, chevSz, chevSz, "rail")
	addRect("railChev", rx + railChev.Position.X.Offset, wy + railChev.Position.Y.Offset, chevSz, chevSz, "rail")

	local tag = string.format("%dx%d", math.floor(vp.X), math.floor(vp.Y))
	R._bounds = { x = wx, y = wy, w = ww, h = wh, railX = rx, railW = rw, tabH = TABH, btnH = bh, compact = compact }
	print(string.format("[DeltaReplica] %s -> window %dx%d at %d,%d | rail %dx%d at %d | tab h=%d | buttons h=%d",
		tag, ww, wh, wx, wy, rw, wh, rx, TABH, bh))
	checkOverlaps(tag, vpx ~= nil)
	return tag
end

R._layout = function()
	return doLayout()
end
R._layoutAt = function(w, h)
	return doLayout(w, h)
end
R._placePills = function()
	placePills()
	local function setr(name, x, y, w, h)
		for _, r in ipairs(R._rects) do
			if r.name == name then
				r.x, r.y, r.w, r.h = x, y, w, h
			end
		end
	end
	setr("ping", pingPill.Position.X.Offset, pingPill.Position.Y.Offset, pingPill.Size.X.Offset, L.ph)
	setr("fps", fpsPill.Position.X.Offset, fpsPill.Position.Y.Offset, fpsPill.Size.X.Offset, L.ph)
	setr("clock", clockPill.Position.X.Offset, clockPill.Position.Y.Offset, clockPill.Size.X.Offset, L.ph)
	setr("key", keyPill.Position.X.Offset, keyPill.Position.Y.Offset, keyPill.Size.X.Offset, L.ph)
	return checkOverlaps("live", true)
end
R._check = function(tag)
	return checkOverlaps(tag or "live", false)
end
