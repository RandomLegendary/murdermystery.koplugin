--[[--
The full-screen case. Everything is laid out from the current screen size on each
paint, and tappable areas are registered as they are drawn.
--]]

local Art = require("art")
local Blitbuffer = require("ffi/blitbuffer")
local ButtonDialog = require("ui/widget/buttondialog")
local ConfirmBox = require("ui/widget/confirmbox")
local Device = require("device")
local Engine = require("engine")
local Font = require("ui/font")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local InfoMessage = require("ui/widget/infomessage")
local InputContainer = require("ui/widget/container/inputcontainer")
local Notes = require("notes")
local Scene = require("scene")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local UIManager = require("ui/uimanager")
local _ = require("gettext")
local T = require("ffi/util").template
local Screen = Device.screen

local floor, min, max = math.floor, math.min, math.max
local pal, paint = Art.pal, Art.paint
local SANS, BOLD = "NotoSans-Regular.ttf", "NotoSans-Bold.ttf"
local SERIF, ITALIC = "NotoSerif-Regular.ttf", "NotoSerif-Italic.ttf"

-- Attempts and hints per difficulty (nil = unlimited)
local RULES = {
    { name = _("Easy") }, { name = _("Medium"), wrong = 3, hints = 6 },
    { name = _("Hard"), wrong = 2, hints = 3 }, { name = _("Expert"), wrong = 1, hints = 0 },
}

local CaseView = InputContainer:extend{
    name = "murdermystery_case",
    covers_fullscreen = true,
    story = nil, -- from Story.build
    state = nil, -- saved table
    plugin = nil,
    text_scale = 1,
}
CaseView.RULES = RULES

function CaseView:init()
    self.page, self.hits, self.paints = 1, {}, 0
    self.view = self.state.view or "story"
    if self.view == "doc" or self.view == "room" then self.view = "scene" end
    self.clue_at = 1
    local rng = Engine.newRNG(self.story.number * 4 + self.story.level + 7)
    self.cast = Art.cast(rng, self.story.sexes)
    self.look = { room = {}, weapon = {} }
    for _i, d in ipairs(self.cast) do d.own = Art.personal(rng) end
    for i = 1, self.story.n do self.look.room[i], self.look.weapon[i] = Art.variant(rng), Art.variant(rng) end
    self:resize()
    if Device:hasKeys() then
        self.key_events.Close = { { Device.input.group.Back } }
        self.key_events.NextPage = { { Device.input.group.PgFwd } }
        self.key_events.PrevPage = { { Device.input.group.PgBack } }
    end
end

