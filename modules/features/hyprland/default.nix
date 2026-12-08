# ══════════════════════════════════════════════════════════════════════
# Feature: hyprland — wrapped Hyprland (Lua config) + its NixOS side
# The wrapper bakes the config into the package (built and checked with
# `hyprland --verify-config`); the Lua files read program paths from the `nix` table.
# CHANGED (old-build import): custom-mirage colours, MesloLGS font, quickshell,
# cliphist, keepassxc, qalculate and the pass picker in the `nix` table.
# ══════════════════════════════════════════════════════════════════════
{ config, inputs, moduleWithSystem, self, ... }:
let
  c = config.colors;
in {

  # ── Wrapped Hyprland package ───────────────────────────────────────
  flake.wrappers.hyprland = moduleWithSystem ({ self', ... }: { pkgs, ... }:
    let
      getExe = pkgs.lib.getExe;

      # ── Idle and lock (NEW, backlog "hypridle") ──
      # Lock after 10 min, screens off after 15. No suspend: this box runs long AI jobs.
      hyprlockConf = pkgs.writeText "hyprlock.conf" ''
        general {
          hide_cursor = true
        }
        background {
          color = rgb(${c.common.background})
          blur_passes = 2
        }
        input-field {
          size = 300, 50
          outer_color = rgb(${c.accent})
          inner_color = rgb(${c.common.background-panel})
          font_color = rgb(${c.common.foreground})
          check_color = rgb(${c.ansi.yellow})
          fail_color = rgb(${c.ansi.red})
          placeholder_text = password
        }
        label {
          text = $TIME
          color = rgb(${c.common.foreground})
          font_size = 64
          font_family = MesloLGS Nerd Font
          position = 0, 120
          halign = center
          valign = center
        }
      '';
      lock = "${getExe pkgs.hyprlock} -c ${hyprlockConf}";
      hypridleConf = pkgs.writeText "hypridle.conf" ''
        general {
          lock_cmd = pidof hyprlock || ${lock}
          before_sleep_cmd = loginctl lock-session
          after_sleep_cmd = hyprctl dispatch dpms on
        }
        listener {
          timeout = 600
          on-timeout = loginctl lock-session
        }
        listener {
          timeout = 900
          on-timeout = hyprctl dispatch dpms off
          on-resume = hyprctl dispatch dpms on
        }
      '';

      # ── Clipboard history (NEW, decision Q5: replaces the dead `qs ipc call clipboard`) ──
      # The watcher stores every copy; the picker shows them in fuzzel and copies the choice.
      clipWatch = "${pkgs.lib.getExe' pkgs.wl-clipboard "wl-paste"} --watch ${getExe pkgs.cliphist} store";
      clipPick = pkgs.writeShellScript "clipboard-pick" ''
        ${getExe pkgs.cliphist} list \
          | ${getExe pkgs.fuzzel} --dmenu --prompt "clipboard> " \
          | ${getExe pkgs.cliphist} decode \
          | ${pkgs.lib.getExe' pkgs.wl-clipboard "wl-copy"}
      '';
    in {
      imports = [ inputs.wrappers.lib.wrapperModules.hyprland ];

      lua.dirs = [ ./. ];

      # ── Paths and colours handed to the Lua config ──
      # CHANGED: rofi → fuzzel; added lock, colors; hypridle now gets a config file
      # (it exited at once without one). CHANGED: dropped the unused pkgs-unstable arg.
      configFile = ''
        nix = {
          terminal = "${getExe pkgs.foot}";
          yazi = "${getExe pkgs.yazi}";
          launcher = "${getExe pkgs.fuzzel}";
          btop = "${getExe pkgs.btop}";
          playerctl = "${getExe pkgs.playerctl}";
          wpctl = "${pkgs.lib.getExe' pkgs.wireplumber "wpctl"}";
          hypridle = "${getExe pkgs.hypridle} -c ${hypridleConf}";
          lock = "${lock}";
          obsidian = "${getExe pkgs.obsidian}";
          screenshot = "${getExe self'.packages.screenshot}";
          -- NEW (old-build import)
          solanoid = "${getExe self'.packages.solanoid}"; -- CHANGED 2026-12-07: quickshell config as a command
          clipWatch = "${clipWatch}";
          clipPick = "${clipPick}";
          calculator = "${getExe pkgs.qalculate-qt}";
          keepassxc = "${getExe pkgs.keepassxc}";
          passPick = "${getExe self'.packages.pass-pick}";
          colors = {
            active1 = "rgba(${c.accent}ee)",
            active2 = "rgba(${c.ansi.cyan}ee)",
            inactive = "rgba(${c.common.midtone}aa)",
            shadow = 0xee${c.common.background-gutter},
          },
        }

        dofile("${./hyprland.lua}")
      '';
      # Corne xkb patch: hyprland.lua hl.device "kanata-corne" (file from system/drivers/keyboard.nix)
    });

  # ── NixOS side ─────────────────────────────────────────────────────
  flake.nixosModules.hyprland = moduleWithSystem ({ self', ... }: { pkgs, ... }: {
    programs.hyprland = {
      enable = true;
      package = self'.packages.hyprland;
      withUWSM = false;    # CHANGED: backlog "remove uwsm" (greetd starts Hyprland directly)
      xwayland.enable = true;
    };

    # hyprlock needs its PAM service to check the password
    programs.hyprlock.enable = true;

    # ── Desktop portals (NEW, backlog "desktop portals") ──
    # Hyprland's portal (screen sharing, screenshots) comes with programs.hyprland;
    # the GTK one adds file pickers, settings and app chooser.
    xdg.portal = {
      enable = true;
      extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
      config.hyprland.default = [ "hyprland" "gtk" ];
      xdgOpenUsePortal = true; # NEW (as on the old build): xdg-open goes through the portal
    };

    environment.systemPackages = with pkgs; [ wl-clipboard cliphist playerctl brightnessctl ];
  });
}
