--[[--
Case generator and solver. Pure Lua: no KOReader dependency.

A case has N suspects, N rooms and N weapons. Each suspect was in exactly one
room with exactly one weapon; the killer is whoever matches the crime scene. A "world" is one complete assignment, given by two
permutations (suspect -> room, suspect -> weapon). Clues are predicates on worlds.

Categories: 1 = suspect, 2 = room, 3 = weapon. Rooms are in a line, so a room's
index is also its position. With crime.ring set they are in a circle instead
(seats at a table): "adj" wraps around, "cw" is one place clockwise, "left" is unused.
--]]

local Engine = {
    VERSION = 2, -- bump whenever the same number would give a different case
    MAX_NUMBER = 999999999,
}

-- Every suspect testifies and only the killer lies; documents are always true.
-- `combo` is how many pieces of evidence one deduction may need at once.
local LEVELS = {
    { n = 3, combo = 1, min_docs = 3, weights = { same = 2, ["not"] = 4, either = 2, left = 1, cw = 1 } },
    { n = 4, combo = 2, min_docs = 3, weights = { same = 1, ["not"] = 3, either = 3, left = 3, adj = 3, cw = 2 } },
    { n = 5, combo = 2, min_docs = 4, weights = { same = 1, ["not"] = 3, either = 4, left = 4, adj = 4, cw = 3 } },
    { n = 5, combo = 2, min_docs = 3, weights = { either = 3, left = 4, adj = 5, cw = 4, xor = 4 } },
}
Engine.LEVELS = LEVELS
local CLUE_TYPES = { "same", "not", "either", "left", "adj", "cw", "xor" }

-- Own generator, so that a case number gives the same case on every device.
local RNG = {}
RNG.__index = RNG
function Engine.newRNG(seed)
    local r = setmetatable({ s = seed % 2147483646 + 1 }, RNG)
    for _ = 1, 8 do r:next() end
    return r
end
function RNG:next()
    self.s = (self.s * 48271) % 2147483647
    return self.s
end
function RNG:int(n) -- 1..n
    return math.floor(self:next() / 2147483647 * n) + 1
