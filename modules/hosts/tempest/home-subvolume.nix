# ══════════════════════════════════════════════════════════════════════
# tempest: one-time move of an existing install to the /home subvolume — NEW 2026-12-07
# disks.nix now has a btrfs subvolume "home" mounted at /home. A fresh install
# (disko) creates it. A machine installed BEFORE this change has none, and its home
# folders live in /persist/home/<user>/… (the old preservation binds).
#
# Do this on tempest BEFORE switching to a config with the /home subvolume
# (otherwise /home can't be mounted and boot stops in emergency mode):
#   cd ~/dotfiles && git pull
#   sudo nix run .#move-home
#   sudo nixos-rebuild boot --flake .#tempest && sudo reboot
# It creates the subvolume and copies /persist/home into it (reflink, no extra space).
# The old copy stays in /persist/home until you delete it yourself.
# ══════════════════════════════════════════════════════════════════════
{ ... }: {
  perSystem = { pkgs, ... }: {
    packages.move-home = pkgs.writeShellApplication {
      name = "move-home";
      runtimeInputs = with pkgs; [ btrfs-progs util-linux coreutils ];
      text = ''
        [ "$(id -u)" = 0 ] || { echo "run as root: sudo nix run .#move-home" >&2; exit 1; }
        dev="''${1:-/dev/disk/by-partlabel/disk-main-root}"
        top=$(mktemp -d)
        mount -o subvolid=5 "$dev" "$top"
        trap 'umount "$top"; rmdir "$top"' EXIT
        if [ -e "$top/home" ]; then
          echo "subvolume 'home' already exists on $dev; nothing to do."
          exit 0
        fi
        btrfs subvolume create "$top/home"
        if [ -d /persist/home ]; then
          cp -a --reflink=auto /persist/home/. "$top/home/"
        fi
        # preservation made some parents as root; give each home back to its user
        for d in "$top"/home/*/; do
          [ -d "$d" ] || continue
          u=$(basename "$d")
          if id "$u" >/dev/null 2>&1; then chown "$u":users "$d"; fi
        done
        echo "Done: $dev subvolume 'home' created from /persist/home."
        echo "Next: sudo nixos-rebuild boot --flake .#tempest && sudo reboot"
      '';
    };
  };
}
