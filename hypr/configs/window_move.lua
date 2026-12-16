-- Window actions used by keybinds.lua (kept here so they can be tested with
-- hyprctl dispatch 'function() require("configs.window_move").move("right")() end').

local float_step = 80
local edge_margin = 10

local function move_window(dir)
    return function()
        local w = hl.get_active_window()
        if not w or not w.floating or not w.monitor then
            hl.dispatch(hl.dsp.window.move({ direction = dir }))
            return
        end

        local m = w.monitor
        local x, y, ww, wh = w.at.x, w.at.y, w.size.x, w.size.y
        -- free space between the window and each monitor edge
        local space = {
            left = x - m.x,
            right = (m.x + m.width) - (x + ww),
            up = y - m.y,
            down = (m.y + m.height) - (y + wh),
        }

        if space[dir] > edge_margin then
            local d = math.min(float_step, space[dir] - edge_margin)
            local dx = (dir == "left" and -d) or (dir == "right" and d) or 0
            local dy = (dir == "up" and -d) or (dir == "down" and d) or 0
            hl.dispatch(hl.dsp.window.move({ x = dx, y = dy, relative = true }))
            return
        end

        -- At the edge: look for a monitor just past it.
        local cx, cy = x + ww / 2, y + wh / 2
        local probe = {
            left = { m.x - 1, cy },
            right = { m.x + m.width + 1, cy },
            up = { cx, m.y - 1 },
            down = { cx, m.y + m.height + 1 },
        }
        local target = hl.get_monitor_at(probe[dir][1], probe[dir][2])
        if not target or target.name == m.name then
            return
        end

        -- Land just inside the edge we crossed, keeping the window on screen.
        local nx = math.max(target.x + edge_margin, math.min(x, target.x + target.width - ww - edge_margin))
        local ny = math.max(target.y + edge_margin, math.min(y, target.y + target.height - wh - edge_margin))
        if dir == "right" then nx = target.x + edge_margin end
        if dir == "left" then nx = target.x + target.width - ww - edge_margin end
        if dir == "down" then ny = target.y + edge_margin end
        if dir == "up" then ny = target.y + target.height - wh - edge_margin end

        hl.dispatch(hl.dsp.window.move({ monitor = target.name }))
        local moved = hl.get_active_window()
        if moved then
            hl.dispatch(hl.dsp.window.move({ x = nx - moved.at.x, y = ny - moved.at.y, relative = true }))
        end
    end
end

-- SUPER+SPACE: toggle floating; a newly floated window gets a fixed size
-- (60% x 70% of its monitor) and is centered, instead of whatever size the
-- app asks for (often the whole screen).
local function toggle_float()
    local w = hl.get_active_window()
    if not w then return end
    if w.floating then
        hl.dispatch(hl.dsp.window.float({ action = "disable" }))
        return
    end
    hl.dispatch(hl.dsp.window.float({ action = "enable" }))
    local m = w.monitor
    if m then
        hl.dispatch(hl.dsp.window.resize({ x = math.floor(m.width * 0.6), y = math.floor(m.height * 0.7) }))
    end
    hl.dispatch(hl.dsp.window.center())
end

return { move = move_window, toggle_float = toggle_float }
