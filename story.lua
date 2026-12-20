--[[--
Turns the bare logic of a case into a story: a place, people, interviews and
papers. Text is composed from small pieces: "[a|b]" picks one at random (and may
be nested), "{x}" is filled in. Larger choices work like drawing from a bag: what
was used longest ago (or never) comes first. Hand-written lines appear once and
are then replaced by text from grammar.lua that never repeats. All choices are
recorded, so that a saved case can be rebuilt.

Key sentences must keep the exact logical meaning of their clue.
--]]

local Engine = require("engine")
local Data = require("data")
local Grammar = require("grammar")
local Lines = require("lines")
local Story = {}

local function cap(s) return (s:gsub("^%l", string.upper)) end

local VICTIM_ROLES = { "a [ruthless|celebrated|much-feared] [collector|impresario|financier|critic]", "the [last|only|eldest] heir to a [shipping|sugar|railway|newspaper] fortune", "a [judge|magistrate|surgeon|professor] with a long memory", "an [inventor|explorer|art expert] whose [best|only] idea was stolen", "a moneylender who [never forgot|never forgave|wrote everything down]", "a [blackmailer|matchmaker|fortune-teller] in expensive gloves", "a famous [tenor|playwright|chef|conjurer] past all glory", "a [publisher|diplomat|general] who had just changed a will" }

--[[ Papers that carry a key fact, {c}. ]]
local PAPERS = {
    { "Constable's notebook", "police", "[Took a walk round the premises.|Spoke to the staff, who are shaken.|Rain in my boots again.] [Established beyond doubt|Checked twice and confirmed]: {c} [The sergeant agrees.|I have underlined it.|No room for error here.]" },
    { "Servant's diary", "diary", "[My hands are still shaking.|I was told to say nothing, so I write it here.|I polish the silver and I notice things.] {c} [I would swear to it in church.|I have told nobody yet.|Nobody asked me, of course.]" },
    { "Telegram", "telegram", "REGARDING YOUR QUESTION STOP {C} STOP [CERTAIN OF THIS|CONFIRMED BY TWO PEOPLE|BURN AFTER READING] STOP" },
    { "Torn letter", "letter", "...and [whatever they tell you|no matter what the police think|before you judge anyone], remember this: {c} [I saw it with my own eyes.|I only wish I had spoken sooner.] The rest [has been torn away|is burned]." },
    { "Photograph", "photo", "On the back, in pencil: {c} [The flash went off by accident.|The date matches.|The print is still damp.]" },
    { "Porter's logbook", "ledger", "[23 items checked.|Lamps trimmed, doors locked.|Nothing to report but this.] {c} [Entry countersigned.|Signed in full, as per regulations.]" },
    { "Note in a coat pocket", "note", "[Keep this safe.|In case anything happens to me.|For the inspector only.] {c} [Do not trust anybody.|You did not get this from me.]" },
    { "Fingerprint report", "police", "[Seventeen prints compared.|The powder has told us something.|Results arrived by motorcycle.] The laboratory concludes: {c} [Margin of error: none.|The expert will testify.]" },
    { "Child's drawing", "note", "[A stick figure, a moon, a great deal of red crayon.|Drawn under the stairs, where no one looks.] The child explains: {c} [Children notice everything.|She is quite sure, and rather proud.]" },
    { "Telephone exchange slip", "ledger", "[Call connected, crossed line.|The operator listened in, against the rules.] She heard every word: {c} [She has since been suspended.|She wrote it down at once.]" },
    { "Page from the visitors' book", "diary", "[Most entries praise the food.|Someone has drawn a spider in the corner.] One does not: {c} [The signature is illegible; the fact has been verified.|The manager confirms it.]" },
    { "Photographer's contact sheet", "photo", "Frame [nine|fourteen|twenty-two], under the magnifying glass, settles it: {c} [The negative has not been altered.|Nobody knew they were being photographed.]" },
    { "Evening edition", "news", "[OUR REPORTER WAS ON THE SPOT.|EXCLUSIVE TO THIS PAPER.] This paper can reveal, and the police do not deny: {c} [More on page four.|The editor has seen the proof.]" },
    { "Laundry list", "ledger", "[Six collars, four cuffs, one stain that will not lift.|Returned: gloves, one pair, scorched.] And a remark from the laundry, since checked: {c}" },
    { "Dictaphone recording", "letter", "[A click. Breathing. Then a voice.|The wax is cracked but the voice is clear.] \"{c}\" [The recording ends there.|A door closes, and it stops.|The machine was still warm.]" },
    { "Carbon paper from a typewriter", "note", "Held up to the light, the [last|only] line can be read: {c} [The typist remembers it well.|The original is missing.]" },
    { "Dog walker's statement", "police", "[I pass every night at the same time.|The dog will not go near the place now.] I can tell you this for a fact: {c} [The dog noticed first.|I set my watch by it.]" },
    { "Entry in a pocket diary", "diary", "[The page is stuck down with jam.|The entry is in shorthand.] Deciphered, it reads: {c} [The next page is missing.|Below it, a single word: \"Trouble.\"]" },
    { "Janitor's postcard", "letter", "[Weather poor, knees worse.|Wish you were here instead of me.] You will never guess, so I shall tell you: {c} [Tell Mother not to worry.|Keep it to yourself.]" },
    { "Insurance inspector's memo", "legal", "Having [measured the corridors|examined every lock|questioned the staff], the company is satisfied of the following: {c} [Claim suspended.|File to remain open.]" },
    { "Writing on a steamed mirror", "note", "It had almost faded when we [breathed on the glass|boiled the kettle]: {c} [We copied it down at once.|Somebody wanted us to know, and it has proved to be true.]" },
    { "Anonymous tip", "telegram", "TO THE INSPECTOR STOP {C} STOP [CHECK IT YOURSELF|A FRIEND OF THE TRUTH|HAVE CHECKED AND SO SHOULD YOU] STOP [VERIFIED BY HEADQUARTERS|HEADQUARTERS HAS CONFIRMED THIS]" },
}

