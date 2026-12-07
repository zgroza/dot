-- Hyprland Lua Configuration (0.55+)

local function notify_error(msg)
    hl.notification.create({ text = msg, timeout = 10000, icon = "error" })
end

-- Modular imports
require("lua/00-variables")
require("lua/01-autostart")
require("lua/02-inputs")
require("lua/03-appearance")
require("lua/04-outputs")
require("lua/05-window-rules")
require("lua/09-misc")
require("lua/10-keybindings")

-- Machine-specific configurations (*.nogit.lua, plus legacy *_nogit.lua)
local home = os.getenv("HOME")
if home then
    local lua_dir = home .. "/.config/hypr/lua"
    local handle = io.popen('LC_ALL=C ls -1 "' .. lua_dir .. '" 2>/dev/null')
    if handle then
        for name in handle:lines() do
            if name:match("[._]nogit%.lua$") then
                local ok, err = pcall(dofile, lua_dir .. "/" .. name)
                if not ok then
                    notify_error("Failed to load " .. name .. ": " .. tostring(err))
                end
            end
        end
        handle:close()
    end
end
