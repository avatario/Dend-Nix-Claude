# ══════════════════════════════════════════════════════════════════════
# Feature: userDirs — lowercase XDG user folders (NEW, backlog "lowercase userdirs")
# CHANGED: moved from modules/features/userdirs/default.nix (voidarc layout, see docs/dendritic-references.md)
# CHANGED: moved out of `desktop`. The defaults file alone did nothing, because
# nothing ever ran xdg-user-dirs-update under Hyprland; a user service now does,
# at every login.
# ══════════════════════════════════════════════════════════════════════
{ ... }: {
  flake.nixosModules.userDirs = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.xdg-user-dirs ];

    # ── Folder names (relative to $HOME) ──
    environment.etc."xdg/user-dirs.defaults".text = ''
      DESKTOP=desktop
      DOWNLOAD=downloads
      TEMPLATES=templates
      PUBLICSHARE=public
      DOCUMENTS=documents
      MUSIC=music
      PICTURES=pictures
      VIDEOS=videos
    '';

    # ── Apply at login ──
    systemd.user.services.xdg-user-dirs-update = {
      description = "Create lowercase XDG user directories";
      wantedBy = [ "default.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.xdg-user-dirs}/bin/xdg-user-dirs-update";
      };
    };
  };
}
