--[[--
Murder Mystery: an endless supply of illustrated detective cases.

@module koplugin.MurderMystery
--]]

local ButtonDialog = require("ui/widget/buttondialog")
local DataStorage = require("datastorage")
local Device = require("device")
local Dispatcher = require("dispatcher")
local InfoMessage = require("ui/widget/infomessage")
local LuaSettings = require("luasettings")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local _ = require("gettext")
local Screen = Device.screen

-- Our own modules have short names that other plugins might use too, so they are
-- loaded once from this folder and kept out of the global module table.
local function loadModules(path)
    local names = { "engine", "data", "grammar", "lines", "story", "art", "scene", "notes", "caseview" }
    local saved, out = {}, {}
    for _i, name in ipairs(names) do saved[name], package.loaded[name] = package.loaded[name], nil end
    local ok, err = pcall(function()
        for _i, name in ipairs(names) do
            out[name] = assert(loadfile(path .. "/" .. name .. ".lua"))()
            package.loaded[name] = out[name]
        end
    end)
    for _i, name in ipairs(names) do package.loaded[name] = saved[name] end
    if not ok then error(err) end
    return out
end
local M -- loaded on first use, so the plugin costs nothing until you play

local MurderMystery = WidgetContainer:extend{
    name = "murdermystery",
    is_doc_only = false,
}

function MurderMystery:onDispatcherRegisterActions()
    Dispatcher:registerAction("murdermystery_open", { category = "none", event = "OpenMurderMystery", title = _("Murder Mystery"), general = true })
end
function MurderMystery:init()
    self:onDispatcherRegisterActions()
    self.ui.menu:registerToMainMenu(self)
end
function MurderMystery:addToMainMenu(menu_items)
    menu_items.murdermystery = {
        text = _("Murder Mystery"),
        sorting_hint = "more_tools",
        callback = function() self:onOpenMurderMystery() end,
    }
end

function MurderMystery:load()
    M = M or loadModules(self.path)
    if not self.settings then
        self.settings = LuaSettings:open(DataStorage:getSettingsDir() .. "/murdermystery.lua")
        -- What has been used before, so that it does not come back. It has its own
        -- file because it only changes when a new case is made.
        self.used = LuaSettings:open(DataStorage:getSettingsDir() .. "/murdermystery_used.lua")
        self.memory = { seen = self.used:readSetting("seen", {}), walk = self.used:readSetting("walk", {}) }
    end
end
function MurderMystery:save(now)
    if not self.settings then return end
    if self.pending then UIManager:unschedule(self.pending) end
    if now then
        self.settings:flush()
    else -- a moment later, so that quick tapping doesn't hit the storage each time
        self.pending = self.pending or function() self.settings:flush() end
        UIManager:scheduleIn(3, self.pending)
    end
end

function MurderMystery:useColor()
    local mode = self.settings:readSetting("display", "auto")
    if mode == "auto" then return Screen:isColorEnabled() and true or false end
    return mode == "color"
end

function MurderMystery:onOpenMurderMystery()
    if not Device:isTouchDevice() then
        UIManager:show(InfoMessage:new{ text = _("Murder Mystery needs a touch screen.") })
        return true
    end
    if self.view then return true end
    self:load()
    local state = self.settings:readSetting("state")
    if state and state.version == M.engine.VERSION then self:open(state) else self:chooseLevel(true) end
    return true
end

function MurderMystery:open(state)
    local info = InfoMessage:new{ text = _("Opening the case file…") }
    UIManager:show(info)
    UIManager:forceRePaint()
    UIManager:nextTick(function()
        M.art.color = self:useColor()
        local story = M.story.build(state.number, state.level, self.memory, state.record)
        if not state.record then
            state.record = story.record
            for _i, key in ipairs(story.picks) do self.memory.seen[key] = state.count end
            for key, value in pairs(story.walk) do self.memory.walk[key] = value end
            self.used:flush()
            self:save()
        end
        UIManager:close(info)
        if self.view then UIManager:close(self.view) end
        self.view = M.caseview:new{
            story = story, state = state, plugin = self, text_scale = self.settings:readSetting("text_scale", 1),
        }
        UIManager:show(self.view)
    end)
