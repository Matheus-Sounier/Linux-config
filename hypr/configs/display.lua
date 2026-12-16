hl.monitor({
    output = "eDP-1",
    mode = "1920x1080@60",
    position = "0x0",
    scale = 1.5,
})

-- Example local dual-monitor layout; see README for setup details.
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

-- Load optional machine-specific monitor settings.
local local_display = (os.getenv("HOME") or "") .. "/.config/hypr/configs/display_local.lua"
local f = io.open(local_display, "r")
if f then
    f:close()
    package.loaded["configs.display_local"] = nil
    require("configs.display_local")
end
