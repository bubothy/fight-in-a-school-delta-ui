import io


def patch(path, pairs):
    s = open(path).read()
    for a, b in pairs:
        assert s.count(a) == 1, (path, a[:50], s.count(a))
        s = s.replace(a, b)
    open(path, "w").write(s)


patch("src/rp3.lua", [
    ("local LH, GUTW, TABF = 19, 46, 15", "local d\nlocal LH, GUTW, TABF = 19, 46, 15"),
])

patch("src/rp5.lua", [
    (
        "\tlocal pad = d(10)\n\tlocal wPing = R._fitPills()\n"
        "\tlocal wFps, wClock, wKey = select(2, R._fitPills())\n"
        "\twFps, wClock, wKey = wFps or 0, wClock or 0, wKey or 0",
        "\tlocal wPing, wFps, wClock, wKey = R._fitPills()",
    ),
    (
        "\t\tnavIcons[k].hl.Size = UDim2.fromOffset(isz, isz)\n\trnd(navIcons[k].hl, 999)\n",
        "\t\tnavIcons[k].hl.Size = UDim2.fromOffset(isz, isz)\n",
    ),
    (
        "local function d(n)\n\treturn math.floor(n * SC + 0.5)\nend",
        "d = function(n)\n\treturn math.floor(n * SC + 0.5)\nend",
    ),
])

s = open("src/rp5.lua").read()
tail = "R._layoutAt = function(w, h)\n\treturn doLayout(w, h)\nend"
extra = tail + """
R._placePills = function()
\tplacePills()
\tlocal function setr(name, x, y, w, h)
\t\tfor _, r in ipairs(R._rects) do
\t\t\tif r.name == name then
\t\t\t\tr.x, r.y, r.w, r.h = x, y, w, h
\t\t\tend
\t\tend
\tend
\tsetr("ping", pingPill.Position.X.Offset, pingPill.Position.Y.Offset, pingPill.Size.X.Offset, L.ph)
\tsetr("fps", fpsPill.Position.X.Offset, fpsPill.Position.Y.Offset, fpsPill.Size.X.Offset, L.ph)
\tsetr("clock", clockPill.Position.X.Offset, clockPill.Position.Y.Offset, clockPill.Size.X.Offset, L.ph)
\tsetr("key", keyPill.Position.X.Offset, keyPill.Position.Y.Offset, keyPill.Size.X.Offset, L.ph)
\treturn checkOverlaps("live", true)
end
R._check = function(tag)
\treturn checkOverlaps(tag or "live", false)
end"""
assert s.count(tail) == 1
open("src/rp5.lua", "w").write(s.replace(tail, extra))

parts = ["src/rp1.lua", "src/rp2.lua", "src/rp3.lua", "src/rp4.lua", "src/rp5.lua", "src/rp6.lua"]
out = "".join(open(p).read() for p in parts)
open("DeltaReplica.lua", "w").write(out)
print("assembled", len(out), "bytes")
