--[[--
Every picture is drawn from shapes at run time; there are no image files.
Pictures use a 100 x 100 unit canvas, so they are sharp at any size.
--]]

local Blitbuffer = require("ffi/blitbuffer")

local Art = { color = false }
local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

-- Colors: red, green, blue for color screens; a grey level for black & white.
local pal = {
    black = { 20, 20, 24, 0 }, white = { 255, 255, 255, 255 }, paper = { 250, 244, 226, 255 },
    light = { 226, 222, 210, 221 }, grey = { 150, 150, 155, 170 }, dark = { 80, 82, 92, 85 },
    red = { 200, 42, 48, 68 }, blue = { 40, 84, 170, 85 }, green = { 44, 128, 72, 102 },
    gold = { 232, 178, 40, 187 }, brown = { 132, 82, 42, 102 }, tan = { 208, 164, 108, 187 },
    purple = { 120, 60, 150, 85 }, teal = { 30, 140, 145, 119 }, orange = { 232, 120, 36, 153 },
    pink = { 236, 150, 160, 204 }, sky = { 168, 208, 236, 238 }, night = { 34, 44, 92, 51 },
    steel = { 160, 176, 192, 187 }, cream = { 246, 232, 200, 238 }, leaf = { 96, 170, 84, 153 },
    skin1 = { 255, 224, 196, 255 }, skin2 = { 240, 194, 150, 238 }, skin3 = { 206, 148, 100, 204 },
    skin4 = { 156, 100, 64, 170 }, skin5 = { 108, 68, 46, 136 },
    select = { 255, 214, 80, 204 },
}
Art.pal = pal
local K = pal.black

function Art.paint(bb, x, y, w, h, c)
    if w <= 0 or h <= 0 then return end
    if Art.color then
        if not c.rgb then c.rgb = Blitbuffer.ColorRGB32(c[1], c[2], c[3], 0xFF) end
        bb:paintRectRGB32(x, y, w, h, c.rgb)
    else
        if not c.y8 then c.y8 = Blitbuffer.Color8(c[4]) end
        bb:paintRect(x, y, w, h, c.y8)
    end
end
local paint = Art.paint

-- A pen maps the unit canvas to a place on a buffer. sx ~= sy stretches.
local Pen = {}
Pen.__index = Pen
function Art.pen(bb, x, y, w, h, flip)
    return setmetatable({ bb = bb, x = x, y = y, sx = w / 100, sy = (h or w) / 100,
        flip = flip, lw = max(1, floor(min(w, h or w) / 45 + 0.5)) }, Pen)
end
local function tint(p, c) return c and p.map and p.map[c] or c end
-- A gentle, smooth bend of the whole drawing, different for every object.
function Pen:at(u, v)
    local w = self.warp
    if w then
        u, v = u + w[1] * math.sin(v * w[2] + w[3]) + w[4] * math.sin(u * w[5] + w[6]),
            v + w[7] * math.sin(u * w[8] + w[9]) + w[10] * math.sin(v * w[11] + w[12])
    end
    return self:X(u), self:Y(v)
end
function Pen:X(u) return self.x + (self.flip and 100 - u or u) * self.sx end
function Pen:Y(v) return self.y + v * self.sy end
function Pen:rect(u, v, w, h, c, stroke)
    if self.warp then return self:poly({ u, v, u + w, v, u + w, v + h, u, v + h }, c or stroke and pal.black, stroke) end
    c = tint(self, c)
    local x1, x2 = self:X(u), self:X(u + w)
    if x1 > x2 then x1, x2 = x2, x1 end
    x1, x2 = floor(x1 + 0.5), floor(x2 + 0.5)
    local y1, y2 = floor(self:Y(v) + 0.5), floor(self:Y(v + h) + 0.5)
    local l = stroke and self.lw or 0
    if stroke then paint(self.bb, x1, y1, x2 - x1, y2 - y1, K) end
    if c then paint(self.bb, x1 + l, y1 + l, x2 - x1 - 2 * l, y2 - y1 - 2 * l, c) end
    return self
end
local function ellipse(bb, cx, cy, rx, ry, c)
    local y1, y2 = floor(cy - ry + 0.5), floor(cy + ry + 0.5) - 1
    for y = y1, y2 do
        local t = (y + 0.5 - cy) / ry
        local d = 1 - t * t
        if d > 0 then
            local hw = rx * sqrt(d)
            local x1 = floor(cx - hw + 0.5)
            paint(bb, x1, y, floor(cx + hw + 0.5) - x1, 1, c)
        end
    end
end
function Pen:oval(u, v, ru, rv, c, stroke)
    c = tint(self, c)
    local cx, cy = self:at(u, v)
    local rx, ry = ru * self.sx, rv * self.sy
    if stroke then
        ellipse(self.bb, cx, cy, rx, ry, K)
        rx, ry = rx - self.lw, ry - self.lw
    end
    if c and rx > 0 and ry > 0 then ellipse(self.bb, cx, cy, rx, ry, c) end
    return self
