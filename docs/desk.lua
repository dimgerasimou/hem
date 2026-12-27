-- State of every monitor for the bar: which of the 9 slots are selected,
-- occupied, urgent or shown on another monitor, plus the layout and window
-- count. The workspace model fills the slots and handles clicks.
--
-- On every change it posts one line on Hyprland's event socket:
--   custom>>desk>>{"vacant":false,"monitors":[{"name":"eDP-1","x":0,"y":0,
--     "focused":true,"layout":"master","windows":2,"selected":[1],
--     "occupied":[1,3],"urgent":[],"visible":[]}]}
-- and Desk.state() returns the same JSON for a bar that just started.

local ok, loc = pcall(require, "lua.local")
local SHOW_VACANT = not (ok and loc.show_vacant == false)

local M = {}

local model   = {}
local layouts = {}
local hint    = {}  -- workspace id -> layout set but maybe not applied yet
local last
local pending = false

---------------------------------------------------------------- json
local function str(s)
    return '"' .. tostring(s):gsub('[%c"\\]', function(c)
        return string.format("\\u%04x", c:byte())
    end) .. '"'
end

local function list(set)
    local r = {}
    for n = 1, 9 do
        if set and set[n] then r[#r + 1] = n end
    end
    return "[" .. table.concat(r, ",") .. "]"
end

---------------------------------------------------------------- state
local function layout_of(ws)
    local h = hint[ws.id]
    if h and h ~= ws.tiled_layout then return h end
    hint[ws.id] = nil
    return ws.tiled_layout
end

local function monitor_json(m)
    local ws = m.active_workspace
    local s = model.slots and model.slots(m) or {}

    return "{" .. table.concat({
        '"name":' .. str(m.name),
        '"x":' .. m.x,
        '"y":' .. m.y,
        '"focused":' .. tostring(m.focused == true),
        '"layout":' .. str(ws and layout_of(ws) or ""),
        '"windows":' .. (ws and ws.windows or 0),
        '"selected":' .. list(s.selected),
        '"occupied":' .. list(s.occupied),
        '"urgent":' .. list(s.urgent),
        '"visible":' .. list(s.visible),
    }, ",") .. "}"
end

function M.json()
    local mons = {}
    for _, m in ipairs(hl.get_monitors()) do
        mons[#mons + 1] = monitor_json(m)
    end
    return '{"vacant":' .. tostring(SHOW_VACANT) .. ',"monitors":[' .. table.concat(mons, ",") .. "]}"
end

local function post()
    pending = false
    local state = M.json()
    if state == last then return end
    last = state
    hl.dispatch(hl.dsp.event("desk>>" .. state))
end

-- Several events arrive for one change; the timer posts once, after
-- Hyprland has applied them all.
function M.update()
    if pending then return end
    pending = true
    hl.timer(post, { timeout = 1, type = "oneshot" })
end

---------------------------------------------------------------- models
-- model = { slots = fn(m) -> { selected, occupied, urgent, visible },
--           view = fn(m, n), toggle = fn(m, n) }
-- The four sets are tables of slot number -> true.
function M.model(m)
    model = m
    M.update()
end

-- actions = { cycle = fn(m), monocle = fn(m) }
function M.layouts(actions)
    layouts = actions
end

function M.layout_hint(ws_id, name)
    hint[ws_id] = name
    M.update()
end

-- Workspaces 1 to 9, shared by all monitors (default and xmonad).
function M.workspace_slots(m)
    local s = { selected = {}, occupied = {}, urgent = {}, visible = {} }
    local shown = {}

    for _, o in ipairs(hl.get_monitors()) do
        local ws = o.active_workspace
        if ws then shown[ws.id] = o.name end
    end
    for _, ws in ipairs(hl.get_workspaces()) do
        local n = ws.id
        if not ws.special and n >= 1 and n <= 9 then
            s.occupied[n] = (ws.windows or 0) > 0 or nil
            s.urgent[n]   = ws.has_urgent or nil
            if shown[n] == m.name then
                s.selected[n] = true
            elseif shown[n] then
                s.visible[n] = true
            end
        end
    end
    return s
end

---------------------------------------------------------------- bar API
local function monitor_named(name)
    for _, m in ipairs(hl.get_monitors()) do
        if m.name == name then return m end
    end
    return hl.get_active_monitor()
end

-- A click acts on the monitor of the bar that was clicked.
local function on(name, fn)
    local m = monitor_named(name)
    if not m then return end
    if not m.focused then
        hl.dispatch(hl.dsp.focus({ monitor = m.name }))
    end
    fn(m)
end

Desk = {
    state        = M.json,
    view         = function(name, n) on(name, function(m) if model.view then model.view(m, n) end end) end,
    toggle       = function(name, n) on(name, function(m) if model.toggle then model.toggle(m, n) end end) end,
    cycle_layout = function(name) on(name, function(m) if layouts.cycle then layouts.cycle(m) end end) end,
    monocle      = function(name) on(name, function(m) if layouts.monocle then layouts.monocle(m) end end) end,
}

for _, ev in ipairs({ "hyprland.start", "config.reloaded",
                      "monitor.added", "monitor.removed", "monitor.focused", "monitor.layout_changed",
                      "workspace.active", "workspace.created", "workspace.removed", "workspace.move_to_monitor",
                      "window.open", "window.close", "window.destroy", "window.move_to_workspace",
                      "window.urgent", "window.active" }) do
    hl.on(ev, M.update)
end

return M
