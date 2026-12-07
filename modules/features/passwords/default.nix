# ══════════════════════════════════════════════════════════════════════
# Feature: passwords — pass + KeePassXC (NEW, decision Q2: both, as on the old build)
#   • pass: same settings as the old home-manager programs.password-store
#     (store inside the dotfiles repo under private/passwords, 60 s clipboard),
#     Wayland clipboard build, GnuPG agent with a Qt PIN prompt.
#   • pass-pick: fuzzel list of entries → copies the chosen one (SUPER+B).
#   • KeePassXC: runs on the "passwords" special workspace (SUPER+P); the Zen
#     add-on talks to it through the native-messaging host (features/zen).
# The store and ~/.gnupg are kept across reboots by tempest/preservation.nix.
# ══════════════════════════════════════════════════════════════════════
{ ... }: {

  # ── pass-pick: fuzzel picker for pass ──────────────────────────────
  perSystem = { pkgs, ... }: {
    packages.pass-pick = pkgs.writeShellApplication {
      name = "pass-pick";
      runtimeInputs = with pkgs; [ pass-wayland fuzzel findutils gnused coreutils ];
      text = ''
        store="''${PASSWORD_STORE_DIR:-$HOME/.password-store}"
        entry=$(cd "$store" && find . -name '*.gpg' -printf '%P\n' \
          | sed 's/\.gpg$//' | sort | fuzzel --dmenu --prompt "pass> ") || exit 0
        [ -n "$entry" ] && pass show --clip "$entry"
      '';
    };
  };

  # ── NixOS side ─────────────────────────────────────────────────────
  flake.nixosModules.passwords = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      pass-wayland # `pass`, copies with wl-copy
      keepassxc
    ];

    # ── pass settings (old: programs.password-store.settings) ──
    environment.sessionVariables = {
      PASSWORD_STORE_DIR = "$HOME/dotfiles/private/passwords"; # CHANGED: the repo is ~/dotfiles on tempest
      PASSWORD_STORE_CLIP_TIME = "60";
    };

    # ── GnuPG agent: decrypts the store, asks for the key's passphrase ──
    programs.gnupg.agent = {
      enable = true;
      pinentryPackage = pkgs.pinentry-qt;
    };
  };
}
