-- ════════════════════════════════════════════════════════════════════
-- Hyprland main config (Lua). `nix` is set by modules/features/hyprland/default.nix
-- ════════════════════════════════════════════════════════════════════

-- ── Modules ─────────────────────────────────────────────────────────
require("binds")
require("animations")

-- ── General look and behaviour ──────────────────────────────────────

hl.config({
    animations = {
        enabled = true,
    },
    decoration = {
        blur = {
            enabled = true,
            passes = 1,
            size = 3,
            special = true,
        },
        shadow = {
            color = nix.colors.shadow, -- CHANGED: palette (was 0xee001a1a)
            color_inactive = 0x00000000,
            enabled = true,
            range = 12,
            render_power = 2,
        },
        rounding = 4,
    },
    dwindle = {
        smart_split = true,
    },
    general = {
        allow_tearing = false,
        border_size = 2,
        col = {
            active_border = { colors = { nix.colors.active1, nix.colors.active2 }, angle = 45 }, -- CHANGED: palette
            inactive_border = nix.colors.inactive, -- CHANGED: palette
        },
        gaps_in = 4,
        gaps_out = 8,
        layout = "dwindle",
    },
    input = {
        float_switch_override_focus = 0,
        follow_mouse = 2,
    },
    misc = {
        enable_anr_dialog = false,
        focus_on_activate = true,
        key_press_enables_dpms = true,
    },
})

-- Corne v4 (through kanata): RAlt symbol/number layer. CHANGED 2026-12-07.
-- The device only exists while the Corne is plugged in (system/drivers/keyboard.nix),
-- so other keyboards keep the normal layout.
hl.device({
    name = "kanata-corne",
    kb_file = "/etc/keyboard/corne.xkb",
})

-- ── Autostart ───────────────────────────────────────────────────────
hl.on("hyprland.start", function()
    --hl.exec_cmd("/nix/store/ai8mmqghspvnhv2jz12pfg6b6dqmg3b3-dbus-1.16.2/bin/dbus-update-activation-environment --systemd --all && systemctl --user stop hyprland-session.target && systemctl --user start hyprland-session.target")
    --hl.exec_cmd("bash ~/dotfiles/startup.sh")
    hl.exec_cmd(nix.terminal, { workspace = "special:term silent" })
    --hl.exec_cmd("kdeconnect-app", { workspace = "special:hidden silent" })
    hl.exec_cmd(nix.hypridle) -- CHANGED: runs with a generated config (lock 10 min, screens off 15 min)
    -- NEW (old-build import):
    hl.exec_cmd(nix.solanoid)    -- solanoid (quickshell): notifications + clock popup
    hl.exec_cmd(nix.clipWatch)   -- clipboard history for SUPER+MOD5+P
    hl.exec_cmd(nix.keepassxc, { workspace = "special:passwords silent" }) -- SUPER+P shows it
end)

-- ── Cursor ── CHANGED: the package is now installed by the theme feature
hl.env("HYPRCURSOR_THEME", "rose-pine-hyprcursor")
hl.env("HYPRCURSOR_SIZE", "24")

-- ── Monitors ────────────────────────────────────────────────────────
-- NEW (backlog "monitors per system with fallback"):
-- 1. fallback: any monitor without its own rule gets its preferred mode, auto position and scale
hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = "auto",
})

-- 2. per-host rules: each host writes /etc/hypr/monitors.lua (see its system.nix).
--    pcall: without the file (or during the build-time config check) the fallback is used.
pcall(dofile, "/etc/hypr/monitors.lua")