function CaseView:resize()
    self.dimen = Geom:new{ x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    if Device:isTouchDevice() then
        local full = function(ges) return { GestureRange:new{ ges = ges, range = self.dimen } } end
        self.ges_events = { Tap = full("tap"), Hold = full("hold"), Swipe = full("swipe") }
    end
    local short = min(self.dimen.w, self.dimen.h)
    self.one = Screen:scaleBySize(1000) / 1000 -- what Font:getFace multiplies sizes by
    -- Readable on every panel: follow the DPI setting, within sane limits
    self.fs = max(short / 42, min(short / 23, 17 * self.one)) * self.text_scale
    self.l = max(1, floor(short / 500 + 0.5))
    self.m = floor(short / 45)
    self.fits = {} -- text sizes found by fit()
    Art.clearTiles()
end
function CaseView:onScreenResize() self:resize() self:refresh("full") end
CaseView.onSetDimensions = CaseView.onScreenResize
function CaseView:onSetRotationMode(mode)
    if mode ~= nil and mode ~= Screen:getRotationMode() then
        Screen:setRotationMode(mode)
        self:onScreenResize()
    end
    return true
end

function CaseView:refresh(mode, region)
    UIManager:setDirty(self, mode or "ui", region)
end
function CaseView:go(view, keep_page)
    self.view = view
    if not keep_page then self.page = 1 end
    self.state.view = view
    self.paints = self.paints + 1
    self:refresh(self.paints % 8 == 0 and "full" or "partial")
    self.plugin:save()
end

--[[ Drawing helpers ]]
function CaseView:face(font, px)
    return Font:getFace(font, max(6, px / self.one))
end
function CaseView:textbox(text, w, px, opts)
    opts = opts or {}
    return TextBoxWidget:new{
        text = text, width = max(10, floor(w)), face = self:face(opts.font or SANS, px), alignment = opts.align or "left",
        justified = opts.justified, line_height = opts.leading or 0.25, fgcolor = opts.color,
        height = opts.height, height_adjust = opts.height and true, height_overflow_show_ellipsis = opts.height and true,
    }
end
function CaseView:text(text, x, y, w, px, opts)
    local box = self:textbox(text, w, px, opts)
    local h = box:getSize().h
    box:paintTo(self.bb, floor(x), floor(y))
    box:free()
    return h
end
-- Text that must fit in a box: shrinks until it does. Centered.
function CaseView:fit(text, x, y, w, h, px, font, inverse)
    if w < 8 or h < 6 then return end
    px = min(px, h * 0.8)
    local key = table.concat({ text, floor(w), floor(h), floor(px * 4), font or "" }, "|")
    local known = self.fits[key]
    local box
    if known then px = known end
    while true do
        box = self:textbox(text, w, px, { font = font, align = "center", leading = 0.02 })
        if known then break end
        local tall, longest = box:getSize().h > h, 0
        -- Rather break a long word than make it unreadable
        if px > max(8, self.fs * 0.5) then
            for word in text:gmatch("%S+") do longest = max(longest, self:wordWidth(word, font or SANS, px)) end
        end
        if not tall and longest <= w or px <= max(8, self.fs * 0.5) then break end
        box:free()
        px = px * 0.92
    end
    if box:getSize().h > h then -- last resort: end with an ellipsis
        box:free()
        box = self:textbox(text, w, px, { font = font, align = "center", leading = 0.02, height = floor(h) })
    end
    self.fits[key] = px
    local bh = min(h, box:getSize().h)
    if inverse then
        local tw = TextWidget:new{ text = text, face = self:face(font or SANS, px), fgcolor = Blitbuffer.COLOR_WHITE, max_width = w, padding = 0 }
        local s = tw:getSize()
        tw:paintTo(self.bb, floor(x + (w - s.w) / 2), floor(y + (h - s.h) / 2))
        tw:free()
    else
        box:paintTo(self.bb, floor(x), floor(y + (h - bh) / 2))
    end
    box:free()
end
-- The same, but written upwards: for narrow table headers.
function CaseView:fitUp(text, x, y, w, h, px)
    local page = self.bb
    self.bb = Blitbuffer.new(h, w, Blitbuffer.TYPE_BB8)
    self.bb:fill(Blitbuffer.COLOR_WHITE)
    self:fit(text, 0, 0, h, w, px)
    for i = 0, h - 1 do -- turn it a quarter
        for j = 0, w - 1 do
            local c = self.bb:getPixel(i, j)
            if c.a < 255 then page:setPixel(x + j, y + h - 1 - i, c) end
        end
    end
    self.bb:free()
    self.bb = page
end
function CaseView:wordWidth(word, font, px)
    local tw = TextWidget:new{ text = word, face = self:face(font, px), padding = 0 }
    local w = tw:getSize().w
    tw:free()
    return w
end
function CaseView:hit(x, y, w, h, fn, hold)
    self.hits[#self.hits + 1] = { x = x, y = y, w = w, h = h, fn = fn, hold = hold }
end
function CaseView:frame(x, y, w, h, line, fill)
    x, y, w, h = floor(x), floor(y), floor(w), floor(h)
    paint(self.bb, x, y, w, h, pal.black)
    paint(self.bb, x + line, y + line, w - 2 * line, h - 2 * line, fill or pal.white)
end
function CaseView:button(text, x, y, w, h, fn, active)
    x, y, w, h = floor(x), floor(y), floor(w), floor(h)
    self:frame(x, y, w, h, self.l, active and pal.black or pal.white)
    local p = self.l * 3
    self:fit(text, x + p, y + p, w - 2 * p, h - 2 * p, self.fs, BOLD, active)
    if fn then self:hit(x, y, w, h, fn) end
end
function CaseView:portrait(i, x, y, size, fn)
    size = floor(size)
    Art.tile(self.bb, "s" .. i, floor(x), floor(y), size, function(bb, a, b, w) Art.portrait(bb, a, b, w, self.cast[i]) end)
    if fn then self:hit(x, y, size, size, fn) end
end
function CaseView:weapon(i, x, y, size, fn)
    size = floor(size)
    Art.tile(self.bb, "w" .. i, floor(x), floor(y), size, function(bb, a, b, w)
        Art.object(bb, a, b, w, Art.weapons[self.story.weapons[i].icon], self.look.weapon[i])
    end)
    if fn then self:hit(x, y, size, size, fn) end
end
function CaseView:room(i, x, y, size, fn)
    size = floor(size)
    Art.tile(self.bb, "r" .. i, floor(x), floor(y), size, function(bb, a, b, w)
        local r = self.story.rooms[i]
        if r.hour then Art.object(bb, a, b, w, Art.clock, self.look.room[i], r.hour)
        else Art.object(bb, a, b, w, Art.rooms[r.icon], self.look.room[i]) end
    end)
    if fn then self:hit(x, y, size, size, fn) end
end
function CaseView:entity(e, x, y, size)
    if e[1] == 1 then self:portrait(e[2], x, y, size) elseif e[1] == 2 then self:room(e[2], x, y, size) else self:weapon(e[2], x, y, size) end
end
function CaseView:entityName(e)
    if e[1] == 1 then return self.story.suspects[e[2]].name end
    return (e[1] == 2 and self.story.rooms or self.story.weapons)[e[2]].ref
end
function CaseView:paperIcon(x, y, s, count)
    local p = Art.pen(self.bb, x, y, s, s)
    p:poly({ 12, 4, 68, 4, 88, 24, 88, 96, 12, 96 }, pal.white, true):poly({ 68, 4, 68, 24, 88, 24 }, pal.light, true)
    if count and count > 0 then
        self:fit(tostring(count), x + s * 0.2, y + s * 0.3, s * 0.6, s * 0.6, s * 0.5, BOLD)
    else
        p:line(26, 62, 44, 80, pal.green, 12):line(44, 80, 76, 38, pal.green, 12)
    end
end
-- Suspect and weapon rows. fn_s/fn_w get the index; `mark` says what is selected.
function CaseView:tray(x, y, w, h, fn_s, fn_w, selected, state_s, state_w)
    local n, g = self.story.n, self.m
    local rh = floor((h - g) / 2)
    local cw = floor((w - g * (n - 1)) / n)
    for row = 1, 2 do
        for i = 1, n do
            local cx, cy = x + (i - 1) * (cw + g), y + (row - 1) * (rh + g)
            local list = row == 1 and self.story.suspects or self.story.weapons
            local sel = selected and selected[1] == (row == 1 and 1 or 3) and selected[2] == i
            self:frame(cx, cy, cw, rh, sel and self.l * 4 or self.l, pal.white)
            local pad = self.l * 5
            local wide = cw > rh * 1.7
            local lh = wide and rh - 2 * pad or floor(min(rh * 0.36, self.fs * 2.5))
            local s = floor(min(cw - 2 * pad, wide and rh - 2 * pad or rh - lh - 2 * pad))
            local ix = wide and cx + pad or cx + floor((cw - s) / 2)
            if row == 1 then self:portrait(i, ix, cy + pad, s) else self:weapon(i, ix, cy + pad, s) end
            local name = row == 1 and list[i].name or list[i].label
            if wide then self:fit(name, cx + 2 * pad + s, cy + pad, cw - s - 3 * pad, lh, self.fs * 0.9)
            else self:fit(name, cx + pad, cy + pad + s, cw - 2 * pad, lh - self.l, self.fs * 0.85) end
            local st = (row == 1 and state_s or state_w)
            if st and st(i) then self:paperIcon(cx + cw - pad - s * 0.3, cy + pad, floor(s * 0.34), type(st(i)) == "number" and st(i) or 0) end
            local fn = row == 1 and fn_s or fn_w
            if fn then self:hit(cx, cy, cw, rh, function() fn(i) end) end
        end
    end
end

--[[ Pages made of blocks. A block is { h = height, draw = function(x, y, w) }. ]]
function CaseView:paragraph(text, w, px, opts, after)
    local h = self:textbox(text, w, px, opts)
    local height = h:getSize().h
    h:free()
    return { h = height + (after or floor(px * 0.6)), draw = function(x, y) self:text(text, x, y, w, px, opts) end }
end
function CaseView:flow(make, x, y, w, h)
    local px = self.fs
    local nav = floor(self.fs * 3)
    local blocks = make(px)
    -- On tiny screens, shrink until the tallest block fits
    for _i = 1, 12 do
        local tall = 0
        for _k, b in ipairs(blocks) do tall = max(tall, b.h) end
        if tall <= h - nav then break end
        px = px * 0.9
        blocks = make(px)
    end
    local pages, used, total = { {} }, 0, 0
    for _k, b in ipairs(blocks) do total = total + b.h end
    local avail = total <= h and h or h - nav
    for _k, b in ipairs(blocks) do
        if used + b.h > avail and used > 0 then
            pages[#pages + 1] = {}
            used = 0
        end
        table.insert(pages[#pages], b)
        used = used + b.h
    end
    self.pages = #pages
    self.page = max(1, min(self.page, #pages))
    local cy = y
    for _k, b in ipairs(pages[self.page]) do
        b.draw(x, cy, w)
        cy = cy + b.h
    end
    if #pages > 1 then self:pager(x, y + h - nav + self.m, w, nav - self.m, self.page, #pages) end
    return cy
end
function CaseView:pager(x, y, w, h, at, count)
    local bw = min(floor(w * 0.3), floor(h * 3))
    self:button("<", x, y, bw, h, function() self:onPrevPage() end)
    self:button(">", x + w - bw, y, bw, h, function() self:onNextPage() end)
    self:fit(at .. " / " .. count, x + bw, y, w - 2 * bw, h, self.fs)
end

--[[ The notebook: facts from everything read so far ]]
function CaseView:facts()
    local out = {}
    for _i, d in ipairs(self.story.docs) do
        if self.state.read[d.id] and d.fact and not d.motive then out[#out + 1] = d end
    end
    return out
end
function CaseView:readCount()
    local n = 0
    for _i, d in ipairs(self.story.docs) do if self.state.read[d.id] then n = n + 1 end end
    return n
end
function CaseView:clueStrip(x, y, w, h)
    local facts = self:facts()
    self:frame(x, y, w, h, self.l, pal.white)
    local bw = floor(min(w * 0.12, self.fs * 3))
    local p = self.l * 4
    if #facts == 0 then
        self:fit(_("Search the rooms and talk to the suspects. What you learn will appear here."), x + p, y + p, w - 2 * p, h - 2 * p, self.fs)
        return
    end
    self.clue_at = (self.clue_at - 1) % #facts + 1
    local d = facts[self.clue_at]
    local function step(by) return function() self.clue_at = self.clue_at + by self:refresh("ui") end end
    self:button("<", x, y, bw, h, step(-1))
    self:button(">", x + w - bw, y, bw, h, step(1))
    local ix, iw = x + bw + p, w - 2 * bw - 2 * p
    if d.suspect then
        local s = floor(min(h - 2 * p, iw * 0.18))
        self:portrait(d.suspect, ix, y + floor((h - s) / 2), s)
        ix, iw = ix + s + p, iw - s - p
    end
    local cap_h = floor(min(h * 0.28, self.fs * 1.4))
    self:fit(self.clue_at .. "/" .. #facts .. "  " .. d.title, ix, y + p, iw, cap_h, self.fs * 0.8)
    self:fit(d.fact, ix, y + p + cap_h, iw, h - 2 * p - cap_h, self.fs * 1.05, BOLD)
    self:hit(ix, y, iw, h, function() self:openDoc(d.id) end)
end

--[[ Views ]]
function CaseView:scene(x, y, w, h, room_fn, extras)
    local rects = Scene.draw(self.bb, floor(x), floor(y), floor(w), floor(h), self.story, {
        label = function(text, lx, ly, lw, lh) self:fit(text, lx, ly, lw, lh, self.fs * 0.95, BOLD) end,
        room = function(i, rx, ry, s) self:room(i, rx, ry, s) end,
        extras = extras,
    })
    if room_fn then
        for i, r in ipairs(rects) do self:hit(r.x, r.y, r.w, r.h, function() room_fn(i) end) end
    end
end
-- Split the body in a picture and the rest: stacked, or side by side when wide.
function CaseView:split(x, y, w, h, share)
    if w > h * 1.15 then
        local a = floor(w * 0.56)
        return x, y, a, h, x + a + self.m, y, w - a - self.m, h
    end
    local a = floor(h * share)
    return x, y, w, a, x, y + a + self.m, w, h - a - self.m
end

function CaseView:viewStory(x, y, w, h)
    local o = self.story
    local ax, ay, aw, ah, bx, by, bw, bh = self:split(x, y, w, h, 0.36)
    self:scene(ax, ay, aw, ah)
    local btn = floor(self.fs * 2.6)
    self:flow(function(px)
        local b = { self:paragraph(o.title, bw, px * 1.5, { font = "NotoSerif-Bold.ttf", align = "center" }) }
        for _i, t in ipairs(o.intro) do b[#b + 1] = self:paragraph(t, bw, px * 1.08, { font = SERIF }) end
        return b
    end, bx, by, bw, bh - btn - self.m)
    self:button(self.state.solved and _("Look at the case again") or _("Begin the investigation"), bx, by + bh - btn, bw, btn, function() self:go("scene") end, true)
end

function CaseView:unreadIn(room)
    local unread, total = 0, 0
    for _i, d in ipairs(self.story.docs) do
        if d.room == room then
            total = total + 1
            if not self.state.read[d.id] then unread = unread + 1 end
        end
    end
    return unread, total
end
function CaseView:interviewOf(s)
    for _i, d in ipairs(self.story.docs) do if d.suspect == s then return d end end
end

function CaseView:viewScene(x, y, w, h)
    local ax, ay, aw, ah, bx, by, bw, bh = self:split(x, y, w, h, 0.46)
    self:scene(ax, ay, aw, ah, function(i) self.room_at = i self:go("room") end, function(i, r)
        local s = floor(min(r.ew, r.eh, self.fs * 4))
        self:paperIcon(r.ex + floor((r.ew - s) / 2), r.ey + floor((r.eh - s) / 2), s, (self:unreadIn(i)))
    end)
    local row = floor(self.fs * 2.6)
    local report = self.story.docs[1]
    local half = floor((bw - self.m) / 2)
    self:button(self.state.read[1] and report.title or _("Examine the body"), bx, by, half, row, function() self:openDoc(1) end, not self.state.read[1])
    self:fit(T(_("%1 of %2 read"), self:readCount(), #self.story.docs), bx + half + self.m, by, half, row, self.fs)
    self:tray(bx, by + row + self.m, bw, bh - row - self.m,
        function(i) self:openDoc(self:interviewOf(i).id) end,
        function(i) self.selected = { 3, i } self:go("board") end, nil,
        function(i) return self.state.read[self:interviewOf(i).id] and 0 or 1 end)
end

function CaseView:docCard(d, x, y, w, h, show_fact)
    local p = self.l * 4
    self:frame(x, y, w, h, self.l, pal.white)
    local s = h - 2 * p
    if d.suspect then self:portrait(d.suspect, x + p, y + p, s) else self:paperIcon(x + p, y + p, s, self.state.read[d.id] and 0 or 1) end
    local tx, tw = x + s + 2 * p, w - s - 3 * p
    if show_fact then
        self:fit(d.title, tx, y + p, tw, floor(s * 0.38), self.fs * 0.95, BOLD)
        self:fit(d.fact, tx, y + p + floor(s * 0.4), tw, floor(s * 0.6), self.fs * 0.95)
    else
        self:fit(d.title, tx, y + p, tw, s, self.fs * 1.15, BOLD)
    end
    self:hit(x, y, w, h, function() self:openDoc(d.id) end)
end

function CaseView:viewRoom(x, y, w, h)
    local i = self.room_at or 1
    local r = self.story.rooms[i]
    local ax, ay, aw, ah, bx, by, bw, bh = self:split(x, y, w, h, 0.38)
    self:frame(ax, ay, aw, ah, self.l * 2, pal.white)
    local s = floor(min(aw * 0.7, ah * 0.74))
    self:room(i, ax + floor((aw - s) / 2), ay + floor(ah * 0.04), s)
    self:fit(r.label, ax + self.m, ay + floor(ah * 0.8), aw - 2 * self.m, floor(ah * 0.17), self.fs * 1.5, BOLD)
    local btn = floor(self.fs * 2.6)
    self:flow(function(px)
        local b = { self:paragraph(self.story.kind == "time" and _("Papers connected with this hour:") or self.story.kind == "table" and _("Found at this seat:") or _("You search the room and find:"), bw, px, { font = ITALIC }) }
        local ch = floor(min(px * 4.2, (bh - btn) / 3))
        for _k, d in ipairs(self.story.docs) do
            if d.room == i then b[#b + 1] = { h = ch + self.m, draw = function(cx, cy, cw) self:docCard(d, cx, cy, cw, ch) end } end
        end
        return b
    end, bx, by, bw, bh - btn - self.m)
    self:button(_("Back to the scene"), bx, by + bh - btn, bw, btn, function() self:go("scene") end)
end

function CaseView:openDoc(id)
    if self.view ~= "doc" then self.back_view, self.back_page = self.view, self.page end
    self.doc_id = id
    self.state.read[id] = true
    self:go("doc")
    self.state.view = self.back_view
end

local function seal(p, c, u, v, r)
    p:oval(u, v, r, r, c, true):oval(u, v, r * 0.7, r * 0.7, nil, true):oval(u, v, r * 0.62, r * 0.62, c)
end
function CaseView:viewDoc(x, y, w, h)
    local d = self.story.docs[self.doc_id]
    local k, m, l = d.kind, self.m, self.l
    local btn = floor(self.fs * 2.6)
    local ph = h - btn - m
    local fs = self.fs
    local font = (k == "letter" or k == "diary" or k == "note") and ITALIC or (k == "police" or k == "ledger" or k == "telegram") and SANS or SERIF
    -- The sheet of paper
    self:frame(x, y, w, ph, l * (k == "legal" and 4 or 2), pal.white)
    local head = floor(fs * 3)
    local ix, iy, iw, ih = x + 2 * m, y + head + 2 * m, w - 4 * m, ph - head - 4 * m
    if k == "telegram" then
        paint(self.bb, x, y, w, head, pal.black)
        self:fit(d.title:upper(), x + m, y, w - 2 * m, head, fs * 1.5, BOLD, true)
        for i = 0, 20 do paint(self.bb, x + floor(w * i / 21) + l * 3, y + ph - l * 8, floor(w / 42), l * 2, pal.black) end
    elseif k == "news" then
        self:fit("THE " .. self.story.ctx.p:upper() .. " " .. ({ "GAZETTE", "ECHO", "CHRONICLE", "COURIER", "HERALD" })[self.story.number % 5 + 1], x + m, y + l * 4, w - 2 * m, head - l * 6, fs * 1.8, "NotoSerif-Bold.ttf")
        paint(self.bb, x + m, y + head, w - 2 * m, l * 3, pal.black)
        paint(self.bb, x + m, y + head + l * 5, w - 2 * m, l, pal.black)
    else
        self:fit(d.title, x + m + (d.suspect and 0 or floor(head * 1.2)), y + l * 4, w - 2 * m - (d.suspect and 0 or floor(head * 2.4)), head - l * 4, fs * 1.4, BOLD)
        paint(self.bb, x + m, y + head, w - 2 * m, l, pal.black)
        if k == "police" or k == "legal" then
            local s = floor(head * 1.1)
            seal(Art.pen(self.bb, x + w - m - s, y + l * 4, s, s), k == "police" and pal.blue or pal.red, 50, 50, 42)
        elseif k == "diary" then
            paint(self.bb, x + m + floor(m / 2), y + head, l * 2, ph - head - l * 2, pal.red)
        elseif k == "note" then
            local p = Art.pen(self.bb, x, y + ph - m, w, m)
            local pts = { 0, 100 }
            for i = 0, 20 do pts[#pts + 1], pts[#pts + 2] = i * 5, i % 2 == 0 and 15 or 70 end
            pts[#pts + 1], pts[#pts + 2] = 100, 100
            p:poly(pts, pal.grey)
        end
    end
    if d.room and k ~= "telegram" then
        local s = floor(head * 0.8)
        if k ~= "news" then self:room(d.room, x + m, y + l * 4, s) end
    end
    self:flow(function(px)
        local b = {}
        if d.suspect then
            local s = floor(min(iw * 0.42, ih * 0.34))
            b[1] = { h = s + m, draw = function(cx, cy, cw) self:portrait(d.suspect, cx + floor((cw - s) / 2), cy, s) end }
            for i, t in ipairs(d.body) do
                local q = i == 3 or i == 5 or i == 7
                local part = self:paragraph(t, iw, px * (i == 1 and 0.95 or 1.08), { font = q and BOLD or i == 1 and ITALIC or SERIF }, floor(px * (q and 0.1 or 0.55)))
                local question = b[#b]
                if i == 4 or i == 6 or i == 8 then -- keep question and answer together
                    b[#b] = { h = question.h + part.h, draw = function(cx, cy, cw)
                        question.draw(cx, cy, cw)
                        part.draw(cx, cy + question.h, cw)
                    end }
                else
                    b[#b + 1] = part
                end
            end
        else
            if k == "photo" then
                local ww, hh = floor(iw * 0.8), floor(min(ih * 0.36, iw * 0.5))
                b[1] = { h = hh + m, draw = function(cx, cy, cw)
                    local fx = cx + floor((cw - ww) / 2)
                    self:frame(fx, cy, ww, hh, l * 2, pal.white)
                    self:frame(fx + m, cy + m, ww - 2 * m, hh - 2 * m, l, pal.light)
                    local s = floor(hh * 0.62)
                    self:room(d.room, fx + ww - s - 2 * m, cy + m + floor(hh * 0.06), floor(s * 0.8))
                    local p = Art.pen(self.bb, fx + 2 * m, cy + hh - m - s, s, s)
                    p:oval(50, 36, 18, 22, pal.dark):poly({ 10, 100, 18, 72, 42, 60, 58, 60, 82, 72, 90, 100 }, pal.dark)
                end }
            end
            if d.motive then -- a photograph clipped to the paper
                local s = floor(min(iw * 0.36, ih * 0.3))
                b[1] = { h = s + m, draw = function(cx, cy, cw) self:portrait(d.motive, cx + cw - s, cy, s) self:fit(self.story.suspects[d.motive].full, cx, cy, cw - s - m, s, self.fs * 1.3, font) end }
            end
            for _i, t in ipairs(d.body) do b[#b + 1] = self:paragraph(t, iw, px * 1.4, { font = font, leading = 0.45 }, px * 1.4) end
            if d.room then
                b[#b + 1] = self:paragraph(T(self.story.kind == "time" and _("Filed under: %1") or self.story.kind == "table" and _("Found at: %1") or _("Found in: %1"), self.story.rooms[d.room].label), iw, px * 0.85, { font = SANS }, px)
            end
        end
        if d.fact then
            local fh = self:textbox(d.fact, iw - 2 * m, px, { font = BOLD })
            local hh = fh:getSize().h + floor(px * 1.6) + 2 * m
            fh:free()
            b[#b + 1] = { h = hh + m, draw = function(cx, cy, cw)
                self:frame(cx, cy, cw, hh, l, pal.white)
                self:text(_("Noted:"), cx + m, cy + floor(m / 2), cw - 2 * m, px * 0.85, { font = ITALIC })
                self:text(d.fact, cx + m, cy + floor(px * 1.5) + floor(m / 2), cw - 2 * m, px, { font = BOLD })
            end }
        end
        return b
    end, ix, iy, iw, ih)
    self:button(_("Back"), x, y + h - btn, w, btn, function() self:closeDoc() end)
end
function CaseView:closeDoc()
    local page = self.back_page
    self:go(self.back_view or "scene", true)
    self.page = page or 1
end

function CaseView:viewFile(x, y, w, h)
    self:flow(function(px)
        local ch = floor(min(px * 5.2, h / 4))
        local b = {}
        for _i, d in ipairs(self.story.docs) do
            if self.state.read[d.id] then b[#b + 1] = { h = ch + self.m, draw = function(cx, cy, cw) self:docCard(d, cx, cy, cw, ch, true) end } end
        end
        if #b == 0 then b[1] = self:paragraph(_("The file is empty. Examine the body, search the rooms and interview everybody. Each paper you read is kept here."), w, px * 1.1, { font = SERIF }) end
        local rest = #self.story.docs - self:readCount()
        if rest > 0 then b[#b + 1] = self:paragraph(T(_("Still to be found: %1"), rest), w, px, { font = ITALIC }) end
        return b
    end, x, y, w, h)
end

function CaseView:viewBoard(x, y, w, h)
    local n, marks = self.story.n, self.state.marks
    local __, room_of, ___, wroom = Notes.effective(n, marks)
    local ax, ay, aw, ah, bx, by, bw, bh = self:split(x, y, w, h, 0.45)
    self:scene(ax, ay, aw, ah, function(i)
        if not self.selected then
            UIManager:show(InfoMessage:new{ text = _("First tap a suspect or a weapon, then the place where you think they were."), timeout = 4 })
            return
        end
        Notes.tick(n, marks, self.selected[1] == 1 and Engine.cellId(1, self.selected[2], i) or Engine.cellId(3, self.selected[2], i))
        self.selected = nil
        self:refresh("ui")
        self.plugin:save()
    end, function(i, r)
        local side = r.ew > r.eh * 1.3
        local s = floor(side and min(r.eh, (r.ew - self.l * 4) / 2) or min(r.ew, (r.eh - self.l * 4) / 2, r.ew))
        if not side and r.eh < r.ew * 1.6 then s = floor(min(r.eh, (r.ew - self.l * 3) / 2)) side = true end
        for k = 1, n do
            if room_of[k] == i then self:portrait(k, r.ex + floor((r.ew - (side and 2 * s or s)) / 2), r.ey, s) end
            if wroom[k] == i then self:weapon(k, r.ex + floor((r.ew - (side and 2 * s or s)) / 2) + (side and s + self.l * 3 or 0), r.ey + (side and 0 or s + self.l * 3), s) end
        end
    end)
    local strip = floor(min(bh * 0.36, self.fs * 7))
    self:clueStrip(bx, by + bh - strip, bw, strip)
    local function pick(cat, map, block)
        return function(i)
            if self.selected and self.selected[1] == cat and self.selected[2] == i then
                if map[i] then marks[Engine.cellId(block, i, map[i])] = nil end -- second tap takes it off the board
                self.selected = nil
            else
                self.selected = { cat, i }
            end
            self:refresh("ui")
            self.plugin:save()
        end
    end
    self:tray(bx, by, bw, bh - strip - self.m, pick(1, room_of, 1), pick(3, wroom, 3), self.selected)
end

function CaseView:viewNotes(x, y, w, h)
    local n, marks, l = self.story.n, self.state.marks, self.l
    local eff = Notes.effective(n, marks)
    local wide = w > h * 1.15
    local strip = floor(min(h * 0.24, self.fs * 7))
    local gx, gy, gw, gh = x, y, w, h - strip - self.m
    if wide then gw, gh = floor(min(w * 0.62, h)), h end
    -- Staircase: suspects x (rooms, weapons), then weapons x rooms. Names go in the headers.
    local c = floor(min(gw / (2 * n + 2.6), gh / (2 * n + 3.4)))
    local head_w = min(gw - 2 * n * c - l, floor(c * 3.4))
    local head_h = min(gh - 2 * n * c - l, floor(c * 4))
    local ox = gx + floor((gw - head_w - 2 * n * c) / 2) + head_w
    local oy = gy + head_h
    local hs = c - 3 * l
    for j = 1, n do
        for b = 0, 1 do
            local cx = ox + (b * n + j - 1) * c
            self:frame(cx, oy - head_h, c + l, head_h + l, l, pal.white)
            if b == 0 then self:room(j, cx + 2 * l, oy - hs - l, hs) else self:weapon(j, cx + 2 * l, oy - hs - l, hs) end
            self:fitUp((b == 0 and self.story.rooms or self.story.weapons)[j].label, cx + l * 2, oy - head_h + l * 2, c - l * 3, head_h - hs - l * 4, self.fs * 0.85)
        end
    end
    for i = 1, 2 * n do
        local cy = oy + (i - 1) * c
        self:frame(ox - head_w, cy, head_w + l, c + l, l, pal.white)
        local s = c - 3 * l
        local k = i <= n and i or i - n
        if i <= n then self:portrait(k, ox - head_w + 2 * l, cy + 2 * l, s) else self:weapon(k, ox - head_w + 2 * l, cy + 2 * l, s) end
        self:fit((i <= n and self.story.suspects[k].name or self.story.weapons[k].label), ox - head_w + s + 4 * l, cy + 2 * l, head_w - s - 5 * l, s, self.fs * 0.85)
    end
    for b = 1, 3 do
        for i = 1, n do
            for j = 1, n do
                local cx = ox + ((b == 2 and n or 0) + j - 1) * c
                local cy = oy + ((b == 3 and n or 0) + i - 1) * c
                self:frame(cx, cy, c + l, c + l, l, pal.white)
                local id = Engine.cellId(b, i, j)
                local p = Art.pen(self.bb, cx, cy, c + l, c + l)
                if eff[id] == true then p:oval(50, 50, 34, 34, marks[id] and pal.green or pal.grey, true)
                elseif marks[id] == false then p:line(24, 24, 76, 76, pal.red, 10):line(76, 24, 24, 76, pal.red, 10)
                elseif eff[id] == false then p:oval(50, 50, 7, 7, pal.grey) end
                self:hit(cx, cy, c, c, function() Notes.cycle(n, marks, id) self:refresh("ui") self.plugin:save() end,
                    function() Notes.tick(n, marks, id) self:refresh("ui") self.plugin:save() end)
            end
        end
    end
    for k = 0, 2 do -- heavier lines between the blocks
        paint(self.bb, ox + k * n * c - l, oy - head_h, l * 3, head_h + (k < 2 and 2 or 1) * n * c, pal.black)
        paint(self.bb, ox - head_w, oy + k * n * c - l, head_w + (k < 2 and 2 or 1) * n * c, l * 3, pal.black)
    end
    local qx, qy, qs = ox + n * c + self.m, oy + n * c + self.m, n * c - 2 * self.m
    self:fit(_("Tap: cross, then tick. Hold: tick at once."), qx, qy, qs, floor(qs * 0.45), self.fs * 0.8)
    local bh = floor(min(qs * 0.42, self.fs * 3))
    self:button(_("Hint"), qx, qy + qs - bh, qs, bh, function() self:hint() end)
    if wide then
        local sx = gx + gw + self.m
        self:clueStrip(sx, y, w - gw - self.m, min(h, floor(self.fs * 14)))
    else
        self:clueStrip(x, y + h - strip, w, strip)
    end
end

function CaseView:viewAccuse(x, y, w, h)
    local o = self.story
    local a = self.accusation or {}
    self.accusation = a
    local rows = {
        { key = "who", title = _("Who did it?"), list = o.suspects, draw = self.portrait, name = "name" },
        o.crime[1] == 2 and { key = "what", title = _("With what?"), list = o.weapons, draw = self.weapon, name = "label" }
            or { key = "what", title = o.kind == "time" and _("At what hour?") or _("Where?"), list = o.rooms, draw = self.room, name = "label" },
        { key = "why", title = _("And why?"), list = o.motives },
    }
    local by_name = {} -- suspect order would give the motive's owner away
    for i = 1, o.n do by_name[i] = i end
    table.sort(by_name, function(p, q) return o.motives[p][1] < o.motives[q][1] end)
    local btn, g = floor(self.fs * 2.8), self.m
    local rh = floor((h - btn - 3 * g) / 3)
    local th = floor(min(self.fs * 1.7, rh * 0.2))
    for r, row in ipairs(rows) do
        local ry = y + (r - 1) * (rh + g)
        self:fit(row.title, x, ry, w, th, self.fs * 1.2, BOLD)
        local cw = floor((w - g * (o.n - 1)) / o.n)
        local ch = rh - th - self.l * 2
        for k = 1, o.n do
            local i = row.draw and k or by_name[k]
            local cx, cy = x + (k - 1) * (cw + g), ry + th + self.l * 2
            local sel = a[row.key] == i
            self:frame(cx, cy, cw, ch, sel and self.l * 5 or self.l, pal.white)
            local p = self.l * 6
            if row.draw then
                local lh = floor(min(ch * 0.34, self.fs * 2.6))
                local s = floor(min(cw - 2 * p, ch - lh - 2 * p))
                row.draw(self, i, cx + floor((cw - s) / 2), cy + p, s)
                self:fit(row.list[i][row.name], cx + p, cy + p + s, cw - 2 * p, lh, self.fs * 0.9)
            else
                self:fit(row.list[i][1], cx + p, cy + p, cw - 2 * p, ch - 2 * p, self.fs * 1.05)
            end
            self:hit(cx, cy, cw, ch, function() a[row.key] = not sel and i or nil self:refresh("ui") end)
        end
    end
    local left = RULES[o.level].wrong
    local label = left and T(_("Accuse (%1 left)"), left - self.state.wrong) or _("Accuse")
    self:button(label, x, y + h - btn, w, btn, function() self:accuse() end, a.who and a.what and a.why)
end

function CaseView:accuse()
    local o, a = self.story, self.accusation
    if not (a.who and a.what and a.why) then
        UIManager:show(InfoMessage:new{ text = _("Choose a killer, the missing fact and a motive first.") })
        return
    end
    UIManager:show(ConfirmBox:new{
        text = T(_("Accuse %1 of the murder?"), o.suspects[a.who].full),
        ok_text = _("Accuse"),
        ok_callback = function()
            local sol = o.solution
            local right = (a.who == sol.killer and 1 or 0) + (a.what == (o.crime[1] == 2 and sol.weapon or sol.room) and 1 or 0) + (a.why == sol.killer and 1 or 0)
            if right == 3 then
                self:finish(true)
                return
            end
            self.state.wrong = self.state.wrong + 1
            local limit = RULES[o.level].wrong
            if limit and self.state.wrong >= limit then
                self:finish(false)
                return
            end
            local text = _("The case does not hold. Something in it is wrong, and the killer is watching you.")
            if o.level <= 2 then text = text .. "\n\n" .. T(_("%1 of your 3 answers are right."), right) end
            UIManager:show(InfoMessage:new{ text = text })
            self:refresh("ui")
            self.plugin:save()
        end,
    })
end
function CaseView:finish(won)
    self.state.solved, self.state.won = true, won
    self.plugin:recordResult(self.story, self.state, won)
    self:go("finale")
end

function CaseView:viewFinale(x, y, w, h)
    local o, sol = self.story, self.story.solution
    local ax, ay, aw, ah, bx, by, bw, bh = self:split(x, y, w, h, 0.36)
    self:frame(ax, ay, aw, ah, self.l * 2, pal.light)
    local s = floor(min(ah * 0.8, aw * 0.5))
    local px, py = ax + floor((aw - s) / 2) - floor(aw * 0.12), ay + floor((ah - s) / 2)
    self:portrait(sol.killer, px, py, s)
    for i = 0, 5 do paint(self.bb, px + floor(s * (0.04 + i * 0.18)), ay + self.l * 2, max(2, floor(s / 34)), ah - 4 * self.l, pal.black) end
    local t = floor(min(ah * 0.38, aw * 0.22))
    self:weapon(sol.weapon, px + s + self.m, py, t)
    self:room(sol.room, px + s + self.m, py + s - t, t)
    local btn = floor(self.fs * 2.6)
    self:flow(function(fpx)
        local b = { self:paragraph(self.state.won and _("Case solved") or _("The killer got away"), bw, fpx * 1.6, { font = "NotoSerif-Bold.ttf", align = "center" }) }
        if not self.state.won then b[#b + 1] = self:paragraph(_("The wrong person was led away. Weeks later, the truth came out:"), bw, fpx * 1.05, { font = SERIF }) end
        for _i, tx in ipairs(o.epilogue) do b[#b + 1] = self:paragraph(tx, bw, fpx * 1.08, { font = SERIF }) end
        b[#b + 1] = self:paragraph(T(_("%1 · wrong accusations: %2 · hints: %3 · case %4"), RULES[o.level].name, self.state.wrong, self.state.hints, self.state.count or 1), bw, fpx * 0.85, { align = "center" })
        return b
    end, bx, by, bw, bh - btn - self.m)
    self:button(_("A new case"), bx, by + bh - btn, bw, btn, function() self.plugin:chooseLevel() end, true)
end

--[[ Hints: a nudge, then which evidence to compare, then the answer ]]
function CaseView:hint()
    local o, st = self.story, self.state
    if st.solved then return end
    local eff = Notes.effective(o.n, st.marks)
    for id, value in pairs(eff) do
        if Engine.truth(o.case, id) ~= value then
            self:spendHint(function()
                UIManager:show(ConfirmBox:new{
                    text = _("Something in your notes cannot be right."), ok_text = _("Remove errors"),
                    ok_callback = function()
                        for c, v in pairs(st.marks) do if Engine.truth(o.case, c) ~= v then st.marks[c] = nil end end
                        self:refresh("ui")
                        self.plugin:save()
                    end,
                })
            end)
            return
        end
    end
    local h = Engine.hint(o.case, eff)
    if not h then
        UIManager:show(InfoMessage:new{ text = _("Your notes are complete and correct. Time to accuse somebody.") })
        return
    end
    local docs = {}
    for _i, c in ipairs(h.clues) do
        for _k, d in ipairs(o.docs) do if d.clue == c then docs[#docs + 1] = d end end
    end
    local function dialog(stage)
        local a, b = self:entityName(h.a), self:entityName(h.b)
        local text
        local buttons = {}
        local dlg
        if stage == 1 then
            text = T(_("Think about %1 and %2. You can settle that now."), a, b)
            buttons[1] = { { text = _("Which evidence?"), callback = function() UIManager:close(dlg) dialog(2) end } }
        elseif stage == 2 then
            if #docs == 0 then
                text = _("Your own notes already settle this. Look at what you have ticked and crossed.")
            else
                text = #docs == 1 and _("This is enough, together with your notes and the coroner's report:") or _("Compare these two, with your notes and the coroner's report. Remember that the killer lies:")
                for _i, d in ipairs(docs) do
                    local where = self.state.read[d.id] and d.title or T(_("%1 (not read yet)"), d.title)
                    buttons[#buttons + 1] = { { text = where, callback = function() UIManager:close(dlg) self:openDoc(d.id) end } }
                end
            end
            buttons[#buttons + 1] = { { text = _("Tell me the answer"), callback = function() UIManager:close(dlg) dialog(3) end } }
        else
            text = h.value and T(_("%1 and %2 belong together."), a, b) or T(_("%1 and %2 do not belong together."), a, b)
            text = text:gsub("^%l", string.upper)
            buttons[1] = { { text = _("Write it in my notes"), callback = function()
                UIManager:close(dlg)
                if h.value then Notes.tick(o.n, st.marks, h.id) else st.marks[h.id] = false end
                self:refresh("ui")
                self.plugin:save()
            end } }
        end
        buttons[#buttons + 1] = { { text = _("Close"), callback = function() UIManager:close(dlg) end } }
        dlg = ButtonDialog:new{ title = text, title_align = "center", buttons = buttons, width_factor = 0.85 }
        UIManager:show(dlg)
    end
    if st.hint_id == h.id then dialog(1) else self:spendHint(function() st.hint_id = h.id dialog(1) end) end
end
function CaseView:spendHint(fn)
    local limit = RULES[self.story.level].hints
    if limit and self.state.hints >= limit then
        UIManager:show(InfoMessage:new{ text = limit == 0 and _("There are no hints on Expert. You are on your own, Inspector.") or _("You have used all the hints for this case.") })
        return
    end
    self.state.hints = self.state.hints + 1
    self.plugin:save()
    fn()
end

function CaseView:menu()
    local dlg
    local function item(text, fn) return { { text = text, callback = function() UIManager:close(dlg) fn() end } } end
    local limit = RULES[self.story.level].hints
    local buttons = {
        item(limit and T(_("Hint (%1 left)"), max(0, limit - self.state.hints)) or _("Hint"), function() self:hint() end),
        item(_("Read the opening again"), function() self:go("story") end),
        item(_("Clear my notes"), function()
            UIManager:show(ConfirmBox:new{ text = _("Erase all your marks?"), ok_text = _("Erase"), ok_callback = function()
                self.state.marks = {}
                self:refresh("ui")
                self.plugin:save()
            end })
        end),
        item(_("New case"), function() self.plugin:chooseLevel() end),
        item(_("Screen and text"), function() self.plugin:displaySettings() end),
        item(_("How to play"), function() self.plugin:help() end),
    }
    dlg = ButtonDialog:new{ title = T(_("Case %1 · %2"), self.state.count or 1, RULES[self.story.level].name), title_align = "center", buttons = buttons }
    UIManager:show(dlg)
end

--[[ Painting and input ]]
local TABS = { { "scene", _("Scene") }, { "file", _("File") }, { "board", _("Board") }, { "notes", _("Notes") }, { "accuse", _("Accuse") } }
local VIEWS = { story = "viewStory", scene = "viewScene", room = "viewRoom", doc = "viewDoc", file = "viewFile", board = "viewBoard", notes = "viewNotes", accuse = "viewAccuse", finale = "viewFinale" }

function CaseView:paintTo(bb)
    local W, H, m, l = self.dimen.w, self.dimen.h, self.m, self.l
    self.bb, self.hits, self.pages = bb, {}, 1
    bb:paintRect(0, 0, W, H, Blitbuffer.COLOR_WHITE)
    local top, tab = floor(self.fs * 2.5), floor(self.fs * 2.9)
    -- Title bar: menu, name, close
    local p = Art.pen(bb, 0, 0, top, top)
    for i = 0, 2 do p:rect(28, 32 + i * 16, 44, 6, pal.black) end
    self:hit(0, 0, floor(top * 1.4), top, function() self:menu() end)
    p = Art.pen(bb, W - top, 0, top, top)
    p:line(32, 32, 68, 68, pal.black, 7):line(68, 32, 32, 68, pal.black, 7)
    self:hit(W - floor(top * 1.4), 0, floor(top * 1.4), top, function() self:onClose() end)
    self:fit(self.story.title, top + m, l * 2, W - 2 * top - 2 * m, top - l * 4, self.fs * 1.05, "NotoSerif-Bold.ttf")
    paint(bb, 0, top - l, W, l, pal.black)
    local with_tabs = self.view ~= "story"
    local y, h = top + m, H - top - 2 * m
    if with_tabs then
        h = h - tab
        local cw = floor(W / #TABS)
        for i, t in ipairs(TABS) do
            local target = t[1] == "accuse" and self.state.solved and "finale" or t[1]
            local name = t[1] == "accuse" and self.state.solved and _("Ending") or t[2]
            local here = self.view == target or (t[1] == "scene" and (self.view == "room" or self.view == "doc"))
            local tx = (i - 1) * cw
            self:button(name, tx, H - tab, i == #TABS and W - tx or cw + l, tab, function() self.selected = nil self:go(target) end, here)
        end
    end
    self[VIEWS[self.view]](self, m, y, W - 2 * m, h)
    self.bb = nil
end

function CaseView:find(pos, hold)
    for i = #self.hits, 1, -1 do
        local r = self.hits[i]
        if pos.x >= r.x and pos.x < r.x + r.w and pos.y >= r.y and pos.y < r.y + r.h and (not hold or r.hold) then return r end
    end
end
function CaseView:onTap(_arg, ges)
    local r = self:find(ges.pos)
    if r then r.fn() end
    return true
end
function CaseView:onHold(_arg, ges)
    local r = self:find(ges.pos, true)
    if r then r.hold() end
    return true
end
function CaseView:onSwipe(_arg, ges)
    if ges.direction == "west" then self:onNextPage() elseif ges.direction == "east" then self:onPrevPage()
    elseif ges.direction == "south" and self.view == "doc" then self:closeDoc() end
    return true
end
function CaseView:turn(by)
    if self.view == "board" or self.view == "notes" then
        self.clue_at = self.clue_at + by
        self:refresh("ui")
    elseif self.page + by >= 1 and self.page + by <= (self.pages or 1) then
        self.page = self.page + by
        self:refresh("partial")
    end
    return true
end
function CaseView:onNextPage() return self:turn(1) end
function CaseView:onPrevPage() return self:turn(-1) end

function CaseView:onShow() self:refresh("full") end
function CaseView:onClose()
    if self.view == "doc" then self:closeDoc() return true end
    if self.view == "room" then self:go("scene") return true end
    UIManager:close(self)
    return true
end
function CaseView:onCloseWidget()
    Art.clearTiles()
    self.plugin:save(true)
    self.plugin.view = nil
    UIManager:setDirty(nil, "full")
end
function CaseView:onSuspend() self.plugin:save(true) end
function CaseView:onFlushSettings() self.plugin:save(true) end

return CaseView
