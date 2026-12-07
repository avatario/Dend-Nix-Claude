# ══════════════════════════════════════════════════════════════════════
# Feature: foot — terminal emulator (NEW, backlog "terminal emulator")
# Chosen 2026-12-06 over kitty/wezterm: Wayland-native, lightest, already used by Hyprland.
# Config goes to /etc/xdg/foot/foot.ini, so it applies to every user.
# CHANGED (decisions Q8, Q9): MesloLGS Nerd Font and the custom-mirage palette,
# mapped exactly like the old modules/homeManager/terminal/terminal.nix.
# ══════════════════════════════════════════════════════════════════════
{ config, ... }:
let
  c = config.colors;
  a = c.ansi;
in {
  flake.nixosModules.foot = { ... }: {
    programs.foot = {
      enable = true;
      enableZshIntegration = true;

      settings = {
        # ── Window and font ──
        main = {
          font = "MesloLGS Nerd Font:size=14"; # CHANGED: as on the old build
          pad = "8x8";
        };
        mouse.hide-when-typing = "yes";
        scrollback.lines = 10000;

        # ── Colours from the flake palette ──
        # CHANGED 2026-12-07: foot 1.24 renamed [colors] to [colors-dark] (+ [colors-light]);
        # the old name printed one "deprecated" warning per key in every new terminal.
        colors-dark = {
          alpha = "0.90";
          background = c.common.background;
          foreground = c.common.foreground;
          selection-background = c.common.background-selection;
          selection-foreground = c.common.foreground;
          regular0 = a.black; regular1 = a.red;     regular2 = a.green; regular3 = a.yellow;
          regular4 = a.blue;  regular5 = a.magenta; regular6 = a.cyan;  regular7 = a.white;
          bright0 = a.black-bold; bright1 = a.red-bold;     bright2 = a.green-bold; bright3 = a.yellow-bold;
          bright4 = a.blue-bold;  bright5 = a.magenta-bold; bright6 = a.cyan-bold;  bright7 = a.white-bold;
        };
      };
    };
  };
}
