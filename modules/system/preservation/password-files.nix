# ══════════════════════════════════════════════════════════════════════
# System: passwordFiles — login passwords for hosts with a tmpfs root
# NEW (2026-12-06, fixes "asks for a password, none was set" on tempest):
# / is a tmpfs, so /etc/shadow is rebuilt on every boot from the config. Passwords
# therefore come from hashed files on the persist root: <persist.root>/passwords/<user>.
# If a file was missing, NixOS only printed a warning and the account had NO password:
# nobody could log in. Now:
#   • `set-password <user>` makes the file (asks twice, stores only the yescrypt hash, 0600)
#   • switching to a config whose files are missing is REFUSED (pre-switch check), with
#     the command to fix it, instead of booting into a locked system.
#
# First install (from the NixOS USB, /mnt mounted):
#   nix run .#set-password -- solanum /mnt
#   nix run .#set-password -- sheogorath /mnt
# Later, on the running system (change a password):
#   sudo set-password solanum
# ══════════════════════════════════════════════════════════════════════
{ ... }:
let
  # ── The command, for a given persist root ──
  mkSetPassword = pkgs: persistRoot: pkgs.writeShellApplication {
    name = "set-password";
    runtimeInputs = [ pkgs.mkpasswd pkgs.coreutils ];
    text = ''
      if [ $# -lt 1 ] || [ $# -gt 2 ]; then
        echo "usage: set-password USER [MOUNT]   (MOUNT = /mnt while installing)" >&2
        exit 2
      fi
      if [ "$(id -u)" != 0 ]; then
        exec sudo "$0" "$@"
      fi
      user="$1"
      dir="''${2:-}${persistRoot}/passwords"

      read -rsp "New password for $user: " pw1; echo
      read -rsp "Again: " pw2; echo
      if [ -z "$pw1" ] || [ "$pw1" != "$pw2" ]; then
        echo "Passwords empty or different; nothing changed." >&2
        exit 1
      fi
      hash="$(printf '%s' "$pw1" | mkpasswd -m yescrypt --stdin)"
      unset pw1 pw2
      case "$hash" in
        "\$y\$"*) ;; # yescrypt prefix (escaped, not single-quoted: shellcheck SC2016)
        *) echo "mkpasswd failed; nothing changed." >&2; exit 1 ;;
      esac

      install -d -m 700 "$dir"
      umask 077
      printf '%s\n' "$hash" > "$dir/$user.new"
      mv "$dir/$user.new" "$dir/$user"
      echo "Saved $dir/$user (hash only). It is applied at the next switch or boot."
    '';
  };
in {
  # ── `nix run .#set-password` (works from the installer, before NixOS is on disk) ──
  perSystem = { pkgs, ... }: {
    packages.set-password = mkSetPassword pkgs "/persist";
  };

  flake.nixosModules.passwordFiles = { config, lib, pkgs, ... }:
    let
      cfg = config.passwordFiles;
      dir = "${config.persist.root}/passwords"; # persist.*: system/preservation/persist.nix
    in {
      options.passwordFiles.users = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Users whose password hash is read from <persist.root>/passwords/<user>.";
      };

      config = lib.mkIf (cfg.users != [ ]) {
        users.mutableUsers = false;
        users.users = lib.genAttrs cfg.users (name: {
          hashedPasswordFile = "${dir}/${name}";
          initialPassword = lib.mkForce null; # the user modules set "password" for other hosts
        });

        environment.systemPackages = [ (mkSetPassword pkgs config.persist.root) ];

        # ── Refuse to switch into a system nobody can log in to ──
        # Runs for `nixos-rebuild switch/boot`, `nh os switch` and nixos-install.
        # Emergency bypass: NIXOS_NO_CHECK=1.
        system.preSwitchChecks.passwordFiles = ''
          missing=""
          for user in ${lib.escapeShellArgs cfg.users}; do
            if [ ! -s "${dir}/$user" ]; then
              missing="$missing $user"
            fi
          done
          if [ -n "$missing" ]; then
            echo "No password file for:$missing (${dir}/<user>)."
            echo "Without it that account has no password and cannot log in. Create it first:"
            for user in $missing; do
              echo "  installing:  nix run .#set-password -- $user /mnt"
              echo "  running:     sudo set-password $user"
            done
            exit 1
          fi
        '';
      };
    };
}
