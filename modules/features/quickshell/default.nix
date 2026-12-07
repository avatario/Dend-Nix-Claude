# ══════════════════════════════════════════════════════════════════════
# Feature: quickshell — "solanoid", the desktop shell: notifications + clock popup
# (NEW, decision Q5). Your QML from the old build (modules/homeManager/quickshell),
# recoloured: every hard-coded colour comes from SolanoidColors.qml, generated below
# from the colors module.
#
# CHANGED 2026-12-07 ("fix solanoid"):
#   • the colour singleton was called Palette.qml, but QtQuick has its own `Palette`
#     type, which won: every colour was undefined (white clock, warnings in qs log).
#     Renamed to SolanoidColors.
#   • it is a command again, as on the old build: `solanoid` = quickshell with this
#     config baked in (QS_CONFIG_PATH), so
#       solanoid                         start the shell (Hyprland autostart)
#       solanoid ipc call clock toggle   clock popup (SUPER+T)
#       solanoid log                     its log
# Provides: notification daemon (cards top-right), clock popup (IPC target "clock").
# ══════════════════════════════════════════════════════════════════════
{ config, moduleWithSystem, ... }:
let
  c = config.colors;
in {
  perSystem = { pkgs, ... }:
    let
      # ── Colour singleton for the QML ──
      colors = pkgs.writeText "SolanoidColors.qml" ''
        pragma Singleton
        // Generated from the flake's colors module (system/systemTheme/colors.nix). Do not edit.
        import Quickshell
        import QtQuick

        Singleton {
          readonly property color background: "#${c.common.background}"
          readonly property color backgroundTranslucent: "#dd${c.common.background}"
          readonly property color borderTranslucent: "#aa${c.common.midtone}"
          readonly property color panel: "#${c.common.background-panel}"
          readonly property color selection: "#${c.common.background-selection}"
          readonly property color midtone: "#${c.common.midtone}"
          readonly property color foreground: "#${c.common.foreground}"
          readonly property color foregroundAccent: "#${c.common.foreground-accent}"
          readonly property color accent: "#${c.accent}"
          readonly property color red: "#${c.ansi.red}"
        }
      '';

      # ── The config folder: your QML + the colours ──
      shellConfig = pkgs.runCommand "solanoid-config" { } ''
        mkdir -p $out
        cp ${./qml}/*.qml $out/
        cp ${colors} $out/SolanoidColors.qml
      '';
    in {
      packages.solanoid = pkgs.writeShellApplication {
        name = "solanoid";
        text = ''
          export QS_CONFIG_PATH=${shellConfig}
          # icon theme for notification icons sent by name (CHANGED 2026-12-07: none was
          # set, so every named icon drew Qt's magenta/black "missing" square)
          export QS_ICON_THEME=Papirus-Dark
          export XDG_DATA_DIRS="${pkgs.papirus-icon-theme}/share:${pkgs.hicolor-icon-theme}/share:''${XDG_DATA_DIRS:-/run/current-system/sw/share}"
          exec ${pkgs.lib.getExe pkgs.quickshell} "$@"
        '';
        meta.description = "solanoid: quickshell notifications + clock popup";
      };
    };

  # `solanoid` (and plain `qs`) on PATH; Hyprland calls solanoid by store path
  flake.nixosModules.quickshell = moduleWithSystem ({ self', ... }: { pkgs, ... }: {
    environment.systemPackages = [ self'.packages.solanoid pkgs.quickshell ];
  });
}
