# ══════════════════════════════════════════════════════════════════════
# Feature: desktopApps — everyday apps from the old solanum home.packages
# CHANGED: moved from modules/features/apps/desktop-apps.nix (voidarc layout, see docs/dendritic-references.md)
# NEW (decision Q3 "media + desktop tools", plus notes and photos)
# ══════════════════════════════════════════════════════════════════════
{ ... }: {
  # NEW: unfree allow-list (modules/flake/unfree.nix): Obsidian
  unfree.packages = [ "obsidian" ];

  flake.nixosModules.desktopApps = { lib, pkgs, ... }: {

    environment.systemPackages = with pkgs; [
      # ── Notes and photos ──
      obsidian              # SUPER+N (the bind already pointed at it)
      digikam               # photo library
      # ── Media ──
      mpv
      vlc
      qbittorrent
      # ── Chat ──
      vesktop               # Discord client (old: programs.vesktop)
      # ── Desktop tools ──
      qalculate-qt          # SUPER+MOD5+R
      kdePackages.filelight # disk usage
      udiskie
      # ── Shell / dev tools ──
      ripgrep
      cachix
      devenv
    ];

    # ── OBS Studio (module: adds the virtual camera kernel module) ──
    programs.obs-studio = {
      enable = true;
      enableVirtualCamera = true;
    };

    # ── Removable drives: udisks2 + udiskie automounts them (old: udiskie, udisks2) ──
    services.udisks2.enable = true;
    systemd.user.services.udiskie = {
      description = "Automount removable drives";
      wantedBy = [ "default.target" ];
      serviceConfig = {
        ExecStart = "${lib.getExe' pkgs.udiskie "udiskie"} --automount --notify --no-tray"; # getExe' : udiskie sets no mainProgram
        Restart = "on-failure";
      };
    };

    # ── Electron / Chromium apps (Obsidian, Vesktop, VSCodium) run natively on Wayland ──
    environment.sessionVariables.NIXOS_OZONE_WL = "1"; # as on the old build
  };
}
