{ inputs, ... }: {
  # NEW: input declared here (flake-file)
  flake-file.inputs.disko.url = "github:nix-community/disko";
  flake.nixosModules.tempestDisks = { ... }: {
    imports = [ inputs.disko.nixosModules.disko ];

    # Apply with:
    # sudo nix --extra-experimental-features "nix-command flakes" run 'github:nix-community/disko/latest#disko-install' -- --flake .#tempest --disk main /dev/USEREALDISKNAME

    disko.devices.nodev = {
      "/" = {
        fsType = "tmpfs";
        mountOptions = [
          "size=25%"
          "mode=755"
        ];
      };
    };
    disko.devices.disk.main = {
      # MS-S1 MAX has two M.2 slots (PCIe 4.0 x4 and x1): use the x4 one, ideally by /dev/disk/by-id
      device = "/dev/nvme0n1";
      type = "disk";
      content.type = "gpt";
      content.partitions = {
        # needed if I want to support legacy/BIOS:
        #boot = {
        #  name = "boot";
        #  size = "1M";
        #  type = "EF02";
        #};
        esp = {
          name = "ESP";
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        #swap = {};
        root = {
          name = "root";
          size = "100%";
          content = {
            type = "btrfs";
            extraArgs = [ "-f" ];
            subvolumes = {
              "/persist" = {
                mountOptions = [ "subvol=persist" "compress=zstd" "noatime" ];
                mountpoint = "/persist";
              };
              "/nix" = {
                mountOptions = [ "subvol=nix" "compress=zstd" "noatime" ];
                mountpoint = "/nix";
              };
              # NEW 2026-12-07: /home is a real subvolume, not tmpfs + preservation binds,
              # so everything in the home survives a reboot. Existing install: see
              # docs/home-subvolume.md (one-time move from /persist/home).
              "/home" = {
                mountOptions = [ "subvol=home" "compress=zstd" "noatime" ];
                mountpoint = "/home";
              };
            };
          };
        };
      };
    };
  };
}
