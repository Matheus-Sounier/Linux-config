local main_mod = "SUPER"

hl.bind(main_mod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(main_mod .. " + down", hl.dsp.focus({ direction = "down" }))
hl.bind(main_mod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(main_mod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(main_mod .. " + G", hl.dsp.window.pseudo())

-- SUPER+SHIFT+arrows: tiled windows swap as usual; floating windows step
-- across the screen and, once at the edge, jump to the next monitor.
local window_move = require("configs.window_move")
local move_window = window_move.move
local toggle_float = window_move.toggle_float

for _, dir in ipairs({ "left", "down", "up", "right" }) do
    hl.bind(main_mod .. " + SHIFT + " .. dir, move_window(dir), { repeating = true })
end

hl.bind(main_mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(main_mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- SUPER+F: fill the screen without telling the app it is fullscreen, so
-- browsers keep their tabs and toolbar. SUPER+SHIFT+F: real fullscreen.
hl.bind(main_mod .. " + F", function()
    local w = hl.get_active_window()
    if not w then return end
    local internal = (w.fullscreen == 0) and 2 or 0
    hl.dispatch(hl.dsp.window.fullscreen_state({ internal = internal, client = 0 }))
end)
hl.bind(main_mod .. " + SHIFT + F", hl.dsp.window.fullscreen())
hl.bind(main_mod .. " + SPACE", toggle_float)
hl.bind(main_mod .. " + SHIFT + SPACE", toggle_float)
