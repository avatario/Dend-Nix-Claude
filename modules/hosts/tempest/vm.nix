# ══════════════════════════════════════════════════════════════════════
# tempest: test VM (QEMU) — NEW 2026-12-07
# Boots tempest's real config (greetd → Hyprland) in a window, e.g. from WSL (WSLg) or
# any Linux desktop. Everything here is inside `virtualisation.vmVariant`, which is only
# used by `system.build.vm` / `nixos-rebuild build-vm`: the real machine is unaffected
# and keeps its password files (/persist/passwords, set-password).
#
# Run:   nix run .#tempest-vm            (disk kept in ~/tempest-vm/tempest.qcow2)
# Fresh: rm ~/tempest-vm/tempest.qcow2
# Login in the VM only: solanum / test, sheogorath / test
# ══════════════════════════════════════════════════════════════════════
{ self, ... }: {
  flake.nixosModules.tempestConfiguration = { lib, ... }: {
    virtualisation.vmVariant = {
      virtualisation = {
        memorySize = 12288;
        cores = 8;
        diskSize = 32768;
        graphics = true;
        resolution = { x = 1920; y = 1080; };
        # Hyprland needs GL: virtio GPU with host OpenGL (virgl), shown in a GTK window
        qemu.options = [ "-vga none" "-device virtio-vga-gl" "-display gtk,gl=on,zoom-to-fit=on" ];

        # Same layout as the real disks.nix: tmpfs root, /persist and /home kept.
        # The VM's one disk image is /persist; /home is a folder on it.
        fileSystems."/" = lib.mkForce {
          device = "tmpfs";
          fsType = "tmpfs";
          options = [ "mode=755" "size=4G" ];
        };
        fileSystems."/persist" = {
          device = "/dev/disk/by-label/nixos";
          fsType = "ext4";
          neededForBoot = true;
        };
        fileSystems."/home" = {
          device = "/persist/home";
          fsType = "none";
          options = [ "bind" "x-systemd.requires-mounts-for=/persist" ];
          depends = [ "/persist" ];
        };
      };

      # Test passwords, VM only (the real host reads /persist/passwords/<user>)
      users.users.solanum = { hashedPasswordFile = lib.mkForce null; initialPassword = lib.mkOverride 10 "test"; };
      users.users.sheogorath = { hashedPasswordFile = lib.mkForce null; initialPassword = lib.mkOverride 10 "test"; };
      # a fresh disk image has no /persist/home yet; make it before /home is bind-mounted
      systemd.services.vm-home-source = {
        description = "Create /persist/home for the VM's /home bind mount";
        unitConfig = { DefaultDependencies = false; RequiresMountsFor = "/persist"; };
        before = [ "home.mount" ];
        requiredBy = [ "home.mount" ];
        serviceConfig = { Type = "oneshot"; RemainAfterExit = true; };
        script = "mkdir -p -m 0755 /persist/home";
      };

      # virtio-gpu has no hardware cursor planes
      environment.sessionVariables.WLR_NO_HARDWARE_CURSORS = "1";
      # the VM has no SMART disks
      services.smartd.enable = lib.mkForce false;
    };
  };

  # ── `nix run .#tempest-vm` ──
  perSystem = { pkgs, ... }: {
    packages.tempest-vm = pkgs.writeShellApplication {
      name = "tempest-vm";
      text = ''
        mkdir -p "$HOME/tempest-vm"
        export NIX_DISK_IMAGE="''${NIX_DISK_IMAGE:-$HOME/tempest-vm/tempest.qcow2}"
        exec ${self.nixosConfigurations.tempest.config.system.build.vm}/bin/run-tempest-vm "$@"
      '';
    };
  };
}
