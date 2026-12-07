local vars = require("lua/00-variables")
local mainMod = vars.mainMod
local term = vars.term
local launcher = vars.launcher

hl.config({
    binds = {
        workspace_back_and_forth = true
    }
})

-- Basic binds
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(term))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd(launcher))
hl.bind("ALT + Space", hl.dsp.exec_cmd(launcher))
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(mainMod .. " + F", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ action = "toggle" }))
-- Group all tiled windows on the active workspace into one tabbed group,
-- or ungroup them when they are already all in the active group.
local opposite = { l = "r", r = "l", u = "d", d = "u" }
local function toggle_workspace_group()
    local active = hl.get_active_window()
    if not active or active.floating or not active.workspace then return end
    local ws_id, addr = active.workspace.id, active.address
    local sel = "address:" .. addr
    local function group_size()
        local w = hl.get_window(sel)
        return w and w.group and w.group.size or 0
    end

    local tiled = 0
    for _, w in ipairs(hl.get_windows() or {}) do
        if w.mapped and not w.floating and w.workspace and w.workspace.id == ws_id then
            tiled = tiled + 1
        end
    end

    local size = group_size()
    if size == 0 or size >= tiled then
        hl.dispatch(hl.dsp.group.toggle())
        if size >= tiled then return end
    end

    repeat
        local merged = false
        for dir, back in pairs(opposite) do
            local before = group_size()
            hl.dispatch(hl.dsp.focus({ direction = dir }))
            local n = hl.get_active_window()
            if n and n.address ~= addr and not n.floating
                and n.workspace and n.workspace.id == ws_id then
                hl.dispatch(hl.dsp.window.move({ into_group = back }))
                merged = merged or group_size() > before
            end
            if not n or n.address ~= addr then
                hl.dispatch(hl.dsp.focus({ window = sel }))
            end
        end
    until not merged
end

hl.bind(mainMod .. " + V", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + SHIFT + V", toggle_workspace_group)
hl.bind(mainMod .. " + bracketleft", hl.dsp.group.prev())
hl.bind(mainMod .. " + bracketright", hl.dsp.group.next())
hl.bind(mainMod .. " + A", hl.dsp.group.prev())
hl.bind(mainMod .. " + D", hl.dsp.group.next())
hl.bind("ALT + SHIFT + Tab", hl.dsp.group.prev())
hl.bind("ALT + Tab", hl.dsp.group.next())
hl.bind(mainMod .. " + Tab", hl.dsp.focus({ workspace = "previous" }))
hl.bind(mainMod .. " + SHIFT + Tab", hl.dsp.window.cycle_next({ next = false }))

-- Focus movement
local directions = { 
    Left = "l", Right = "r", Up = "u", Down = "d", 
    H = "l", L = "r", K = "u", J = "d" 
}
for key, dir in pairs(directions) do
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ direction = dir }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = dir, group_aware = true }))
    hl.bind(mainMod .. " + ALT + " .. key, hl.dsp.workspace.move({ monitor = dir }))
end

-- Switch workspaces
for i = 1, 8 do
    hl.bind(mainMod .. " + " .. i, hl.dsp.focus({ workspace = tostring(i) }))
    hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = tostring(i) }))
end

hl.bind(mainMod .. " + E", hl.dsp.focus({ workspace = "5" }))
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.window.move({ workspace = "5" }))

local f_keys = { "F1", "F2", "F3", "F4" }
for _, key in ipairs(f_keys) do
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = key }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = key }))
end

hl.bind(mainMod .. " + W", hl.dsp.focus({ workspace = "10" }))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.window.move({ workspace = "10" }))

hl.bind(mainMod .. " + Comma", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + Period", hl.dsp.focus({ workspace = "e+1" }))

-- Screenshots
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd('grim -g "$(slurp)" - | wl-copy && wl-paste > /dev/shm/Screenshot-$(date +%F_%T).png'))
hl.bind(mainMod .. " + S", hl.dsp.exec_cmd("grimshot copy active"))

-- Media keys
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("swayosd-client --output-volume raise"), { repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("swayosd-client --output-volume lower"), { repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("swayosd-client --input-volume mute-toggle"), { locked = true })

-- Brightness
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("swayosd-client --brightness raise"), { repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("swayosd-client --brightness lower"), { repeating = true })

-- Playback
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("swayosd-client --playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("swayosd-client --playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("swayosd-client --playerctl previous"), { locked = true })

-- Caps Lock
hl.bind("Caps_Lock", hl.dsp.exec_cmd("swayosd-client --caps-lock"), { release = true })

-- Waybar toggle
hl.bind(mainMod .. " + SHIFT + O", hl.dsp.exec_cmd("killall -SIGUSR2 waybar"))
hl.bind(mainMod .. " + O", hl.dsp.exec_cmd("killall -SIGUSR1 waybar"))

-- Notification Center
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("swaync-client -t -sw"))

-- Session management
local exit_cmd = hl.dsp.exit()
local f = io.popen("which hyprshutdown 2>/dev/null")
if f then
    if f:read("*a") ~= "" then
        exit_cmd = hl.dsp.exec_cmd("hyprshutdown")
    end
    f:close()
end
hl.bind(mainMod .. " + SHIFT + Q", exit_cmd)
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.exec_cmd("hyprctl reload"))

-- Shortcuts disabled mode
hl.bind(mainMod .. " + SHIFT + X", hl.dsp.submap("shortcuts_disabled"))
hl.define_submap("shortcuts_disabled", function()
    hl.bind(mainMod .. " + SHIFT + X", hl.dsp.submap("reset"))
    hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ action = "toggle" }))
end)

-- Mouse binds
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