end
function RNG:pick(t) return t[self:int(#t)] end
function RNG:shuffle(t)
    for i = #t, 2, -1 do
        local j = self:int(i)
        t[i], t[j] = t[j], t[i]
    end
    return t
end

local perm_cache = {}
local function permutations(n)
    if perm_cache[n] then return perm_cache[n] end
    local out, cur, used = {}, {}, {}
    local function rec(k)
        if k > n then
            local p = { inv = {} }
            for i = 1, n do
                p[i] = cur[i]
                p.inv[cur[i]] = i
            end
            out[#out + 1] = p
            return
        end
        for v = 1, n do
            if not used[v] then
                used[v], cur[k] = true, v
                rec(k + 1)
                used[v] = false
            end
        end
    end
    rec(1)
    perm_cache[n] = out
    return out
end

-- Which suspect is tied to this entity?
local function who(cat, i, R, W)
    if cat == 1 then return i end
    if cat == 2 then return R.inv[i] end
    return W.inv[i]
end

-- Clue fields: t = type, then a, b, c, d = entities, each { category, index }.
local function holds(c, R, W, crime)
    local t = c.t
    if t == "say" then
        local inner = holds(c.c, R, W, crime)
        if who(crime[1], crime[2], R, W) == c.s then return not inner end
        return inner
    end
    local a, b = who(c.a[1], c.a[2], R, W), who(c.b[1], c.b[2], R, W)
    if t == "same" then return a == b end
    if t == "not" then return a ~= b end
    if t == "left" then return R[a] < R[b] end
    if t == "adj" then
        local d = R[a] - R[b]
        return d == 1 or d == -1 or (crime.ring and (d == crime.ring - 1 or d == 1 - crime.ring)) or false
    end
    if t == "cw" then return R[a] == R[b] % crime.ring + 1 end
    if t == "either" then return a == b or a == who(c.c[1], c.c[2], R, W) end
    -- xor: exactly one of (a goes with b), (c goes with d)
    return (a == b) ~= (who(c.c[1], c.c[2], R, W) == who(c.d[1], c.d[2], R, W))
end

--[[ Grid cells. Block 1: suspect x room, 2: suspect x weapon, 3: weapon x room. ]]
function Engine.cellId(block, i, j) return (block - 1) * 25 + (i - 1) * 5 + j end
function Engine.cellParts(id)
    id = id - 1
    return math.floor(id / 25) + 1, math.floor(id % 25 / 5) + 1, id % 5 + 1
end
local function allCells(n)
    local cells = {}
    for block = 1, 3 do
        for i = 1, n do
            for j = 1, n do
                cells[#cells + 1] = { id = Engine.cellId(block, i, j), block = block, i = i, j = j }
            end
        end
    end
    return cells
end
local function cellTrue(cell, R, W)
    if cell.block == 1 then return R[cell.i] == cell.j end
    if cell.block == 2 then return W[cell.i] == cell.j end
    return R[W.inv[cell.i]] == cell.j
end
local function cellEntities(cell)
    if cell.block == 1 then return { 1, cell.i }, { 2, cell.j } end
    if cell.block == 2 then return { 1, cell.i }, { 3, cell.j } end
    return { 3, cell.i }, { 2, cell.j }
end

-- Worlds are numbered; world_r / world_w give the permutations of each.
local world_cache = {}
local function worldSet(n)
    if world_cache[n] then return world_cache[n] end
    local perms, set = permutations(n), { r = {}, w = {}, all = {} }
    local k = 0
    for i = 1, #perms do
        for j = 1, #perms do
            k = k + 1
            set.r[k], set.w[k], set.all[k] = perms[i], perms[j], k
        end
    end
    world_cache[n] = set
    return set
end
local function filterClue(set, worlds, clue, crime, tables)
    local out, k = {}, 0
    if tables then -- precomputed truth of every clue in every world
        local truth = tables[clue]
        if not truth then
            truth = {}
            for i = 1, #set.all do truth[i] = holds(clue, set.r[i], set.w[i], crime) end
            tables[clue] = truth
        end
        for i = 1, #worlds do
            local w = worlds[i]
            if truth[w] then
                k = k + 1
                out[k] = w
            end
        end
        return out
    end
    for i = 1, #worlds do
        local w = worlds[i]
        if holds(clue, set.r[w], set.w[w], crime) then
            k = k + 1
            out[k] = w
        end
    end
    return out
end

-- Cells not in `known` that have the same value in every given world.
local function forcedCells(set, worlds, cells, known)
    if #worlds == 0 then return {} end
    local open, first = {}, {}
    for _, cell in ipairs(cells) do
        if known[cell.id] == nil then
            open[#open + 1] = cell
            first[cell.id] = cellTrue(cell, set.r[worlds[1]], set.w[worlds[1]])
        end
    end
    for i = 2, #worlds do
        local R, W = set.r[worlds[i]], set.w[worlds[i]]
        local k = 1
        while k <= #open do
            local cell = open[k]
            if cellTrue(cell, R, W) ~= first[cell.id] then
                open[k] = open[#open]
                open[#open] = nil
            else
                k = k + 1
            end
        end
        if #open == 0 then break end
    end
    local out = {}
    for _, cell in ipairs(open) do
        out[#out + 1] = { cell = cell, value = first[cell.id] }
    end
    -- Positive findings are the most useful; then keep a stable order.
    table.sort(out, function(x, y)
        if x.value ~= y.value then return x.value end
        return x.cell.id < y.cell.id
    end)
    return out
end

--[[ Find the next thing a player can work out from the grid so far (`worlds` are
those compatible with it) and as few clues as possible. Returns the new cells and
the clue numbers used. An empty clue list means the grid alone is enough. ]]
local function nextStep(set, tables, worlds, clues, crime, cells, known, combo)
    local forced = forcedCells(set, worlds, cells, known)
    if #forced > 0 then return forced, {} end
    local subs = {}
    for i, clue in ipairs(clues) do
        subs[i] = filterClue(set, worlds, clue, crime, tables)
        if #subs[i] < #worlds then
            forced = forcedCells(set, subs[i], cells, known)
            if #forced > 0 then return forced, { i } end
        end
    end
    if combo < 2 then return end
    for i = 1, #clues - 1 do
        for j = i + 1, #clues do
            forced = forcedCells(set, filterClue(set, subs[i], clues[j], crime, tables), cells, known)
            if #forced > 0 then return forced, { i, j } end
        end
    end
end

local function learn(set, worlds, known, forced)
    for _, f in ipairs(forced) do known[f.cell.id] = f.value end
    local out = {}
    for i = 1, #worlds do
        local w, ok = worlds[i], true
        for _, f in ipairs(forced) do
            if cellTrue(f.cell, set.r[w], set.w[w]) ~= f.value then
                ok = false
                break
            end
        end
        if ok then out[#out + 1] = w end
    end
    return out
end

-- Solve step by step. `repair` is called when stuck and appends a clue.
local function solve(n, clues, crime, combo, repair)
    local set, cells, known, tables = worldSet(n), allCells(n), {}, {}
    local worlds, steps = set.all, 0
    while #worlds > 1 do
        local forced = nextStep(set, tables, worlds, clues, crime, cells, known, combo)
        if forced then
            worlds = learn(set, worlds, known, forced)
            steps = steps + 1
        else
            repair(cells, known)
        end
    end
    return steps
end

function Engine.countSolutions(case)
    local set = worldSet(case.n)
    local worlds = set.all
    for _, clue in ipairs(case.clues) do worlds = filterClue(set, worlds, clue, case.crime) end
    return #worlds, set.r[worlds[1]], set.w[worlds[1]]
end

local function eq(a, b) return a[1] == b[1] and a[2] == b[2] end

-- A random clue of type t that is true in (R, W), or false if `want` is false.
local function randomClue(rng, t, n, R, W, crime, want, speaker)
    for _ = 1, 60 do
        local c = { t = t, v = rng:int(3) }
        local function ent(not_cat)
            local cat
            repeat cat = rng:int(3) until cat ~= not_cat
            return { cat, rng:int(n) }
        end
        local ok
        if t == "left" or t == "adj" or t == "cw" then
            c.a = { rng:int(2) == 1 and 1 or 3, rng:int(n) }
            c.b = ent()
            ok = not eq(c.a, c.b)
        elseif t == "either" then
            c.a = { rng:int(2) == 1 and 1 or 3, rng:int(n) }
            c.b = ent(c.a[1])
            c.c = { c.b[1], rng:int(n) }
            ok = c.b[2] ~= c.c[2]
            if c.b[2] > c.c[2] then c.b, c.c = c.c, c.b end
        else
            local cells = { { 1, 2 }, { 1, 3 }, { 3, 2 } }
            local p = rng:pick(cells)
            c.a, c.b, ok = { p[1], rng:int(n) }, { p[2], rng:int(n) }, true
            if t == "xor" then
                p = rng:pick(cells)
                c.c, c.d = { p[1], rng:int(n) }, { p[2], rng:int(n) }
                ok = not (eq(c.a, c.c) or eq(c.b, c.d))
            end
        end
        if ok and speaker and (t == "same" or t == "not") then
            -- "I didn't have the murder weapon" is what anybody would say.
            ok = not (eq(c.a, { 1, speaker }) and eq(c.b, crime))
        elseif ok and t == "same" then
            -- Evidence never simply names the killer.
            ok = not (c.a[1] == 1 and eq(c.b, crime))
        end
        if ok and holds(c, R, W, crime) == want then return c end
    end
end

local function clueKey(c)
    local s = c.t
    for _, k in ipairs({ "a", "b", "c", "d" }) do
        if type(c[k]) == "table" and c[k][1] then s = s .. ":" .. c[k][1] .. "." .. c[k][2] end
    end
    return s
end

--- Build case `number` (1..MAX_NUMBER) at `level` (1..#LEVELS).
-- `ring`: positions are seats around a table rather than places in a line.
function Engine.generate(number, level, ring)
    local def = LEVELS[level]
    local n = def.n
    local set = worldSet(n)
    local rng = Engine.newRNG(number * 4 + level - 1)
    local perms = permutations(n)
    local R, W = rng:pick(perms), rng:pick(perms)
    -- The crime scene gives either the room or the weapon.
    local crime = { rng:int(2) + 1, rng:int(n), ring = ring and n or nil }
    local killer = who(crime[1], crime[2], R, W)

    local function usable(t)
        if t == "left" then return not ring end
        if t == "cw" then return ring end
        if t == "adj" then return not (ring and n == 3) end -- everybody is next to everybody
        return true
    end
    local bag, kinds = {}, {}
    for _, t in ipairs(CLUE_TYPES) do
        if usable(t) then
            for _ = 1, def.weights[t] or 0 do bag[#bag + 1] = t end
        end
    end
    for _, t in ipairs({ "same", "same", "not", "either", "left", "cw", "adj" }) do
        if usable(t) then kinds[#kinds + 1] = t end
    end

    local statements, clues, seen, worlds = {}, {}, {}, set.all
    for s = 1, n do
        local c
        repeat
            c = randomClue(rng, rng:pick(kinds), n, R, W, crime, s ~= killer, s)
        until c and not seen[clueKey(c)]
        seen[clueKey(c)] = true
        statements[s] = { t = "say", s = s, c = c }
        worlds = filterClue(set, worlds, statements[s], crime)
    end
    while #worlds > 1 do
        local c = randomClue(rng, rng:pick(bag), n, R, W, crime, true)
        if c and not seen[clueKey(c)] then
            local left = filterClue(set, worlds, c, crime)
            if #left < #worlds then
                seen[clueKey(c)] = true
                clues[#clues + 1] = c
                worlds = left
            end
        end
    end

    -- Drop evidence that isn't needed for a single solution.
    local base = set.all
    for _, c in ipairs(statements) do base = filterClue(set, base, c, crime) end
    local i = 1
    while i <= #clues and #clues > def.min_docs do
        local rest = base
        for j, c in ipairs(clues) do
            if j ~= i then rest = filterClue(set, rest, c, crime) end
        end
        if #rest == 1 then table.remove(clues, i) else i = i + 1 end
    end

    -- Make sure it can be solved in small steps: when stuck, add some evidence.
    local all = {}
    for _, c in ipairs(statements) do all[#all + 1] = c end
    for _, c in ipairs(clues) do all[#all + 1] = c end
    local steps = solve(n, all, crime, def.combo, function(cells, known)
        local options = {}
        for _, cell in ipairs(cells) do
            if known[cell.id] == nil and not cellTrue(cell, R, W) then
                options[#options + 1] = cell
            end
        end
        local a, b = cellEntities(rng:pick(options))
        all[#all + 1] = { t = "not", a = a, b = b, v = rng:int(3) }
    end)
    while #all < n + def.min_docs do
        local c = randomClue(rng, "not", n, R, W, crime, true)
        if c and not seen[clueKey(c)] then
            seen[clueKey(c)] = true
            all[#all + 1] = c
        end
    end

    -- Statements stay first, in suspect order; evidence is shuffled.
    local evidence = {}
    for k = #statements + 1, #all do evidence[#evidence + 1] = all[k] end
    rng:shuffle(evidence)
    local ordered = {}
    for _, c in ipairs(statements) do ordered[#ordered + 1] = c end
    for _, c in ipairs(evidence) do ordered[#ordered + 1] = c end

    local solution = { killer = killer, room = R[killer], weapon = W[killer], rooms = {}, weapons = {} }
    for s = 1, n do solution.rooms[s], solution.weapons[s] = R[s], W[s] end
    return {
        number = number, level = level, n = n, crime = crime, clues = ordered,
        statements = #statements, solution = solution, steps = steps,
        R = R, W = W, rng = rng,
    }
end

--- Is this grid cell true in the solution?
function Engine.truth(case, id)
    local block, i, j = Engine.cellParts(id)
    return cellTrue({ block = block, i = i, j = j }, case.R, case.W)
end

--- Next deduction, given correct marks { [cell id] = true/false }.
-- Returns entities a and b, whether they go together, the clue numbers, the cell id.
function Engine.hint(case, marks)
    local cells, known, forced = allCells(case.n), {}, {}
    for _, cell in ipairs(cells) do
        if marks[cell.id] ~= nil then forced[#forced + 1] = { cell = cell, value = marks[cell.id] } end
    end
    local set = worldSet(case.n)
    local worlds = learn(set, set.all, known, forced)
    local found, used = nextStep(set, {}, worlds, case.clues, case.crime, cells, known, 2)
    if not found then
        for _, cell in ipairs(cells) do -- not expected; still, never leave the player stuck
            if known[cell.id] == nil then
                found, used = { { cell = cell, value = cellTrue(cell, case.R, case.W) } }, {}
                break
            end
        end
    end
    if not found then return end
    local a, b = cellEntities(found[1].cell)
    return { a = a, b = b, value = found[1].value, clues = used, id = found[1].cell.id }
end

return Engine
