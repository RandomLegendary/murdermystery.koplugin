--[[-- The player's conclusions: ticks and crosses, and what follows from them. --]]
local Engine = require("engine")
local Notes = {}
local id, parts = Engine.cellId, Engine.cellParts

-- Combine ticks: suspect-room, suspect-weapon and weapon-room imply each other.
local function closure(n, marks)
    local room, weapon, wroom = {}, {}, {} -- by suspect, by suspect, by weapon
    local ok = true
    local function set(t, k, v)
        if t[k] == nil then
            for k2 = 1, n do if t[k2] == v then ok = false end end
            t[k] = v
            return true
        end
        if t[k] ~= v then ok = false end
    end
    for cell, value in pairs(marks) do
        if value then
            local b, i, j = parts(cell)
            set(b == 1 and room or b == 2 and weapon or wroom, i, j)
        end
    end
    local changed = true
    while changed and ok do
        changed = false
        for s = 1, n do
            if room[s] and weapon[s] and set(wroom, weapon[s], room[s]) then changed = true end
            if weapon[s] and wroom[weapon[s]] and set(room, s, wroom[weapon[s]]) then changed = true end
            if room[s] then
                for w = 1, n do
                    if wroom[w] == room[s] and set(weapon, s, w) then changed = true end
                end
            end
        end
    end
    return room, weapon, wroom, ok
end

--- All marks including implied ones: { [cell] = true/false }, plus who is where.
function Notes.effective(n, marks)
    local room, weapon, wroom = closure(n, marks)
    local out = {}
    for b, t in ipairs({ room, weapon, wroom }) do
        for i = 1, n do
            for j = 1, n do
                local c = id(b, i, j)
                if t[i] == j then
                    out[c] = true
                elseif marks[c] == false or t[i] then
                    out[c] = false
                else
                    for k = 1, n do if t[k] == j then out[c] = false end end
                end
            end
        end
    end
    return out, room, weapon, wroom
end

function Notes.tick(n, marks, cell)
    local b, i, j = parts(cell)
    for k = 1, n do -- one tick per row and column
        if marks[id(b, i, k)] then marks[id(b, i, k)] = nil end
        if marks[id(b, k, j)] then marks[id(b, k, j)] = nil end
    end
    marks[cell] = true
    -- A new tick wins over older ones that contradict it
    local _, _, _, ok = closure(n, marks)
    if not ok then
        local others = {}
        for other, value in pairs(marks) do
            if value and other ~= cell then others[#others + 1] = other end
        end
        table.sort(others)
        for _, other in ipairs(others) do -- dropping one is usually enough
            marks[other] = nil
            _, _, _, ok = closure(n, marks)
            if ok then break end
            marks[other] = true
        end
        if not ok then
            for _, other in ipairs(others) do marks[other] = nil end
        end
    end
end

--- blank -> cross -> tick -> blank
function Notes.cycle(n, marks, cell)
    if marks[cell] == nil then marks[cell] = false
    elseif marks[cell] == false then Notes.tick(n, marks, cell)
    else marks[cell] = nil end
end

return Notes
