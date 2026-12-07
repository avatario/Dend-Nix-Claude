# CHANGED: moved from modules/features/preservation/default.nix (voidarc layout, see docs/dendritic-references.md)
# Persistence for hosts whose / is a tmpfs. The host must define a
# fileSystems."/persist" (or a disko mountpoint) that holds the real data.
# CHANGED 2026-12-07 (again): /home is a normal folder on the tmpfs root, as on any
# NixOS. Every normal user's home folder (/home/<user>) is kept whole: it is
# bind-mounted from <persist.root>/home/<user>, so everything in it survives a reboot.
{ inputs, ... }: {
  # NEW: input declared here (flake-file), not in flake.nix
  flake-file.inputs.preservation.url = "github:nix-community/preservation";

  flake.nixosModules.preservation = { config, lib, ... }:
    let
      cfg = config.persist; # options: system/preservation/persist.nix
      # users.users.<name> with isNormalUser: their home folders are kept
      homes = lib.mapAttrsToList (_: u: {
        directory = u.home;
        user = u.name;
        inherit (u) group;
        mode = u.homeMode;
      }) (lib.filterAttrs (_: u: u.isNormalUser && u.createHome) config.users.users);
    in {
    imports = [ inputs.preservation.nixosModules.preservation ];

    # preservation needs systemd in the initrd: the default on 26.05, and the only
    # stage 1 from 26.11 on (where setting boot.initrd.systemd.enable is an error)
    boot.tmp.cleanOnBoot = true;
    fileSystems.${cfg.root}.neededForBoot = true;

    # the machine-id is bind-mounted from /persist in the initrd, so there is
    # nothing for systemd to commit
    systemd.suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];

    preservation = {
      enable = true;
      # CHANGED: the root and the feature lists come from persist.*
      preserveAt.${cfg.root} = {
        files = [
          { file = "/etc/machine-id"; inInitrd = true; }
        ] ++ cfg.files;
        directories = [
          "/var/lib/systemd/timers"
          "/var/lib/nixos"
          "/var/log"
          "/var/lib/bluetooth"
          "/var/lib/boltd"        # authorised USB4 / Thunderbolt devices
          "/var/lib/fwupd"
          "/var/lib/alsa"
          "/var/lib/upower"
          "/var/lib/cups"
          "/etc/NetworkManager/system-connections"
        ] ++ homes ++ cfg.directories;
      };
    };
  };
}
