hl.monitor({
    output = "eDP-1",
    mode = "1920x1080@60",
    position = "0x0",
    scale = 1.5,
})

-- Dual monitor example (work setup: second screen on the LEFT).
-- To enable it on a machine, copy these lines (uncommented) into
-- configs/display_local.lua, which is ignored by git.
-- Monitors are matched by "desc:" (model + serial), so it doesn't matter
-- which port/cable they are plugged into. List them with: hyprctl monitors all
--
-- hl.monitor({
--     output = "desc:Dell Inc. DELL P2016 GHGTC6BB321L",
--     mode = "1440x900@59.89",
--     position = "0x0",
--     scale = 1,
-- })
-- hl.monitor({
--     output = "desc:Dell Inc. DELL P1913 R4FHT43F386L",
--     mode = "1440x900@59.89",
--     position = "1440x0",
--     scale = 1,
-- })

-- Machine-specific monitor setup (not tracked by git).
-- Only loaded if the file exists; errors inside it are still reported.
local local_display = (os.getenv("HOME") or "") .. "/.config/hypr/configs/display_local.lua"
local f = io.open(local_display, "r")
if f then
    f:close()
    package.loaded["configs.display_local"] = nil
    require("configs.display_local")
end
