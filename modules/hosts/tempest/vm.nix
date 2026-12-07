# ══════════════════════════════════════════════════════════════════════
# tempest: test VM (QEMU) — NEW 2026-12-07
# Boots tempest's real config (greetd → Hyprland) in a window, e.g. from WSL (WSLg) or
# any Linux desktop. Everything here is inside `virtualisation.vmVariant`, which is only
# used by `system.build.vm` / `nixos-rebuild build-vm`: the real machine is unaffected
# and keeps its password files (/persist/passwords, set-password).
#
# Run:   nix run .#tempest-vm            (disk kept in ~/tempest-vm/tempest.qcow2)
#        TEMPEST_VM_GL=1 nix run .#tempest-vm   host OpenGL (virgl): fast, needs a real
#                                                 GPU on the host (not WSL: no render node)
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
        # The GPU + window are picked by the tempest-vm launcher below (plain virtio-vga,
        # guest renders in software = works everywhere incl. WSLg; or virgl with GL).
        qemu.options = [ "-vga none" ];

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

      # virtio-gpu has no hardware cursor planes; without virgl Mesa renders in software
      environment.sessionVariables.WLR_NO_HARDWARE_CURSORS = "1";
      environment.sessionVariables.AQ_NO_ATOMIC = "1";
      # the VM has no SMART disks; QEMU's empty floppy drive only logs I/O errors
      services.smartd.enable = lib.mkForce false;
      boot.blacklistedKernelModules = [ "floppy" ];
    };
  };

  # ── `nix run .#tempest-vm` ──
  perSystem = { pkgs, ... }: {
    packages.tempest-vm = pkgs.writeShellApplication {
      name = "tempest-vm";
      text = ''
        mkdir -p "$HOME/tempest-vm"
        export NIX_DISK_IMAGE="''${NIX_DISK_IMAGE:-$HOME/tempest-vm/tempest.qcow2}"
        if [ "''${TEMPEST_VM_GL:-0}" = 1 ]; then
          gpu="-device virtio-vga-gl -display gtk,gl=on,zoom-to-fit=on"
        else
          gpu="-device virtio-vga,xres=1920,yres=1080 -display gtk,zoom-to-fit=on"
        fi
        export QEMU_OPTS="$gpu ''${QEMU_OPTS:-}"
        exec ${self.nixosConfigurations.tempest.config.system.build.vm}/bin/run-tempest-vm "$@"
      '';
    };
  };
}
