local vars = require("lua/00-variables")

-- Default fallback for unmatched displays.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- Workspace Rules
hl.workspace_rule({ workspace = "10", default_name = "term" })

local M = {}

local HOTPLUG_DEBOUNCE_MS = 300

local function notify(text)
    hl.notification.create({ text = text, timeout = 3000, icon = "info" })
end

--- Manage a laptop's internal panel without disabling it on dock by default:
--- SUPER+M toggles it while docked, lid close disables it while docked, and
--- lid open or unplugging all external monitors re-enables it.
function M.manage_internal(output, switch_name)
    local dev = switch_name or "Lid Switch"
    local undock_timer = nil

    local function query_state()
        local externals = 0
        local internal_enabled = false
        for _, mon in ipairs(hl.get_monitors() or {}) do
            if mon.name == output then
                internal_enabled = true
            else
                externals = externals + 1
            end
        end
        return externals, internal_enabled
    end

    local function enable_internal(externals)
        hl.monitor({
            output = output,
            mode = "preferred",
            position = externals >= 1 and "auto" or "0x0",
            scale = 1,
            disabled = false,
        })
        if externals == 0 then
            hl.dispatch(hl.dsp.dpms({ action = "enable" }))
        end
    end

    hl.bind("switch:on:" .. dev, function()
        local externals, internal_enabled = query_state()
        if externals >= 1 and internal_enabled then
            hl.monitor({ output = output, disabled = true })
        end
    end, { locked = true })

    hl.bind("switch:off:" .. dev, function()
        local externals, internal_enabled = query_state()
        if not internal_enabled then
            enable_internal(externals)
        end
    end, { locked = true })

    hl.bind(vars.mainMod .. " + M", function()
        local externals, internal_enabled = query_state()
        if externals == 0 then
            if not internal_enabled then
                enable_internal(0)
                notify(output .. " enabled")
            else
                notify(output .. " kept on (undocked)")
            end
            return
        end
        if internal_enabled then
            hl.monitor({ output = output, disabled = true })
            notify(output .. " disabled")
        else
            enable_internal(externals)
            notify(output .. " enabled")
        end
    end)

    hl.on("monitor.removed", function()
        if undock_timer then
            pcall(function()
                undock_timer:set_enabled(false)
            end)
        end
        undock_timer = hl.timer(function()
            local externals, internal_enabled = query_state()
            if externals == 0 and not internal_enabled then
                enable_internal(0)
            end
        end, { timeout = HOTPLUG_DEBOUNCE_MS, type = "oneshot" })
    end)
end

return M