end
local function fillPoly(bb, p, c)
    local y1, y2 = math.huge, -math.huge
    for i = 2, #p, 2 do
        y1, y2 = min(y1, p[i]), max(y2, p[i])
    end
    for y = floor(y1 + 0.5), floor(y2 + 0.5) - 1 do
        local yc, xs = y + 0.5, {}
        local j = #p - 1
        for i = 1, #p, 2 do
            local ay, by = p[i + 1], p[j + 1]
            if (ay <= yc) ~= (by <= yc) then
                xs[#xs + 1] = p[i] + (yc - ay) / (by - ay) * (p[j] - p[i])
            end
            j = i
        end
        table.sort(xs)
        for i = 1, #xs - 1, 2 do
            local x1 = floor(xs[i] + 0.5)
            paint(bb, x1, y, max(1, floor(xs[i + 1] + 0.5) - x1), 1, c)
        end
    end
end
function Pen:line(u1, v1, u2, v2, c, width)
    c = tint(self, c)
    local x1, y1 = self:at(u1, v1)
    local x2, y2 = self:at(u2, v2)
    local w = width and max(1, width * min(self.sx, self.sy)) or self.lw
    local dx, dy = x2 - x1, y2 - y1
    local len = sqrt(dx * dx + dy * dy)
    if len == 0 then return self end
    if dx == 0 or dy == 0 then
        local h = w / 2
        local ax, ay = floor(min(x1, x2) - (dx == 0 and h or 0) + 0.5), floor(min(y1, y2) - (dy == 0 and h or 0) + 0.5)
        paint(self.bb, ax, ay, floor(dx == 0 and w + 0.5 or len + 0.5), floor(dy == 0 and w + 0.5 or len + 0.5), c or K)
        return self
    end
    local nx, ny = -dy / len * w / 2, dx / len * w / 2
    fillPoly(self.bb, { x1 + nx, y1 + ny, x2 + nx, y2 + ny, x2 - nx, y2 - ny, x1 - nx, y1 - ny }, c or K)
    return self
end
function Pen:poly(pts, c, stroke)
    c = tint(self, c)
    local p = {}
    for i = 1, #pts, 2 do p[i], p[i + 1] = self:at(pts[i], pts[i + 1]) end
    if c then fillPoly(self.bb, p, c) end
    if stroke then
        for i = 1, #pts, 2 do
            local j = i + 2 > #pts and 1 or i + 2
            self:line(pts[i], pts[i + 1], pts[j], pts[j + 1])
        end
    end
    return self
end

--[[ Objects that can kill ]]
local W = {}
Art.weapons = W
function W.rope(p)
    for i = 0, 2 do p:oval(50, 36 + i * 13, 34, 15, pal.tan, true):oval(50, 36 + i * 13, 22, 7, pal.white, true) end
    p:line(80, 64, 90, 90, pal.black, 10):line(80, 64, 90, 90, pal.tan, 6)
end
function W.candlestick(p)
    p:poly({ 50, 4, 58, 18, 50, 26, 42, 18 }, pal.orange, true):rect(44, 25, 12, 22, pal.cream, true)
    p:rect(32, 47, 36, 7, pal.gold, true):rect(45, 54, 10, 26, pal.gold, true):poly({ 28, 94, 36, 80, 64, 80, 72, 94 }, pal.gold, true)
end
function W.revolver(p)
    p:rect(8, 28, 58, 13, pal.steel, true):poly({ 56, 24, 86, 24, 90, 40, 96, 84, 74, 88, 66, 52, 56, 50 }, pal.brown, true)
    p:oval(60, 38, 13, 13, pal.steel, true):oval(54, 58, 9, 9, nil, true):oval(54, 58, 6, 6, pal.white)
end
function W.dagger(p)
    p:poly({ 50, 4, 60, 18, 57, 60, 43, 60, 40, 18 }, pal.steel, true):line(50, 10, 50, 58)
    p:rect(26, 60, 48, 8, pal.gold, true):rect(43, 68, 14, 20, pal.red, true):oval(50, 91, 8, 7, pal.gold, true)
end
function W.poison(p)
    p:rect(40, 6, 20, 12, pal.brown, true):rect(42, 18, 16, 16, pal.leaf, true)
    p:poly({ 42, 34, 58, 34, 80, 52, 80, 94, 20, 94, 20, 52 }, pal.leaf, true):rect(28, 56, 44, 30, pal.white, true)
    p:oval(50, 67, 9, 8, K):oval(46, 67, 2.5, 3, pal.white):oval(54, 67, 2.5, 3, pal.white):line(38, 82, 62, 78):line(38, 78, 62, 82)
end
function W.hammer(p)
    p:poly({ 45, 34, 57, 34, 60, 94, 44, 94 }, pal.brown, true):rect(22, 12, 46, 24, pal.steel, true)
    p:poly({ 68, 14, 92, 26, 90, 32, 68, 32 }, pal.steel, true)
end
function W.scissors(p)
    p:poly({ 28, 4, 36, 4, 60, 60, 50, 62 }, pal.steel, true):poly({ 72, 4, 64, 4, 40, 60, 50, 62 }, pal.steel, true)
    p:oval(32, 78, 15, 16, pal.red, true):oval(32, 78, 8, 9, pal.white, true):oval(68, 78, 15, 16, pal.red, true):oval(68, 78, 8, 9, pal.white, true)
    p:oval(50, 52, 4, 4, K)
end
function W.poker(p)
    p:line(22, 88, 78, 22, K, 12):line(22, 88, 78, 22, pal.dark, 6):poly({ 78, 22, 92, 6, 94, 26, 80, 32 }, pal.dark, true)
    p:line(66, 36, 84, 46, K, 8):oval(20, 89, 10, 10, pal.gold, true)
end
function W.vase(p)
    p:rect(36, 6, 28, 8, pal.blue, true):poly({ 41, 14, 59, 14, 62, 28, 82, 50, 74, 80, 62, 94, 38, 94, 26, 80, 18, 50, 38, 28 }, pal.white, true)
    p:poly({ 20, 54, 80, 54, 77, 68, 23, 68 }, pal.blue, true):oval(50, 40, 6, 6, pal.blue)
end
function W.trophy(p)
    p:oval(22, 28, 14, 14, pal.gold, true):oval(22, 28, 7, 7, pal.white, true):oval(78, 28, 14, 14, pal.gold, true):oval(78, 28, 7, 7, pal.white, true)
    p:poly({ 24, 8, 76, 8, 72, 40, 56, 56, 44, 56, 28, 40 }, pal.gold, true):rect(45, 56, 10, 18, pal.gold, true):rect(28, 74, 44, 18, pal.brown, true)
end
function W.umbrella(p)
    p:poly({ 50, 8, 74, 16, 92, 38, 94, 50, 78, 42, 64, 50, 50, 42, 36, 50, 22, 42, 6, 50, 8, 38, 26, 16 }, pal.purple, true)
    p:line(50, 8, 36, 48):line(50, 8, 64, 48):rect(47, 44, 6, 42, pal.brown, true):line(50, 88, 64, 92, K, 8):line(64, 92, 66, 80, K, 8)
end
function W.axe(p)
    p:poly({ 46, 8, 56, 8, 60, 94, 48, 94 }, pal.brown, true):poly({ 48, 14, 24, 8, 8, 30, 22, 52, 50, 42 }, pal.steel, true):line(12, 22, 24, 48)
end
function W.wrench(p)
    p:line(30, 84, 66, 34, K, 18):line(30, 84, 66, 34, pal.steel, 13):oval(70, 28, 20, 20, pal.steel, true)
    p:poly({ 68, 26, 80, 0, 100, 12, 78, 32 }, pal.white):oval(27, 87, 11, 11, pal.steel, true):oval(27, 87, 4, 4, K)
end
function W.syringe(p)
    p:line(8, 92, 30, 70):line(30, 70, 66, 34, K, 22):line(32, 68, 64, 36, pal.sky, 16):line(34, 66, 48, 52, pal.leaf, 16)
    p:line(64, 36, 84, 16, K, 6):line(76, 8, 92, 24, K, 7):line(56, 26, 74, 44, K, 6)
end
function W.bust(p)
    p:oval(50, 28, 20, 24, pal.light, true):poly({ 42, 48, 58, 48, 62, 58, 84, 70, 80, 82, 20, 82, 16, 70, 38, 58 }, pal.light, true)
    p:rect(26, 82, 48, 12, pal.grey, true):oval(43, 26, 2, 2, K):oval(57, 26, 2, 2, K):line(50, 28, 48, 36):line(44, 41, 56, 41)
    p:poly({ 30, 20, 38, 4, 62, 4, 70, 20, 60, 14, 40, 14 }, pal.grey, true)
end
function W.golfclub(p)
    p:line(74, 6, 40, 76, K, 8):line(74, 6, 40, 76, pal.steel, 4):line(76, 4, 64, 28, K, 11)
    p:poly({ 38, 72, 46, 80, 40, 92, 10, 92, 8, 82 }, pal.brown, true)
end
function W.pan(p)
    p:oval(40, 40, 34, 34, pal.dark, true):oval(40, 40, 25, 25, pal.grey, true):line(62, 62, 92, 92, K, 13):line(64, 64, 90, 90, pal.brown, 7)
end
function W.spade(p)
    p:rect(45, 14, 10, 46, pal.brown, true):rect(32, 6, 36, 10, pal.brown, true):poly({ 28, 56, 72, 56, 70, 80, 50, 96, 30, 80 }, pal.steel, true)
end
function W.crowbar(p)
    p:line(30, 90, 66, 24, K, 14):line(30, 90, 66, 24, pal.red, 8):line(66, 24, 84, 12, K, 14):line(84, 12, 92, 28, K, 12):line(30, 90, 18, 92, K, 12)
end
function W.bottle(p)
    p:rect(43, 4, 14, 10, pal.brown, true):rect(42, 14, 16, 22, pal.green, true):poly({ 42, 36, 58, 36, 72, 50, 72, 94, 28, 94, 28, 50 }, pal.green, true)
    p:rect(32, 58, 36, 22, pal.cream, true):line(38, 66, 62, 66):line(38, 73, 56, 73)
end
function W.teacup(p)
    p:oval(76, 48, 14, 14, pal.white, true):oval(76, 48, 7, 7, pal.white, true):poly({ 16, 32, 74, 32, 66, 70, 54, 78, 36, 78, 24, 70 }, pal.white, true)
    p:oval(45, 32, 29, 8, pal.brown, true):oval(46, 86, 38, 7, pal.light, true):line(34, 20, 38, 8):line(48, 20, 52, 8):line(22, 52, 68, 52, pal.red, 4)
end
function W.scarf(p)
    p:poly({ 18, 18, 82, 18, 84, 36, 16, 36 }, pal.red, true):poly({ 54, 34, 78, 34, 84, 84, 62, 86 }, pal.red, true):poly({ 28, 34, 50, 34, 42, 70, 22, 68 }, pal.red, true)
    for i = 0, 3 do p:line(64 + i * 6, 86, 64 + i * 6, 95) end
    p:line(60, 60, 81, 58, pal.white, 5):line(62, 72, 82, 70, pal.white, 5)
end
function W.paperweight(p)
    p:oval(50, 54, 36, 36, pal.sky, true):poly({ 18, 72, 82, 72, 76, 92, 24, 92 }, pal.brown, true):oval(38, 40, 8, 6, pal.white)
    p:oval(52, 56, 7, 7, pal.pink, true):oval(44, 62, 6, 6, pal.red, true):oval(60, 63, 6, 6, pal.gold, true)
end
function W.cane(p)
    p:line(56, 26, 46, 94, K, 11):line(56, 26, 46, 94, pal.brown, 5):oval(44, 22, 20, 17, pal.gold, true):oval(42, 25, 11, 9, pal.white, true):rect(20, 26, 18, 18, pal.white)
end
function W.icepick(p)
    p:line(50, 40, 50, 96, K, 5):poly({ 38, 6, 62, 6, 66, 36, 56, 44, 44, 44, 34, 36 }, pal.orange, true):line(36, 16, 64, 16):line(36, 26, 65, 26)
end
function W.violinstring(p)
    p:oval(50, 50, 40, 40, nil, true):oval(50, 50, 36, 36, pal.white):oval(52, 52, 31, 31, K):oval(52, 52, 28, 28, pal.white):oval(48, 50, 22, 22, K):oval(48, 50, 19, 19, pal.white)
    p:line(84, 70, 94, 94):rect(86, 88, 12, 10, pal.gold, true)
end

--[[ What you find in each room ]]
local R = {}
Art.rooms = R
function R.books(p)
    p:rect(10, 8, 80, 86, pal.brown, true)
    local cs, u = { pal.red, pal.gold, pal.blue, pal.green, pal.light, pal.purple }, 0
    for s = 0, 2 do
        p:rect(15, 13 + s * 27, 70, 22, pal.black)
        for b = 0, 6 do
            u = (u * 5 + b + 3) % 6
            p:rect(16 + b * 9.8, 15 + s * 27 + u, 8.6, 20 - u, cs[u + 1])
        end
    end
end
function R.bed(p)
    p:rect(8, 22, 10, 68, pal.brown, true):rect(84, 46, 9, 44, pal.brown, true):rect(16, 56, 70, 22, pal.white, true):rect(40, 52, 46, 26, pal.red, true):oval(28, 52, 12, 8, pal.white, true)
end
function R.fire(p)
    p:rect(8, 14, 84, 10, pal.brown, true):rect(14, 24, 72, 68, pal.light, true):rect(28, 40, 44, 52, pal.black)
    p:poly({ 36, 90, 34, 70, 42, 76, 48, 50, 58, 72, 64, 64, 66, 90 }, pal.orange):poly({ 44, 90, 44, 80, 51, 68, 57, 80, 57, 90 }, pal.gold)
end
function R.stove(p)
    p:rect(14, 46, 72, 48, pal.dark, true):rect(26, 60, 48, 24, pal.orange, true):rect(30, 20, 40, 24, pal.steel, true):rect(24, 16, 52, 6, pal.steel, true):oval(50, 13, 5, 4, K)
    p:line(22, 28, 30, 28, K, 5):line(70, 28, 78, 28, K, 5)
end
function R.plant(p)
    p:poly({ 34, 66, 66, 66, 60, 94, 40, 94 }, pal.orange, true)
    for _, l in ipairs({ { 50, 4 }, { 16, 22 }, { 84, 22 }, { 10, 48 }, { 90, 48 } }) do
        local mx, my = (50 + l[1]) / 2, (66 + l[2]) / 2
        p:poly({ 50, 66, mx - 9, my - 4, l[1], l[2], mx + 9, my + 4 }, pal.leaf, true)
    end
end
function R.table(p)
    p:oval(50, 48, 42, 10, pal.white, true):poly({ 8, 48, 92, 48, 86, 68, 14, 68 }, pal.white, true):rect(22, 68, 7, 26, pal.brown, true):rect(71, 68, 7, 26, pal.brown, true)
    p:oval(34, 46, 10, 4, pal.sky, true):oval(66, 46, 10, 4, pal.sky, true):rect(48, 18, 5, 26, pal.gold, true):poly({ 50, 6, 54, 14, 50, 19, 46, 14 }, pal.orange, true)
end
function R.desk(p)
    p:rect(8, 50, 84, 9, pal.brown, true):rect(12, 59, 26, 35, pal.brown, true):rect(62, 59, 26, 35, pal.brown, true):line(20, 72, 30, 72):line(70, 72, 80, 72)
    p:rect(44, 42, 26, 6, pal.white, true):poly({ 18, 26, 36, 26, 42, 38, 12, 38 }, pal.green, true):rect(25, 38, 4, 12, K)
end
function R.piano(p)
    p:poly({ 14, 14, 64, 14, 84, 34, 88, 52, 14, 52 }, pal.dark, true):rect(12, 52, 78, 13, pal.white, true)
    for i = 1, 9 do p:rect(13 + i * 7.4, 52, 4, 8, K) end
    p:rect(18, 65, 6, 28, K):rect(78, 65, 6, 28, K)
end
function R.painting(p)
    p:rect(10, 14, 80, 70, pal.gold, true):rect(19, 23, 62, 52, pal.sky, true):poly({ 20, 74, 40, 42, 56, 64, 66, 52, 80, 74 }, pal.green, true):oval(66, 34, 6, 6, pal.orange, true):line(50, 2, 30, 14):line(50, 2, 70, 14)
end
function R.barrels(p)
    for _, c in ipairs({ { 28, 72 }, { 72, 72 }, { 50, 34 } }) do
        p:oval(c[1], c[2], 22, 21, pal.brown, true):oval(c[1], c[2], 15, 14, pal.tan, true):oval(c[1], c[2], 3, 3, K)
    end
end
function R.window(p)
    p:rect(18, 8, 64, 76, pal.night, true):oval(62, 28, 9, 9, pal.gold):line(50, 8, 50, 84, K, 5):line(18, 46, 82, 46, K, 5):poly({ 6, 4, 30, 4, 16, 88, 6, 88 }, pal.red, true):poly({ 94, 4, 70, 4, 84, 88, 94, 88 }, pal.red, true)
end
function R.door(p)
    p:rect(24, 6, 52, 88, pal.brown, true):rect(32, 14, 36, 30, pal.tan, true):rect(32, 52, 36, 34, pal.tan, true):oval(68, 49, 4, 4, pal.gold, true)
end
function R.anchor(p)
    p:oval(50, 14, 10, 10, pal.steel, true):oval(50, 14, 4, 4, pal.white):line(50, 24, 50, 90, K, 9):line(28, 36, 72, 36, K, 8)
    p:line(50, 92, 22, 76, K, 9):line(22, 76, 14, 58, K, 8):line(50, 92, 78, 76, K, 9):line(78, 76, 86, 58, K, 8)
end
function R.helm(p)
    for i = 0, 3 do
        local a = i * math.pi / 4
        local c, s = math.cos(a) * 46, math.sin(a) * 46
        p:line(50 - c, 50 - s, 50 + c, 50 + s, K, 8)
    end
    p:oval(50, 50, 32, 32, pal.brown, true):oval(50, 50, 22, 22, pal.white, true)
    p:line(28, 50, 72, 50, K, 5):line(50, 28, 50, 72, K, 5):oval(50, 50, 8, 8, pal.gold, true)
end
function R.trunk(p)
    p:rect(10, 36, 80, 52, pal.brown, true):rect(10, 22, 80, 18, pal.tan, true):rect(24, 22, 8, 66, pal.gold, true):rect(68, 22, 8, 66, pal.gold, true):rect(43, 36, 14, 14, pal.gold, true)
end
function R.armchair(p)
    p:rect(24, 12, 52, 50, pal.green, true):rect(10, 40, 18, 46, pal.green, true):rect(72, 40, 18, 46, pal.green, true):rect(27, 58, 46, 20, pal.leaf, true):rect(14, 86, 8, 8, K):rect(78, 86, 8, 8, K)
end
function R.bath(p)
    p:poly({ 8, 46, 92, 46, 82, 80, 18, 80 }, pal.white, true):rect(5, 40, 90, 8, pal.white, true):rect(22, 80, 8, 12, pal.gold, true):rect(70, 80, 8, 12, pal.gold, true):line(80, 40, 80, 18, K, 5):line(80, 18, 66, 18, K, 5)
    p:oval(30, 34, 7, 7, pal.sky, true):oval(44, 30, 9, 9, pal.sky, true)
end
function R.mirror(p)
    p:oval(50, 44, 32, 40, pal.gold, true):oval(50, 44, 25, 33, pal.sky, true):line(38, 34, 52, 20, pal.white, 5):line(40, 50, 62, 26, pal.white, 5):rect(30, 84, 40, 9, pal.brown, true)
end
function R.telescope(p)
    p:line(50, 56, 26, 94, K, 6):line(50, 56, 74, 94, K, 6):line(50, 56, 50, 94, K, 6):line(20, 64, 62, 34, K, 18):line(22, 63, 60, 36, pal.gold, 12):line(58, 37, 88, 14, K, 26):line(61, 35, 85, 17, pal.teal, 19)
end
function R.curtain(p)
    p:rect(4, 6, 92, 12, pal.gold, true):poly({ 4, 18, 46, 18, 22, 60, 20, 92, 4, 92 }, pal.red, true):poly({ 96, 18, 54, 18, 78, 60, 80, 92, 96, 92 }, pal.red, true):line(18, 20, 12, 88):line(82, 20, 88, 88):rect(4, 88, 92, 7, pal.brown, true)
end
function R.costume(p)
    p:line(50, 18, 50, 8):line(10, 12, 90, 12, K, 5):poly({ 50, 18, 72, 32, 66, 42, 62, 40, 74, 92, 26, 92, 38, 40, 34, 42, 28, 32 }, pal.purple, true):oval(50, 62, 4, 4, pal.gold, true):oval(50, 76, 4, 4, pal.gold, true)
end
function R.bell(p)
    p:oval(50, 80, 8, 8, K):poly({ 42, 12, 58, 12, 70, 30, 74, 62, 86, 76, 14, 76, 26, 62, 30, 30 }, pal.gold, true):line(26, 60, 74, 60):oval(50, 10, 6, 6, pal.gold, true)
end
function R.gear(p)
    for i = 0, 3 do
        local a = i * math.pi / 4 + 0.2
        local c, s = math.cos(a) * 44, math.sin(a) * 44
        p:line(50 - c, 50 - s, 50 + c, 50 + s, K, 18)
    end
    p:oval(50, 50, 34, 34, pal.steel, true):oval(50, 50, 13, 13, pal.white, true)
end
function R.crates(p)
    for _, c in ipairs({ { 8, 50, 44 }, { 52, 54, 40 }, { 28, 10, 40 } }) do
        p:rect(c[1], c[2], c[3], c[3] - 1, pal.tan, true):line(c[1], c[2], c[1] + c[3], c[2] + c[3] - 1):line(c[1] + c[3], c[2], c[1], c[2] + c[3] - 1)
    end
end
function R.globe(p)
    p:oval(50, 44, 34, 34, pal.sky, true):poly({ 30, 28, 48, 20, 54, 36, 42, 52, 32, 44 }, pal.leaf, true):poly({ 58, 46, 74, 40, 72, 58, 62, 64 }, pal.leaf, true):rect(46, 78, 8, 10, pal.gold, true):rect(28, 87, 44, 7, pal.brown, true)
end
function R.lantern(p)
    p:oval(50, 14, 12, 10, nil, true):oval(50, 14, 8, 7, pal.white):poly({ 30, 32, 40, 20, 60, 20, 70, 32 }, pal.dark, true):rect(30, 32, 40, 46, pal.cream, true):poly({ 50, 40, 60, 58, 50, 72, 40, 58 }, pal.orange, true):rect(24, 78, 52, 12, pal.dark, true)
end
function R.stairs(p)
    for i = 0, 4 do p:rect(8 + i * 17, 78 - i * 16, 17, 16 + i * 16, pal.tan, true) end
end
function R.flask(p)
    p:poly({ 40, 10, 60, 10, 60, 38, 86, 90, 14, 90, 40, 38 }, pal.white, true):poly({ 30, 62, 70, 62, 83, 88, 17, 88 }, pal.teal, true):oval(44, 74, 4, 4, pal.white):oval(58, 80, 5, 5, pal.white):rect(36, 6, 28, 7, pal.light, true)
end
function R.camera(p)
    p:line(50, 60, 26, 94, K, 6):line(50, 60, 74, 94, K, 6):rect(22, 34, 48, 30, pal.dark, true):poly({ 70, 44, 90, 34, 90, 62, 70, 54 }, pal.dark, true):oval(34, 22, 13, 13, pal.grey, true):oval(60, 22, 13, 13, pal.grey, true)
end
function R.tree(p)
    p:rect(44, 60, 12, 34, pal.brown, true):oval(50, 28, 24, 22, pal.green, true):oval(30, 46, 22, 18, pal.green, true):oval(70, 46, 22, 18, pal.green, true):oval(50, 42, 20, 16, pal.green)
end
function R.horse(p)
    p:rect(6, 84, 88, 9, pal.gold, true):poly({ 22, 84, 30, 56, 34, 34, 52, 14, 58, 22, 80, 40, 76, 52, 58, 48, 56, 62, 68, 84 }, pal.brown, true):oval(56, 33, 2.5, 2.5, K):line(36, 34, 28, 60, K, 6)
end
function R.safe(p)
    p:rect(12, 10, 76, 78, pal.steel, true):rect(21, 19, 58, 60, pal.grey, true):oval(50, 49, 16, 16, pal.white, true):line(50, 49, 50, 36):line(50, 49, 60, 56):rect(18, 88, 12, 7, K):rect(70, 88, 12, 7, K)
end
-- Clock face for a given hour
function Art.clock(p, hour)
    p:oval(50, 50, 46, 46, pal.gold, true):oval(50, 50, 39, 39, pal.white, true)
    for i = 0, 11 do
        local a = i * math.pi / 6
        p:oval(50 + math.sin(a) * 33, 50 - math.cos(a) * 33, i % 3 == 0 and 4 or 2, i % 3 == 0 and 4 or 2, K)
    end
    local a = hour * math.pi / 6
    p:line(50, 50, 50 + math.sin(a) * 19, 50 - math.cos(a) * 19, K, 7):line(50, 50, 50, 22, K, 4):oval(50, 50, 5, 5, pal.red)
end

--[[ Portraits: a description (plain numbers) is made once per suspect. ]]
local HAIR = { pal.black, pal.brown, pal.gold, pal.grey, pal.orange, pal.white, pal.dark }
local CLOTH = { pal.red, pal.blue, pal.green, pal.purple, pal.teal, pal.gold, pal.dark, pal.brown, pal.pink, pal.white, pal.orange }
local BACK = { pal.sky, pal.cream, pal.light, pal.white, pal.pink }
local SKIN = { pal.skin1, pal.skin2, pal.skin3, pal.skin4, pal.skin5 }

-- sex "m" may get facial hair. Hair, hats and eyewear never repeat within a case.
function Art.cast(rng, sexes)
    local function deck(n) local t = {} for i = 1, n do t[i] = i end return rng:shuffle(t) end
    local hair_m, hair_f, hats, glasses = deck(6), deck(6), deck(9), deck(7)
    local cloth, neck, face = deck(#CLOTH), deck(8), deck(8)
    local out = {}
    for i, sex in ipairs(sexes) do
        out[i] = {
            sex = sex, skin = rng:int(5), hc = rng:int(#HAIR), hair = table.remove(sex == "m" and hair_m or hair_f),
            hat = hats[i], glasses = glasses[i], cloth = cloth[i], neck = neck[i], face = face[i], back = rng:int(#BACK),
            fw = 22 + rng:int(8), fh = 26 + rng:int(7), eye = 7 + rng:int(5), brow = rng:int(4), nose = rng:int(4),
            mouth = rng:int(5), ear = rng:int(3), mark = rng:int(7), shoulder = 34 + rng:int(12), hatc = rng:int(#CLOTH), flip = rng:int(2) == 1,
        }
        if SKIN[out[i].skin][4] == HAIR[out[i].hc][4] then out[i].hc = 1 end
    end
    return out
end

function Art.portrait(bb, x, y, w, d, shadow)
    local p = Art.pen(bb, x, y, w, w, d.flip)
    if shadow then
        p:rect(0, 0, 100, 100, pal.light, true):oval(50, 44, 24, 29, pal.dark):poly({ 8, 99, 14, 80, 40, 70, 60, 70, 86, 80, 92, 99 }, pal.dark)
        return
    end
    local skin, hc, cloth = SKIN[d.skin], HAIR[d.hc], CLOTH[d.cloth]
    local cy, fw, fh = 48, d.fw, d.fh
    if d.own then p.map = d.own.map end
    p:rect(0, 0, 100, 100, BACK[d.back], true)
    if d.own then p.warp = d.own.warp end
    -- hair behind the head
    local f = d.sex ~= "m"
    if f then
        if d.hair == 1 then p:oval(50, cy + 4, fw + 10, fh + 8, hc, true)
        elseif d.hair == 2 then p:poly({ 50 - fw - 8, 40, 50 + fw + 8, 40, 50 + fw + 12, 92, 50 - fw - 12, 92 }, hc, true)
        elseif d.hair == 3 then p:oval(50, 10, 13, 10, hc, true)
        elseif d.hair == 4 then p:oval(50 - fw - 6, 58, 8, 20, hc, true):oval(50 + fw + 6, 58, 8, 20, hc, true)
        elseif d.hair == 5 then for a = 0, 8 do p:oval(50 + math.cos(a * 0.79) * (fw + 4), cy - 6 + math.sin(a * 0.79) * (fh - 4), 11, 11, hc, true) end
        end
    elseif d.hair == 5 then p:poly({ 50 - fw - 5, 34, 50 + fw + 5, 34, 50 + fw + 7, 76, 50 - fw - 7, 76 }, hc, true) end
    -- body
    local s = d.shoulder
    p:rect(41, 70, 18, 16, skin, true):poly({ 50 - s - 6, 99, 50 - s, 86, 38, 79, 62, 79, 50 + s, 86, 50 + s + 6, 99 }, cloth, true)
    local accent = cloth == pal.red and pal.gold or pal.red
    if d.neck == 1 then p:poly({ 38, 80, 50, 99, 62, 80 }, pal.white, true):poly({ 47, 84, 53, 84, 54, 99, 46, 99 }, accent, true)
    elseif d.neck == 2 then p:poly({ 50, 86, 36, 79, 36, 94 }, accent, true):poly({ 50, 86, 64, 79, 64, 94 }, accent, true)
    elseif d.neck == 3 then for i = -2, 2 do p:oval(50 + i * 6, 85 - i * i, 3.5, 3.5, pal.white, true) end
    elseif d.neck == 4 then p:rect(34, 76, 32, 11, accent, true):rect(54, 84, 11, 15, accent, true)
    elseif d.neck == 5 then p:rect(38, 74, 24, 11, cloth, true)
    elseif d.neck == 6 then p:poly({ 36, 79, 50, 96, 64, 79, 60, 76, 50, 86, 40, 76 }, pal.white, true)
    elseif d.neck == 7 then p:oval(50, 90, 6, 6, pal.gold, true):line(38, 80, 48, 87):line(62, 80, 52, 87) end
    -- head
    if d.ear ~= 1 then p:oval(50 - fw, cy + 2, 6, 8, skin, true):oval(50 + fw, cy + 2, 6, 8, skin, true) end
    if d.face % 3 == 0 then
        p:poly({ 50 - fw, cy - 14, 50 + fw, cy - 14, 50 + fw - 1, cy + 12, 50 + 12, cy + fh, 50 - 12, cy + fh, 50 - fw + 1, cy + 12 }, skin, true)
        p:oval(50, cy - 14, fw, fh - 12, skin, true):rect(50 - fw + 3, cy - 15, 2 * fw - 6, 12, skin)
    else
        p:oval(50, cy, fw, fh, skin, true)
    end
    -- beard
    local ey, my = cy - 2, cy + 17
    if not f then
        if d.face == 1 then p:poly({ 50 - fw + 1, cy + 4, 50 - fw + 8, cy + 12, 42, cy + 10, 58, cy + 10, 50 + fw - 8, cy + 12, 50 + fw - 1, cy + 4, 50 + fw - 8, cy + fh, 50, cy + fh + 8, 50 - fw + 8, cy + fh }, hc, true)
        elseif d.face == 2 then p:poly({ 42, my + 5, 58, my + 5, 54, cy + fh + 8, 46, cy + fh + 8 }, hc, true)
        elseif d.face == 4 then p:rect(50 - fw - 1, cy - 8, 6, 24, hc, true):rect(50 + fw - 5, cy - 8, 6, 24, hc, true) end
    end
    -- mouth
    local lip = (skin[4] < 180) and pal.black or pal.red
    if d.mouth == 1 then p:line(42, my + 2, 58, my + 2, K, 4)
    elseif d.mouth == 2 then p:line(42, my, 50, my + 4, K, 3.5):line(50, my + 4, 58, my, K, 3.5)
    elseif d.mouth == 3 then p:line(42, my + 4, 50, my, K, 3.5):line(50, my, 58, my + 4, K, 3.5)
    elseif d.mouth == 4 then p:oval(50, my + 2, 5, 4, lip, true)
    else p:line(43, my + 3, 58, my - 1, K, 4) end
    if not f then
        if d.face == 5 or d.face == 1 then p:poly({ 50, my - 7, 36, my - 1, 38, my + 2, 62, my + 2, 64, my - 1 }, hc, true)
        elseif d.face == 7 then p:line(50, my - 4, 36, my - 2, K, 6):line(36, my - 2, 30, my - 10, K, 4):line(50, my - 4, 64, my - 2, K, 6):line(64, my - 2, 70, my - 10, K, 4)
        elseif d.face == 8 then p:rect(45, my - 6, 10, 5, hc, true) end
    end
    -- nose
    if d.nose == 1 then p:line(50, ey + 3, 46, ey + 13):line(46, ey + 13, 52, ey + 13)
    elseif d.nose == 2 then p:oval(50, ey + 11, 5, 4, skin, true)
    elseif d.nose == 3 then p:line(51, ey, 56, ey + 12):line(56, ey + 12, 49, ey + 13)
    else p:oval(47.5, ey + 12, 1.6, 1.6, K):oval(52.5, ey + 12, 1.6, 1.6, K) end
    -- eyes
    local e = d.eye
    for _, sgn in ipairs({ -1, 1 }) do
        local ex = 50 + sgn * e
        p:oval(ex, ey, 4.6, 3.8, pal.white, true):oval(ex, ey, 2.2, 2.4, K)
        local inner = d.brow == 1 and 3 or d.brow == 2 and -3 or 0
        if d.brow ~= 4 then p:line(ex - sgn * 5, ey - 8 + inner, ex + sgn * 5, ey - 8 - inner / 2, K, d.brow == 3 and 5 or 3)
        else p:line(ex - 5, ey - 8, ex + 5, ey - 8) end
        if f then p:line(ex + sgn * 4, ey - 2, ex + sgn * 8, ey - 5) end
    end
    if f and d.ear ~= 1 then p:oval(50 - fw, cy + 12, 3, 4, pal.gold, true):oval(50 + fw, cy + 12, 3, 4, pal.gold, true) end
    if d.mark == 1 then p:oval(50 + e + 3, my - 3, 1.8, 1.8, K)
    elseif d.mark == 2 then p:line(50 - e - 6, ey + 6, 50 - e + 1, ey + 15) p:line(50 - e - 6, ey + 12, 50 - e - 1, ey + 8)
    elseif d.mark == 3 then p:line(50 - e - 2, ey + 7, 50 - e + 4, ey + 6):line(50 + e - 4, ey + 6, 50 + e + 2, ey + 7) end
    -- hair on top
    local top = cy - fh
    if f then
        if d.hair == 6 then p:poly({ 50 - fw - 2, cy - 4, 50 - fw + 2, top + 2, 50, top - 6, 50 + fw - 2, top + 2, 50 + fw + 2, cy - 4, 50 + fw - 8, cy - 14, 50 - fw + 8, cy - 14 }, hc, true)
        else p:poly({ 50 - fw - 3, cy - 2, 50 - fw + 2, top + 4, 50 - 8, top - 4, 50 + 8, top - 4, 50 + fw - 2, top + 4, 50 + fw + 3, cy - 2, 50 + fw - 6, cy - 16, 50 - 4, top + 8 }, hc, true) end
    elseif d.hair == 1 then p:poly({ 50 - fw - 1, cy - 6, 50 - fw + 3, top + 3, 50, top - 5, 50 + fw - 3, top + 3, 50 + fw + 1, cy - 6, 50 + fw - 5, cy - 17, 50 - fw + 5, cy - 17 }, hc, true)
    elseif d.hair == 2 then p:poly({ 50 - fw - 1, cy - 4, 50 - fw + 2, top + 4, 50 - 2, top - 6, 50 + fw + 1, top + 5, 50 + fw + 1, cy - 8, 50 + fw - 8, top + 12, 50 - fw + 8, top + 8 }, hc, true)
    elseif d.hair == 3 then p:poly({ 50 - fw, cy - 8, 50 - fw - 4, top + 2, 50 - 14, top + 3, 50 - 12, top - 9, 50 - 2, top, 50 + 5, top - 11, 50 + 11, top + 2, 50 + fw + 2, top - 3, 50 + fw, cy - 8, 50 + fw - 8, top + 13, 50 - fw + 8, top + 13 }, hc, true)
    elseif d.hair == 4 then p:oval(50 - fw, cy - 5, 6, 10, hc, true):oval(50 + fw, cy - 5, 6, 10, hc, true)
    elseif d.hair == 5 then p:poly({ 50 - fw - 3, cy + 2, 50 - fw, top + 3, 50, top - 5, 50 + fw, top + 3, 50 + fw + 3, cy + 2, 50 + fw - 5, cy - 14, 50, top + 8, 50 - fw + 5, cy - 14 }, hc, true)
    end
    -- glasses
    if d.glasses == 1 then p:oval(50 - e, ey, 8, 8, nil, true) p:oval(50 + e, ey, 8, 8, nil, true)
        for _, sgn in ipairs({ -1, 1 }) do p:oval(50 + sgn * e, ey, 6.2, 6.2, pal.white):oval(50 + sgn * e, ey, 2.2, 2.4, K) end
    elseif d.glasses == 2 then p:rect(50 - e - 8, ey - 5, 14, 10, pal.dark, true):rect(50 + e - 6, ey - 5, 14, 10, pal.dark, true):line(46, ey - 2, 54, ey - 2)
    elseif d.glasses == 3 then p:oval(50 + e, ey, 8, 8, pal.gold, true):oval(50 + e, ey, 5.5, 5.5, pal.white, true):oval(50 + e, ey, 2.2, 2.4, K):line(50 + e + 6, ey + 5, 50 + fw + 2, cy + 24)
    elseif d.glasses == 4 then p:line(50 - fw, ey - 10, 50 + fw, ey + 4, K, 4):oval(50 + e, ey, 8, 7, K) end
    -- hats
    local hcol = CLOTH[d.hatc]
    if d.hat == 1 then p:oval(50, top + 4, fw - 2, 15, pal.dark, true):rect(50 - fw - 8, top + 5, 2 * fw + 16, 6, pal.dark, true)
    elseif d.hat == 2 then p:rect(50 - fw + 5, 0, 2 * fw - 10, top + 8, K):rect(50 - fw + 5, top + 1, 2 * fw - 10, 5, pal.red):rect(50 - fw - 7, top + 6, 2 * fw + 14, 5, K)
    elseif d.hat == 3 then p:oval(44, top + 3, fw + 5, 9, hcol, true):line(50, top - 5, 53, top - 11, K, 4)
    elseif d.hat == 4 then p:oval(50, top + 4, fw, 12, hcol, true):poly({ 50 - 4, top + 7, 50 + fw + 12, top + 10, 50 + fw + 2, top + 15, 50 - 4, top + 14 }, hcol, true)
    elseif d.hat == 5 and f then p:oval(50, top + 8, fw + 18, 7, hcol, true):oval(50, top + 2, fw - 4, 11, hcol, true):oval(50 + 14, top + 3, 6, 6, pal.white, true)
    elseif d.hat == 6 and f then p:oval(50 + fw - 5, top + 9, 6, 6, pal.pink, true):oval(50 + fw + 3, top + 13, 5, 5, pal.red, true) end
    p.warp = nil
    p:rect(0, 0, 100, 1.5, K):rect(0, 98.5, 100, 1.5, K):rect(0, 0, 1.5, 100, K):rect(98.5, 0, 1.5, 100, K)
end

-- The same object looks different in every case: other colors, proportions, side.
local function hue(rng, lo, hi, soft)
    local h, sat, val = rng:int(360) / 60, 0.45 + rng:int(40) / 100, 0.5 + rng:int(40) / 100
    if soft then sat, val = 0.12 + rng:int(26) / 100, 0.84 + rng:int(16) / 100 end
    local i = floor(h)
    local f = h - i
    local p, q, t = val * (1 - sat), val * (1 - sat * f), val * (1 - sat * (1 - f))
    local r = ({ { val, t, p }, { q, val, p }, { p, val, t }, { p, q, val }, { t, p, val }, { val, p, q } })[i % 6 + 1]
    return { floor(r[1] * 255), floor(r[2] * 255), floor(r[3] * 255), lo + rng:int(hi - lo) }
end
local function shade(rng, c, by)
    local d = rng:int(2 * by + 1) - by - 1
    local out = {}
    for i = 1, 4 do out[i] = max(0, min(255, c[i] + d + (i < 4 and rng:int(13) - 7 or 0))) end
    return out
end
local function bend(rng, a)
    local function r(lo, hi) return lo + (hi - lo) * rng:int(1000) / 1000 end
    local w = {}
    for i = 1, 10, 3 do
        w[i], w[i + 1], w[i + 2] = r(a * 0.3, a), r(0.03, 0.075), r(0, 6.28)
    end
    return w
end
function Art.variant(rng)
    local map = {}
    for _, c in ipairs({ pal.red, pal.blue, pal.green, pal.purple, pal.teal, pal.orange, pal.leaf }) do map[c] = hue(rng, 60, 190) end
    for _, c in ipairs({ pal.gold, pal.steel, pal.tan, pal.brown }) do map[c] = rng:int(3) == 1 and hue(rng, 90, 210) or shade(rng, c, 30) end
    for _, c in ipairs({ pal.cream, pal.light, pal.sky, pal.pink, pal.dark, pal.grey }) do map[c] = shade(rng, c, 14) end
    return { map = map, flip = rng:int(2) == 1, sx = 0.78 + rng:int(23) / 100, sy = 0.84 + rng:int(17) / 100, warp = bend(rng, 2.6) }
end
-- Coats, hair, skin and background of a suspect, and the bend of the face
function Art.personal(rng)
    local map = { [pal.pink] = hue(rng, 180, 235, true), [pal.sky] = hue(rng, 190, 240, true), [pal.cream] = shade(rng, pal.cream, 14), [pal.light] = hue(rng, 180, 235, true) }
    for _, c in ipairs({ pal.red, pal.blue, pal.green, pal.purple, pal.teal, pal.orange }) do map[c] = hue(rng, 60, 180) end
    for _, c in ipairs({ pal.gold, pal.brown, pal.grey, pal.skin1, pal.skin2, pal.skin3, pal.skin4, pal.skin5 }) do map[c] = shade(rng, c, 10) end
    return { map = map, warp = bend(rng, 1.9) }
end
function Art.object(bb, x, y, w, draw, v, arg)
    local ww, hh = w * v.sx, w * v.sy
    local p = Art.pen(bb, x + (w - ww) / 2, y + (w - hh) / 2, ww, hh, v.flip and not arg)
    p.map, p.warp = v.map, v.warp
    draw(p, arg)
end

-- Cached square tiles, so repainting a page doesn't redraw every picture.
local tiles = {}
function Art.clearTiles()
    for _, bb in pairs(tiles) do bb:free() end
    tiles = {}
end
function Art.tile(bb, key, x, y, w, draw)
    key = key .. ":" .. w
    local t = tiles[key]
    if not t then
        t = Blitbuffer.new(w, w, Art.color and Blitbuffer.TYPE_BBRGB32 or Blitbuffer.TYPE_BB8)
        t:fill(Blitbuffer.COLOR_WHITE)
        draw(t, 0, 0, w)
        tiles[key] = t
    end
    bb:blitFrom(t, x, y, 0, 0, w, w)
end

return Art