end

function MurderMystery:start(level, number)
    self:load()
    local count = self.settings:readSetting("count", 0) + 1
    self.settings:saveSetting("count", count)
    local state = { version = M.engine.VERSION, number = number or (os.time() * 7 + math.random(1, M.engine.MAX_NUMBER)) % M.engine.MAX_NUMBER + 1, count = count, level = level, read = {}, marks = {}, hints = 0, wrong = 0 }
    self.settings:saveSetting("state", state)
    self:save(true)
    self:open(state)
end

function MurderMystery:recordResult(story, state, won)
    local stats = self.settings:readSetting("stats", {})
    local s = stats[story.level] or { won = 0, lost = 0 }
    stats[story.level] = s
    s[won and "won" or "lost"] = s[won and "won" or "lost"] + 1
    self:save(true)
end

function MurderMystery:chooseLevel(first)
    self:load()
    local dlg
    local stats = self.settings:readSetting("stats", {})
    local about = { _("3 suspects, free hints"), _("4 suspects, 6 hints"), _("5 suspects, 3 hints"), _("5 suspects, no hints, one accusation") }
    local buttons = {}
    for level, rule in ipairs(M.caseview.RULES) do
        local won = stats[level] and stats[level].won or 0
        buttons[level] = { {
            text = rule.name .. ": " .. about[level] .. (won > 0 and "  ✓" .. won or ""),
            callback = function() UIManager:close(dlg) self:start(level) end,
        } }
    end
    if first then buttons[#buttons + 1] = { { text = _("How to play"), callback = function() self:help() end } } end
    dlg = ButtonDialog:new{
        title = self.view and not self.view.state.solved and _("A new case replaces the current one. How hard should it be?") or _("How hard should the case be?"),
        title_align = "center", buttons = buttons, width_factor = 0.9,
    }
    UIManager:show(dlg)
end

function MurderMystery:displaySettings()
    local dlg
    local mode, scale = self.settings:readSetting("display", "auto"), self.settings:readSetting("text_scale", 1)
    local function set(key, value)
        return function()
            UIManager:close(dlg)
            self.settings:saveSetting(key, value)
            M.art.color = self:useColor()
            if self.view then
                self.view.text_scale = self.settings:readSetting("text_scale", 1)
                self.view:onScreenResize()
            end
            self:save()
        end
    end
    local function b(text, on, fn) return { text = (on and "✓ " or "") .. text, callback = fn } end
    dlg = ButtonDialog:new{
        title = _("Pictures and text size"), title_align = "center",
        buttons = {
            { b(_("Automatic"), mode == "auto", set("display", "auto")), b(_("Black & white"), mode == "bw", set("display", "bw")), b(_("Color"), mode == "color", set("display", "color")) },
            { b(_("Small text"), scale == 0.85, set("text_scale", 0.85)), b(_("Normal"), scale == 1, set("text_scale", 1)), b(_("Large text"), scale == 1.2, set("text_scale", 1.2)) },
        },
    }
    UIManager:show(dlg)
end

function MurderMystery:help()
    UIManager:show(InfoMessage:new{ show_icon = false, text = _([[Somebody is dead. Find out who did it, how, and why.

Each suspect was in a different place with a different weapon.
• The papers are always true.
• Innocent suspects tell the truth.
• The killer's statement is false.

Scene: tap a room to search it, or a face to talk.
File: everything you have read.
Board: tap a suspect or weapon, then a place.
Notes: cross out what is impossible.
Accuse: name the killer, the missing fact and the motive.

The coroner's report tells you how to recognize the killer.]]) })
end

return MurderMystery
