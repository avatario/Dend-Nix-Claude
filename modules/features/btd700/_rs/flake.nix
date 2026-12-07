# btd700 on its own (the dotfiles flake builds the same crate as packages.btd700):
#   nix run "github:avatario/dotfiles?dir=modules/features/btd700/_rs" -- status
#   nix build .   (in this folder)
# The dongle needs read/write on its /dev/hidraw node: the dotfiles' btd700 module adds a
# uaccess udev rule; elsewhere run it with sudo or add a similar rule.
{
  description = "Connect the headset to a Sennheiser BTD 700 dongle (Rust, std only)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (s: f nixpkgs.legacyPackages.${s});
    in {
      packages = forAll (pkgs: {
        default = pkgs.rustPlatform.buildRustPackage {
          pname = "btd700";
          version = "0.2.0";
          src = ./.;
          cargoLock.lockFile = ./Cargo.lock;
          meta = {
            description = "Connect the headset to a Sennheiser BTD 700 dongle";
            mainProgram = "btd700";
            platforms = pkgs.lib.platforms.linux;
          };
        };
      });
      devShells = forAll (pkgs: {
        default = pkgs.mkShell { packages = with pkgs; [ cargo rustc clippy rustfmt ]; };
      });
    };
}