local RULES = { "Remember: the papers are genuine, and the innocent tell the truth. Only the killer lies to you.", "The laboratory vouches for every paper. The innocent are truthful, and whatever the killer told you is a lie.", "You may trust the papers. You may trust the innocent. The killer's testimony is false.", "Papers do not lie, and neither do the innocent. The killer does.", "One rule has never failed you: the papers are true, the innocent are honest, and the killer lies.", "Every paper here is genuine. Every statement is true, except the killer's." }

--[[ Wording of clues. Index 1 = positive, 2 = negative. ]]
local VERBS = {
    place = { s = { { "was", "spent the whole time", "stayed" }, { "was not", "was never", "at no point was" } }, w = { { "was", "was lying", "had been left" }, { "was not", "was never", "had not been left" } } },
    time = { s = { { "came", "called", "arrived" }, { "did not come", "did not call", "did not arrive" } }, w = { { "was brought in", "was carried into the house", "was seen arriving" }, { "was not brought in", "was not carried into the house", "was not seen arriving" } } },
    table = { s = { { "sat", "was sitting", "was seated" }, { "did not sit", "was not sitting", "was not seated" } }, w = { { "was", "was hidden", "had been tucked away" }, { "was not", "was never", "had not been hidden" } } },
}
VERBS.place.s[2][3] = "was certainly not"
local HAD = { { "had", "was carrying", "was holding on to" }, { "did not have", "was not carrying", "never had" } }
local REL = {
    row = { be = "was", before = { "further west than", "somewhere to the west of", "nearer the west end than" }, beside = { "in the room directly next to", "right next door to" } },
    tower = { be = "was", before = { "on a lower floor than", "lower in the building than", "somewhere below" }, beside = { "exactly one floor above or below", "exactly one floor away from" } },
    time = { be = "came", before = { "earlier than", "at an earlier hour than", "before" }, beside = { "exactly one hour before or after", "exactly one hour apart from" } },
    table = { be = "sat", beside = { "right beside", "in the seat next to", "elbow to elbow with" }, cw = { "exactly one place clockwise from", "in the very next seat clockwise from" } },
}
local HOURS = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve" }
local NUM = { "One", "Two", "Three", "Four", "Five" }

