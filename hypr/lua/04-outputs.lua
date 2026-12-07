local vars = require("lua/00-variables")

-- Default fallback for unmatched displays.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- Workspace Rules
hl.workspace_rule({ workspace = "10", default_name = "term" })

local M = {}

local RELOAD_COOLDOWN_SEC = 2

local function notify(text)
    hl.notification.create({ text = text, timeout = 3000, icon = "info" })
end

local function is_virtual(name)
    return name:match("^FALLBACK") ~= nil or name:match("^HEADLESS") ~= nil
end

local function mon_name(mon)
    return type(mon) == "string" and mon or (mon and mon.name)
end

--- Manage a laptop's internal panel without disabling it on dock by default:
--- SUPER+M toggles it while docked, lid close disables it while docked, and
--- lid open or unplugging all external monitors re-enables it.
function M.manage_internal(output, switch_name)
    local dev = switch_name or "Lid Switch"
    local last_reload = 0

    local function query_state(exclude_name)
        local externals = 0
        local internal_enabled = false
        for _, mon in ipairs(hl.get_monitors() or {}) do
            local name = mon.name
            if name and name ~= "" and name ~= exclude_name and not is_virtual(name) then
                if name == output then
                    internal_enabled = true
                else
                    externals = externals + 1
                end
            end
        end
        return externals, internal_enabled
    end

    local function enable_internal(externals)
        if externals == 0 then
            -- Work around Hyprland 0.55 not committing a KMS modeset for runtime
            -- hl.monitor() re-enables when zero active outputs remain. Assumes
            -- `output` is not statically disabled in config.
            local now = os.time()
            if now - last_reload < RELOAD_COOLDOWN_SEC then
                return
            end
            last_reload = now
            hl.exec_cmd([[sleep 0.3 && hyprctl reload && hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })']])
            return
        end
        hl.monitor({
            output = output,
            mode = "preferred",
            position = "auto",
            scale = 1,
            disabled = false,
        })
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
        if not internal_enabled then
            enable_internal(externals)
            notify(output .. " enabled")
        elseif externals == 0 then
            notify(output .. " kept on (undocked)")
        else
            hl.monitor({ output = output, disabled = true })
            notify(output .. " disabled")
        end
    end)

    local function ensure_internal_if_solo(exclude_name)
        local externals, internal_enabled = query_state(exclude_name)
        if externals == 0 and not internal_enabled then
            enable_internal(0)
        end
    end

    hl.on("monitor.added", function(mon)
        local name = mon_name(mon)
        if name and is_virtual(name) then
            ensure_internal_if_solo()
        end
    end)

    hl.on("monitor.removed", function(mon)
        ensure_internal_if_solo(mon_name(mon))
    end)
end

return M
