# CHANGED: moved from modules/features/core/bootloader.nix (voidarc layout, see docs/dendritic-references.md)
{...}:{
  flake.nixosModules.bootloader = {pkgs, ...}: {

    boot = {
      loader = {
        # CHANGED 2026-12-07: the menu was up for 1 s, too short to pick an older
        # generation. 5 s now; any key stops the countdown. Arrow keys pick a
        # generation ("NixOS ... Generation N"), Enter boots it, d makes it the default.
        timeout = 5;
        efi.canTouchEfiVariables = true;
        systemd-boot = {
          enable = true;
          # keep the last 10 generations in the menu; the 1 GiB ESP holds ~10 kernel +
          # initrd pairs (amdgpu firmware makes initrds big). Older ones are still in
          # the store until garbage-collected: `nixos-rebuild switch --rollback`.
          configurationLimit = 10;
          editor = false;      # no kernel command line editing at boot (root shell otherwise)
          consoleMode = "max"; # readable menu on a 4K screen
        };
      };
      kernelPackages = pkgs.linuxPackages_latest;
    };

  };
}