-- "[a|b]" and "{x}" expansion, shared by outlines and cases.
local function expand(self, text, extra)
    local guard = 0
    repeat
        local hits
        text, hits = text:gsub("%[([^%[%]]*)%]", function(body)
            local parts = {}
            for part in (body .. "|"):gmatch("(.-)|") do parts[#parts + 1] = part end
            return self.rng:pick(parts)
        end)
        guard = guard + 1
    until hits == 0 or guard > 12
    return (text:gsub("{([%w_]+)}", function(k)
        return extra and extra[k] or self.ctx[k] or "{" .. k .. "}"
    end))
end
local Outline = { expand = expand }
Outline.__index = Outline

--- Choose setting, people, motives and wording.
-- `memory` = { seen, walk }: `seen` maps list items to the case they were last used
-- in, `walk` is how far each text rule has got. `record`, if given, holds the
-- choices made when this case was first created, and memory is then not used.
function Story.outline(number, level, memory, record)
    local rng = Engine.newRNG(number * 4 + level + 1234567)
    -- Choices that are recorded use their own generator: replaying them must not
    -- change anything else.
    local draws = Engine.newRNG(number * 4 + level + 7654321)
    local n = Engine.LEVELS[level].n
    local o = setmetatable({ number = number, level = level, n = n, rng = rng, picks = {}, record = {} }, Outline)
    local seen = memory and memory.seen or {}
    o.walk = setmetatable({}, { __index = memory and memory.walk }) -- only what changes
    local calls = 0
    -- Text made by a rule; `key` gives a separate walk (one per weapon, say).
    local function make(rule, key, ok)
        calls = calls + 1
        local id = record and record[calls]
        local text
        for _ = 1, 400 do
            id = id or Grammar.draw(rule, o.walk, draws, key)
            text = Grammar.text(rule, id)
            if record or not ok or ok(text) then break end
            id = nil
        end
        o.record[calls] = id or Grammar.draw(rule, o.walk, draws, key)
        return text
    end
    o.make = function(_, rule, key, ok) return make(rule, key, ok) end
    -- Lines: a hand-written one is used once, ever; the rest are made by the rule.
    -- A yes/no that depends on memory, so it is recorded as well.
    local function known(key)
        calls = calls + 1
        local yes = seen[key] ~= nil
        if record then yes = record[calls] end
        o.record[calls] = yes
        return yes
    end
    o.known = function(_, key) return known(key) end
    local function line(key, pool, count, rule, ok)
        local out, mine = {}, {}
        for k = 1, count do
            calls = calls + 1
            local pick = record and record[calls]
            if not record then
                pick = 0
                if draws:int(2) == 1 then
                    local start = draws:int(#pool)
                    for step = 0, #pool - 1 do
                        local i = (start + step) % #pool + 1
                        if not seen[key .. i] and not mine[i] and (not ok or ok(pool[i])) then pick = i break end
                    end
                end
            end
            o.record[calls] = pick
            if pick > 0 then
                mine[pick] = true
                o.picks[#o.picks + 1] = key .. pick
                out[k] = pool[pick]
            else
                out[k] = make(rule or key, nil, ok)
            end
        end
        return out
    end
    o.line = function(_, ...) return line(...) end
    -- Draw `count` items. `ok(item)` can refuse one; `group(item)` names a family
    -- that should not come back soon either.
    local function take(key, pool, count, ok, group)
        calls = calls + 1
        local idx, out, chosen = {}, {}, {}
        for i = 1, #pool do idx[i] = i end
        draws:shuffle(idx)
        if record then
            chosen = record[calls]
        else
            local order = {}
            for pos, i in ipairs(idx) do
                order[i] = { group and seen[key .. "/" .. group(pool[i])] or 0, seen[key .. i] or 0, pos }
            end
            table.sort(idx, function(a, b)
                local x, y = order[a], order[b]
                if x[1] ~= y[1] then return x[1] < y[1] end
                if x[2] ~= y[2] then return x[2] < y[2] end
                return x[3] < y[3]
            end)
            for _, i in ipairs(idx) do
                if #chosen >= (count or 1) then break end
                if not ok or ok(pool[i]) then chosen[#chosen + 1] = i end
            end
        end
        for k, i in ipairs(chosen) do
            out[k] = pool[i]
            o.picks[#o.picks + 1] = key .. i
            if group then o.picks[#o.picks + 1] = key .. "/" .. group(pool[i]) end
        end
        o.record[calls] = chosen
        return count and out or out[1]
    end
    o.take = take
    local set = take("set", Data.settings)
    o.setting = set
    o.mood_seen = known("mood" .. set.people)
    o.picks[#o.picks + 1] = "mood" .. set.people
    o.kind, o.look = set.kind, set.look

    -- People: everybody has a different initial.
    local taken, sexes, names = {}, {}, {}
    for i = 1, n do
        sexes[i] = rng:int(2) == 1 and "m" or "f"
        names[i] = line("name" .. sexes[i], sexes[i] == "m" and Data.first_m or Data.first_f, 1, nil, function(name) return not taken[name:sub(1, 1)] end)[1]
        taken[names[i]:sub(1, 1)] = true
    end
    local function surname() return make("sur") end
    local roles = take("role", Data.roles, n, nil, function(r) return r end)
    o.suspects = {}
    for i = 1, n do
        o.suspects[i] = { name = names[i], full = names[i] .. " " .. surname(), role = (known("role/" .. roles[i]) and make("jadj", "jadj:" .. roles[i]) .. " " or "") .. roles[i], sex = sexes[i] }
    end
    o.sexes = sexes
    local v = surname()
    local vsex = rng:int(2) == 1 and "m" or "f"
    local vfirst = line("name" .. vsex, vsex == "m" and Data.first_m or Data.first_f, 1, nil, function(name) return not taken[name:sub(1, 1)] end)[1]
    o.ctx = { p = make("place"), s = surname(), s2 = surname(), v = v, vfull = vfirst .. " " .. v,
        people = set.people, venue = take("venue" .. set.people, set.venues), ship = line("ship", Data.ships, 1)[1], n = NUM[n]:lower(), N = NUM[n], N2 = NUM[n - 1] }
    o.ctx.vrole = o:expand(line("vrole", VICTIM_ROLES, 1)[1])
    o.place = o:expand(set.names)
    o.ctx.place = o.place
    o.ctx.hh = ("0%d:%02d"):format(rng:int(5), rng:int(59))
    o.motives = take("motive", Data.motives, n)
    o.motive_about = {}
    for i, m in ipairs(o.motives) do o.motive_about[i] = take(m[1], m[6]) end
    -- Different drawings within a case, and drawings not seen for a while first
    local used = {}
    o.weapon_items = take("weapon", Data.weapon_list, n, function(w)
        if used[w.icon] then return false end
        used[w.icon] = true
        return true
    end, function(w) return w.icon end)
    o.sky = take("sky", { "rain", "snow", "fog", "wind", "clear", "storm" })
    o.weather = make(o.sky)
    o.title = o:expand(line("title", Lines.title, 1)[1])
    o.title = cap(o.title)

    -- Rooms, hours or seats
    o.rooms = {}
    if set.kind == "time" then
        local start = 5 + rng:int(12 - n - 4)
        for i = 1, n do
            local h = start + i - 1
            local word = HOURS[h]
            o.rooms[i] = { label = word .. " o'clock", at = "at " .. word:lower() .. " o'clock", ref = word:lower() .. " o'clock", hour = h }
        end
        o.picks[#o.picks + 1] = "hour" .. start
    else
        for i, def in ipairs(take("room" .. set.people, set.rooms, n, nil, function(r) return r end)) do
            local label, icon = def:match("^(.-)=(.+)$")
            local prep = "in"
            if label:find("^on:") then prep, label = "on", label:sub(4) end
            if known("room" .. set.people .. "/" .. def) then
                local adj = make("radj", "radj:" .. set.people .. label)
                if set.kind == "table" then label = label:gsub("^By the ", "By the " .. adj:lower() .. " ") else label = adj .. " " .. label:lower() end
            end
            local low = label:lower()
            if set.kind == "table" then
                o.rooms[i] = { label = label, at = "in the seat " .. low, ref = "the seat " .. low, at_w = "under the seat " .. low, icon = icon }
            else
                o.rooms[i] = { label = label, at = prep .. " the " .. low, ref = "the " .. low, icon = icon }
            end
        end
    end
    if set.kind == "tower" then -- cellars at the bottom, domes and lamps at the top
        local function height(r)
            local t = r.label:lower()
            for i, list in ipairs({ { "cellar", "boat store", "entrance" }, { "lobby", "lodge", "porch", "shop" }, {}, { "attic", "balcony", "bell", "lantern" }, { "roof", "dome", "lamp room" } }) do
                for _, word in ipairs(list) do if t:find(word, 1, true) then return i end end
            end
            return 3
        end
        local rank = {}
        for i, r in ipairs(o.rooms) do rank[r] = height(r) * 10 + i end
        table.sort(o.rooms, function(a, b) return rank[a] < rank[b] end)
    end
    o.weapons = {}
    for i, w in ipairs(o.weapon_items) do
        local label = w.label
        if known("label" .. w.label) then label = make("wadj", "wadj:" .. label) .. " " .. label:lower() end
        o.picks[#o.picks + 1] = "label" .. w.label
        o.weapons[i] = { label = label, icon = w.icon, ref = "the " .. label:lower() }
    end
    return o
end

-- Clue -> sentence. `me` is the speaking suspect, if any.
local function clueSentence(o, c, me)
    local rng = o.rng
    local space = o.kind == "time" and "time" or o.kind == "table" and "table" or "place"
    local rel = REL[o.kind]
    local V = VERBS[space]
    local function subject(e)
        if e[1] == 1 then return e[2] == me and "I" or o.suspects[e[2]].name end
        if e[1] == 3 then return "whoever had " .. o.weapons[e[2]].ref end
    end
    local function object(e)
        if e[1] == 2 then return o.rooms[e[2]].ref end
        if e[1] == 1 and e[2] == me then return "me" end
        return subject(e)
    end
    local function at(e, weapon) local r = o.rooms[e[2]] return weapon and r.at_w or r.at end
    local function pair(a, b, pos) -- "a goes with b"
        local k = pos and 1 or 2
        if b[1] == 2 then
            if a[1] == 1 then return subject(a) .. " " .. rng:pick(V.s[k]) .. " " .. at(b) end
            return o.weapons[a[2]].ref .. " " .. rng:pick(V.w[k]) .. " " .. at(b, true)
        end
        if a[1] == 3 then a, b = b, a end
        return subject(a) .. " " .. rng:pick(HAD[k]) .. " " .. o.weapons[b[2]].ref
    end
    local t, s = c.t
    if t == "same" or t == "not" then
        s = pair(c.a, c.b, t == "same")
    elseif t == "either" then
        if c.b[1] == 2 then
            local w = c.a[1] == 3
            local subj = w and o.weapons[c.a[2]].ref or subject(c.a)
            s = subj .. " " .. V[w and "w" or "s"][1][1] .. " either " .. at(c.b, w) .. " or " .. at(c.c, w)
        elseif c.b[1] == 3 then
            s = subject(c.a) .. " had either " .. o.weapons[c.b[2]].ref .. " or " .. o.weapons[c.c[2]].ref
        else
            s = "either " .. subject(c.b) .. " or " .. subject(c.c) .. " had " .. o.weapons[c.a[2]].ref
        end
    elseif t == "xor" then
        s = rng:pick({ "exactly one of these two things is true: ", "one of these is true and the other is false: " })
            .. pair(c.a, c.b, true) .. "; " .. pair(c.c, c.d, true)
    else
        local pool = t == "left" and (o.setting.before or rel.before) or t == "cw" and rel.cw or o.setting.beside or rel.beside
        s = subject(c.a) .. " " .. rel.be .. " " .. rng:pick(pool) .. " " .. object(c.b)
    end
    return cap(s) .. "."
end
Story.clueSentence = clueSentence

--- Build the whole case: puzzle, story, interviews and papers.
function Story.build(number, level, memory, record)
    local o = Story.outline(number, level, memory, record)
    local rng, ctx = o.rng, o.ctx
    local case = Engine.generate(number, level, o.kind == "table")
    o.case, o.crime = case, case.crime
    local sol = case.solution

    -- The crime scene
    local fact
    if case.crime[1] == 2 then
        local room = o.rooms[case.crime[2]]
        if o.kind == "time" then
            fact = o:expand("[Death came|The end came|{v} died] {at}. Whoever called at that hour is the killer.", { at = room.at })
        elseif o.kind == "table" then
            fact = o:expand("The attack [was made from|came from] {ref}. Whoever sat there is the killer.", { ref = room.ref })
        else
            fact = o:expand("The body [was found|lay] {at}, and [was not moved|had not been moved]. Whoever was in that place is the killer.", { at = room.at })
        end
        fact = fact .. " " .. o:make("cor_w")
        o.crime_line = "Whoever was " .. room.at .. " is the killer."
    else
        local w = o.weapons[case.crime[2]]
        fact = o:expand("[There is no doubt about the weapon|The marks match perfectly|The laboratory is certain]: {w}. Whoever had it is the killer.", { w = w.ref })
        fact = fact .. " " .. o:make(o.kind == "row" and "cor_r" or o.kind == "tower" and "cor_r" or "cor_o")
        o.crime_line = "Whoever had " .. w.ref .. " is the killer."
    end
    o.crime_fact = fact

    o.intro = {
        o:expand(o.weather .. ". " .. (o.mood_seen and o:make("mood") or o.setting.mood) .. "."),
        o:expand(o:line("found", Lines.found, 1)[1]),
        o:expand(o:line("plea", Lines.plea, 1)[1]),
        o:line("rules", RULES, 1)[1],
    }

    local docs = {}
    docs[1] = { kind = "police", title = o:make("doctor"), coroner = true, fact = o.crime_line,
        body = { o:expand(o:make("cor_open")), fact } }

    -- Interviews
    local said = {}
    for _, key in ipairs({ "gesture", "hello", "knew", "bye", "gossip", "ask_knew", "ask_night", "ask_enemy" }) do
        said[key] = o:line(key, Lines[key], o.n)
    end
    for i = 1, o.n do
        local s = o.suspects[i]
        local other = rng:int(o.n - 1)
        if other >= i then other = other + 1 end
        local stmt = clueSentence(o, case.clues[i].c, i)
        docs[#docs + 1] = {
            kind = "interview", title = "Interview: " .. s.full, suspect = i, clue = i,
            fact = s.name .. ": \"" .. stmt .. "\"", lie = i == sol.killer,
            statement = stmt,
            body = {
                s.full .. ", " .. s.role .. ", " .. said.gesture[i] .. ".",
                "\"" .. said.hello[i] .. "\"",
                o:expand(said.ask_knew[i]), o:expand("\"" .. said.knew[i] .. "\""),
                o:expand(said.ask_night[i]), "\"" .. stmt .. "\"",
                o:expand(said.ask_enemy[i]),
                "\"" .. o:expand(said.gossip[i], { f = o.suspects[other].name, g = o:expand(o.motives[other][2]) }) .. "\"",
                "\"" .. said.bye[i] .. "\"",
            },
        }
    end
    -- Papers with key facts, and papers with motives
    local found = {}
    local count = #case.clues - o.n
    local papers = {}
    local writers, forms = o.take("writer", Data.sources, count), o.take("form", Lines.form, count)
    local open, close = o:line("open", Lines.open, count), o:line("close", Lines.close, count)
    local special = o.take("paper", PAPERS, 2)
    for i = 1, count do
        if i <= 2 and not o:known("special" .. special[i][1]) then
            papers[i] = special[i] -- hand-written papers appear once
            o.picks[#o.picks + 1] = "special" .. special[i][1]
        else
            local form, look = forms[i]:match("^(.-)|(.+)$")
            local title = o:make("damage", "damage:" .. writers[i] .. form) .. " " .. form .. ", from the " .. writers[i]:lower()
            papers[i] = { title, look, look == "telegram" and "FOR THE INSPECTOR STOP {C} STOP " .. o:make("wireend") .. " STOP" or open[i] .. " {c} " .. close[i] }
        end
    end
    for k = o.n + 1, #case.clues do
        local tpl = papers[k - o.n]
        local stmt = clueSentence(o, case.clues[k])
        found[#found + 1] = { kind = tpl[2], title = tpl[1], clue = k, fact = stmt,
            body = { o:expand(tpl[3], { c = stmt, C = stmt:gsub("%.$", ""):upper() }) } }
    end
    for i = 1, o.n do
        local m, s = o.motives[i], o.suspects[i]
        local rule
        for k, def in ipairs(Data.motives) do if def == m then rule = "m" .. k end end
        -- The hand-written version the first time, after that always something new
        local pattern = o:known("motive:" .. m[1]) and o:make(rule) or m[5]
        o.picks[#o.picks + 1] = "motive:" .. m[1]
        if m[4] ~= "telegram" then pattern = pattern .. " " .. o:make("mark") else pattern = pattern .. " " .. o:make("pmark") end
        local text = o:expand(pattern, { x = o.motive_about[i], s = s.full, f = s.name, up_s = s.full:upper(), up_v = ctx.v:upper() })
        found[#found + 1] = { kind = m[4], title = o:expand(o:make("mtitle", "mtitle" .. m[1]), { t = m[3]:lower():gsub("bible", "Bible") }), motive = i, label = m[1], fact = s.name .. "'s motive: " .. m[1]:lower() .. ".", body = { m[4] == "telegram" and text:upper() or text } }
    end
    rng:shuffle(found)
    -- Hide them evenly over the rooms
    local spots = {}
    for i = 1, #found do spots[i] = (i - 1) % o.n + 1 end
    rng:shuffle(spots)
    for i, d in ipairs(found) do
        d.room = spots[i]
        docs[#docs + 1] = d
    end
    for i, d in ipairs(docs) do d.id = i end
    o.docs = docs

    -- The ending
    local ks = o.suspects[sol.killer]
    local truth_room, truth_weapon = o.rooms[sol.room], o.weapons[sol.weapon]
    o.epilogue = {
        o:expand(o:line("confess", Lines.confess, 1)[1], { f = ks.name }),
        o:line("mended", Lines.mended, 1)[1] .. " " .. ks.full .. " " .. (o.kind == "time" and "called" or o.kind == "table" and "sat" or "was") .. " " .. truth_room.at .. ", with " .. truth_weapon.ref .. ".",
        o:expand(o:line("lie", Lines.lie, 1)[1], { l = docs[1 + sol.killer].statement }),
        o:expand(o:line("reason", Lines.reason, 1)[1], { m = o.motives[sol.killer][1]:lower() }),
        o:line("after", Lines.after, 1)[1],
    }
    o.solution = sol
    return o
end

return Story
