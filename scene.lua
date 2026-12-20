--[[-- The big picture: the building, train, ship, evening or dinner table. --]]
local Art = require("art")
local Engine = require("engine")
local Scene = {}
local pal, paint = Art.pal, Art.paint
local floor, min, max = math.floor, math.min, math.max
local K = pal.black

-- Sky, weather and skyline over the whole rectangle; different for every case.
local function backdrop(bb, x, y, w, h, o, rng, ground)
    local dark = o.sky == "storm" or o.sky == "clear" or rng:int(2) == 1
    paint(bb, x, y, w, h, dark and pal.night or pal.sky)
    local p = Art.pen(bb, x, y, w, h)
    p.lw = max(1, floor(min(w, h) / 220 + 0.5))
    local m = h * (0.05 + rng:int(4) / 100)
    local mx, my = x + w * (8 + rng:int(84)) / 100, y + h * (6 + rng:int(8)) / 100
    local moon = Art.pen(bb, mx - m, my - m, 2 * m)
    moon:oval(50, 50, 50, 50, pal.cream, not dark)
    local phase = rng:int(4)
    if phase < 4 then moon:oval(20 + phase * 25 + (phase == 2 and 35 or 0), 45, 42, 42, dark and pal.night or pal.sky) end
    for _ = 1, 12 + rng:int(14) do
        local s = max(2, floor(h / 160)) + rng:int(2) - 1
        if o.sky ~= "fog" then paint(bb, x + floor(w * rng:int(98) / 100), y + floor(h * rng:int(55) / 100), s, s, dark and pal.cream or pal.white) end
    end
    -- hills or roofs
    local pts, u, town = { 0, 100 }, 0, rng:int(2) == 1
    local v = 45 + rng:int(20)
    while u < 100 do
        local nu = min(100, u + 5 + rng:int(14))
        local nv = 38 + rng:int(35)
        if town then
            pts[#pts + 1], pts[#pts + 2] = u, nv
            pts[#pts + 1], pts[#pts + 2] = nu, nv
        else
            pts[#pts + 1], pts[#pts + 2] = u, v
            pts[#pts + 1], pts[#pts + 2] = nu, nv
        end
        u, v = nu, nv
    end
    pts[#pts + 1], pts[#pts + 2] = 100, 100
    p:poly(pts, dark and pal.dark or pal.grey)
    paint(bb, x, y + floor(h * ground), w, h - floor(h * ground), ({ pal.green, pal.dark, pal.grey, pal.brown })[rng:int(4)])
    local drop = dark and pal.sky or pal.dark
    if o.sky == "rain" or o.sky == "storm" then
        for _ = 1, 45 do
            local a, b = rng:int(99), rng:int(90)
            p:line(a, b, a - 1, b + 6, drop)
        end
        if o.sky == "storm" then
            local a = 10 + rng:int(80)
            p:poly({ a, 0, a + 4, 0, a + 1, 14, a + 4, 14, a - 3, 34, a - 1, 18, a - 4, 18 }, pal.gold)
        end
    elseif o.sky == "snow" then
        for _ = 1, 60 do
            local s = max(2, floor(h / 110))
            paint(bb, x + floor(w * rng:int(98) / 100), y + floor(h * rng:int(97) / 100), s, s, pal.white)
        end
    elseif o.sky == "fog" then
        for i = 1, 6 do paint(bb, x, y + floor(h * (i * 13 + rng:int(6)) / 100), w, max(2, floor(h / 70)), pal.light) end
    elseif o.sky == "wind" then
        for _ = 1, 9 do
            local a, b = rng:int(80), rng:int(60)
            p:line(a, b, a + 8 + rng:int(8), b, drop)
        end
    end
    return dark
end

local function inner(bb, x, y, w, h, l, c)
    paint(bb, x, y, w, h, K)
    paint(bb, x + l, y + l, w - 2 * l, h - 2 * l, c)
end

--- Draws the scene and returns one rectangle per room.
-- `ui` supplies label(text, x, y, w, h) and room(i, x, y, size) and, optionally,
-- extras(i, x, y, w, h), which draws what is in a room.
function Scene.draw(bb, x, y, w, h, o, ui)
    local rng = Engine.newRNG(o.number * 4 + o.level + 99)
    local n, rects = o.n, {}
    local l = max(1, floor(min(w, h) / 220 + 0.5))
    local floors = rng:shuffle({ pal.red, pal.green, pal.gold, pal.blue, pal.brown, pal.teal, pal.grey })
    paint(bb, x, y, w, h, K)
    x, y, w, h = x + l, y + l, w - 2 * l, h - 2 * l
    if o.kind == "row" or o.kind == "time" then
        backdrop(bb, x, y, w, h, o, rng, 0.9)
        local px = floor(w * 0.02)
        local top = floor(h * (o.kind == "time" and 0.1 or 0.24))
        local bottom = floor(h * (o.look == "ship" and 0.8 or 0.93))
        local gap = (o.look == "train" or o.kind == "time") and max(3, floor(w * 0.012)) or -l
        local pw = floor((w - 2 * px - gap * (n - 1)) / n)
        local ph = bottom - top
        local roof = ({ pal.red, pal.purple, pal.brown, pal.teal, pal.dark })[rng:int(5)]
        local p = Art.pen(bb, x, y, w, h)
        p.lw = 2 * l
        if o.look == "house" and o.kind == "row" then
            local style, t = rng:int(4), top / h * 100
            if style == 1 then p:poly({ 0, t, 14, 5, 86, 5, 100, t }, roof, true)
            elseif style == 2 then p:poly({ 0, t, 24, 4, 50, t * 0.7, 76, 4, 100, t }, roof, true)
            elseif style == 3 then p:rect(2, t * 0.55, 96, t * 0.45, roof, true) for i = 0, 11 do p:rect(2 + i * 8.2, t * 0.3, 5, t * 0.28, roof, true) end
            else p:poly({ 0, t, 50, 3, 100, t }, roof, true):oval(50, t * 0.65, 4, t * 0.2, pal.gold, true) end
            for _ = 1, rng:int(3) do
                local c = 18 + rng:int(60)
                p:rect(c, 1, 4, t * 0.5, pal.brown, true)
            end
        elseif o.look == "theatre" then
            local t = top / h * 100
            p:rect(2, t * 0.6, 96, t * 0.4, roof, true):oval(50, t * 0.55, 12 + rng:int(12), t * 0.5, roof, true)
            for i = 0, 15 do p:oval(5 + i * 6, t * 0.8, 1, t * 0.07, pal.gold, true) end
        elseif o.look == "ship" then
            local t = top / h * 100
            for i = 1, 1 + rng:int(3) do
                local c = 14 + i * 18
                p:rect(c, t * 0.15, 7, t * 0.85, roof, true):rect(c, t * 0.35, 7, t * 0.2, pal.white, true)
            end
            p:poly({ 0, 78, 100, 78, 93, 97, 9, 97 }, roof, true)
            for i = 0, 10 do p:oval(14 + i * 7.4, 88, 1.3, 2, pal.cream, true) end
            paint(bb, x, y + floor(h * 0.95), w, h - floor(h * 0.95), pal.blue)
        elseif o.look == "train" then
            local t = top / h * 100
            for _ = 1, 4 do p:oval(4 + rng:int(16), t * 0.25 + rng:int(5), 5, 4, pal.light, true) end
            paint(bb, x, y + floor(h * 0.97), w, max(2, l * 2), K)
        end
        for i = 1, n do
            local rx = x + px + (i - 1) * (pw + gap)
            local ry = y + top
            local rw = i == n and x + w - px - rx or pw
            if o.look == "train" then
                inner(bb, rx + floor(pw * 0.03), ry - floor(h * 0.05), rw - floor(pw * 0.06), floor(h * 0.07), l, roof)
                for k = 0, 1 do
                    local d = floor(h * 0.1)
                    Art.pen(bb, rx + (k == 0 and floor(rw * 0.1) or rw - floor(rw * 0.1) - d), y + floor(h * 0.97) - d, d):oval(50, 50, 50, 50, pal.dark, true):oval(50, 50, 18, 18, pal.gold)
                end
                paint(bb, rx + rw, ry + floor(ph * 0.85), gap, l * 2, K)
            end
            local hh = o.look == "train" and floor(ph * 0.93) or ph
            inner(bb, rx, ry, rw, hh, l, pal.white)
            local skirt = max(3, floor(h * 0.02))
            paint(bb, rx + l, ry + hh - l - skirt, rw - 2 * l, skirt, floors[i])
            rects[i] = { x = rx, y = ry, w = rw, h = hh - skirt }
        end
        if o.kind == "row" then -- which way is which
            local lh, lw = floor(h * 0.065), floor(w * 0.2)
            local ly = y + (o.look == "ship" and floor(h * 0.84) or h - lh)
            for side = 0, 1 do
                local lx = side == 0 and x + floor(w * 0.1) or x + w - lw - floor(w * 0.1)
                if o.look ~= "ship" then lx = side == 0 and x or x + w - lw end
                paint(bb, lx, ly, lw, lh, pal.white)
                ui.label(side == 0 and "< " .. (o.setting.low or "West") or (o.setting.high or "East") .. " >", lx, ly, lw, lh)
            end
        end
    elseif o.kind == "tower" then
        backdrop(bb, x, y, w, h, o, rng, 0.93)
        local roof_h = floor(h * 0.13)
        local tw = floor(min(w * 0.94, h * 1.5))
        local tx = x + floor((w - tw) / 2)
        local fh = floor((h * 0.96 - roof_h) / n)
        local base = y + floor(h * 0.96)
        local roof = ({ pal.red, pal.purple, pal.brown, pal.teal })[rng:int(4)]
        local p = Art.pen(bb, tx, base - fh * n - roof_h, tw, roof_h)
        if o.look == "lighthouse" then
            p:rect(36, 45, 28, 55, pal.cream, true):poly({ 32, 47, 50, 4, 68, 47 }, roof, true):oval(50, 72, 5, 20, pal.gold, true)
            if o.sky ~= "fog" then p:poly({ 64, 60, 100, 20, 100, 90 }, pal.cream) p:poly({ 36, 60, 0, 20, 0, 90 }, pal.cream) end
        else
            p:poly({ 0, 100, 8 + rng:int(10), 35, 82 + rng:int(10), 35, 100, 100 }, roof, true):rect(47, 2, 1.5, 34, K):poly({ 48.5, 2, 60, 10, 48.5, 20 }, pal.red, true)
        end
        for i = 1, n do
            local ry = base - i * fh
            inner(bb, tx, ry, tw, fh + (i > 1 and l or 0), l, pal.white)
            local skirt = max(2, floor(h * 0.012))
            paint(bb, tx + l, ry + fh - skirt, tw - 2 * l, skirt, floors[i])
            rects[i] = { x = tx, y = ry, w = tw, h = fh - skirt, wide = true }
        end
    else -- table
        local floor_c = ({ pal.red, pal.teal, pal.purple, pal.green, pal.brown })[rng:int(5)]
        paint(bb, x, y, w, h, floor_c)
        local p = Art.pen(bb, x, y, w, h)
        for i = 0, 9 do p:line(i * 11, 0, i * 11, 100, K) end
        local bw, bh = floor(w * 0.3), floor(h * 0.31)
        p:oval(50, 50, 31, 31, pal.brown, true):oval(50, 50, 28, 28, pal.white, true)
        local d = floor(min(w, h) * 0.17)
        local cx, cy = x + w / 2, y + h / 2
        for k = 0, n * 2 do
            local a = k / (n * 2 + 1) * 2 * math.pi
            Art.pen(bb, cx + math.sin(a) * w * 0.19 - d / 4, cy - math.cos(a) * h * 0.2 - d / 4, d / 2):oval(50, 50, 46, 40, pal.sky, true):oval(50, 50, 22, 18, ({ pal.red, pal.leaf, pal.gold })[k % 3 + 1], true)
        end
        ui.label("clockwise  >", floor(cx - w * 0.11), floor(cy - h * 0.045), floor(w * 0.22), floor(h * 0.09))
        for i = 1, n do
            local a = (i - 1) / n * 2 * math.pi
            local sx, sy = floor(cx + math.sin(a) * w * 0.34 - bw / 2), floor(cy - math.cos(a) * h * 0.34 - bh / 2)
            if n == 5 and (i == 2 or i == 5) then sy = sy + floor(h * 0.06) end
            sx = max(x + l, min(sx, x + w - bw - l))
            sy = max(y + l, min(sy, y + h - bh - l))
            inner(bb, sx, sy, bw, bh, l, pal.white)
            rects[i] = { x = sx, y = sy, w = bw, h = bh, wide = bw > bh * 1.35 }
        end
    end
    for i, r in ipairs(rects) do
        local pad = l * 3
        if r.wide then
            local s = floor(min(r.h - 2 * pad, r.w * 0.27))
            ui.room(i, r.x + pad, r.y + floor((r.h - s) / 2), s)
            local lw = floor(r.w * (o.kind == "table" and 0.64 or 0.36))
            if o.kind == "table" then
                ui.label(o.rooms[i].label, r.x + s + 2 * pad, r.y + pad, r.w - s - 3 * pad, floor(r.h * 0.42))
                r.ex, r.ey, r.ew, r.eh = r.x + s + 2 * pad, r.y + floor(r.h * 0.46), r.w - s - 3 * pad, floor(r.h * 0.5) - pad
            else
                ui.label(o.rooms[i].label, r.x + s + 2 * pad, r.y + pad, lw - pad, r.h - 2 * pad)
                r.ex, r.ey = r.x + s + 2 * pad + lw, r.y + pad
                r.ew, r.eh = r.x + r.w - pad - r.ex, r.h - 2 * pad
            end
        else
            local lh = floor(r.h * 0.25)
            local s = floor(min(r.w - 2 * pad, r.h * 0.36))
            ui.label(o.rooms[i].label, r.x + pad, r.y + pad, r.w - 2 * pad, lh)
            ui.room(i, r.x + floor((r.w - s) / 2), r.y + pad + lh, s)
            r.ex, r.ey = r.x + pad, r.y + 2 * pad + lh + s
            r.ew, r.eh = r.w - 2 * pad, r.y + r.h - pad - r.ey
        end
        if ui.extras then ui.extras(i, r) end
    end
    return rects
end

return Scene
