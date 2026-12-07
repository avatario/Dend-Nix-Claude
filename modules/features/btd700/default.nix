# ══════════════════════════════════════════════════════════════════════
# Feature: btd700 — Sennheiser BTD 700 dongle for the HDB 630 headphones
# NEW (backlog "btd700 tool to pair"): replaces the old pkgs/btd700 flake and
# `echo '4\nq\n' | nix run $BTD700` with:
#   • `btd700` — CHANGED 2026-12-07: tiny Rust CLI (_rs/, std only, no crates):
#     connect [secs] / disconnect / status. Talks to /dev/hidraw directly.
#   • auto-connect: plugging in the dongle, or logging in with it plugged in,
#     reconnects the headset (user unit btd700-connect, started by udev)
#   • btd700d — upstream C daemon (package btd700d): makes the dongle the default PipeWire output
#     while the headset is connected, and switches back afterwards
#   • udev rule: the logged-in user gets the dongle (uaccess), no world-writable 0666
# The dongle itself is a standard USB audio device; no kernel driver is needed.
# ══════════════════════════════════════════════════════════════════════
{ inputs, moduleWithSystem, ... }: {
  # NEW: input declared here (flake-file). Plain source, pinned by flake.lock.
  flake-file.inputs.btd700ctl = {
    url = "github:sobalap/btd700ctl";
    flake = false;
  };

  perSystem = { pkgs, ... }: {
    # ── Package: the CLI (Rust, _rs/; also a flake of its own there) ── `nix run .#btd700 -- status`
    packages.btd700 = pkgs.rustPlatform.buildRustPackage {
      pname = "btd700";
      version = "0.2.0";
      src = ./_rs;
      cargoLock.lockFile = ./_rs/Cargo.lock;
      meta = {
        description = "Connect the headset to a Sennheiser BTD 700 dongle";
        mainProgram = "btd700";
        platforms = pkgs.lib.platforms.linux;
      };
    };

    # ── Package: upstream daemon (PipeWire sink switcher) + the old menu ──
    packages.btd700d = pkgs.stdenv.mkDerivation {
      pname = "btd700ctl";
      version = "0.1-unstable-${builtins.substring 0 8 inputs.btd700ctl.lastModifiedDate}";
      src = inputs.btd700ctl;   # pinned in flake.lock

      nativeBuildInputs = with pkgs; [ cmake pkg-config ];
      buildInputs = [ pkgs.hidapi ];

      # Upstream installs btd700d (+ a user unit pointing at /usr/local, replaced below).
      postInstall = ''
        install -Dm755 btd700_example $out/bin/btd700-menu   # the old interactive menu
        rm -rf $out/lib/systemd
      '';

      meta = {
        description = "Sennheiser BTD 700 PipeWire sink daemon + interactive menu";
        homepage = "https://github.com/sobalap/btd700ctl";
        mainProgram = "btd700d";
        platforms = pkgs.lib.platforms.linux;
      };
    };
  };

  # ── NixOS side ─────────────────────────────────────────────────────
  flake.nixosModules.btd700 = moduleWithSystem ({ self', ... }: { pkgs, ... }:
    let
      btd700 = self'.packages.btd700;
      btd700d = self'.packages.btd700d;

      # ── App-menu front end (NEW 2026-12-07) ──
      # "BTD 700 Headset" in fuzzel: pick Connect / Disconnect / Status, the answer
      # comes back as a notification (quickshell shows it).
      # absolute path: tempest sets no icon theme, so a bare "audio-headphones" was missing
      icon = "${pkgs.adwaita-icon-theme}/share/icons/Adwaita/scalable/devices/audio-headphones.svg";
      btd700-gui = pkgs.writeShellApplication {
        name = "btd700-gui";
        runtimeInputs = [ btd700 pkgs.fuzzel pkgs.libnotify ];
        text = ''
          choice=$(printf 'Connect\nDisconnect\nStatus\n' \
            | fuzzel --dmenu --prompt "BTD 700> " --lines 3) || exit 0
          case "$choice" in
            Connect)    cmd=(connect 30) ;;
            Disconnect) cmd=(disconnect) ;;
            Status)     cmd=(status) ;;
            *) exit 0 ;;
          esac
          [ "$choice" = Connect ] && notify-send -a btd700 -i ${icon} "BTD 700" "Connecting…"
          if out=$(btd700 "''${cmd[@]}" 2>&1); then urgency=normal; else urgency=critical; fi
          [ -n "$out" ] || out="done"
          notify-send -a btd700 -u "$urgency" -i ${icon} "BTD 700: $choice" "''${out#btd700: }"
        '';
      };
      btd700-desktop = pkgs.makeDesktopItem {
        name = "btd700";
        desktopName = "BTD 700 Headset";
        genericName = "Bluetooth headset";
        comment = "Connect, disconnect or check the HDB 630 on the Sennheiser BTD 700 dongle";
        exec = "${btd700-gui}/bin/btd700-gui";
        inherit icon;
        categories = [ "AudioVideo" "Audio" "Settings" ];
        keywords = [ "bluetooth" "headphones" "sennheiser" "btd700" "hdb630" ];
      };
    in {
      environment.systemPackages = [ btd700 btd700d btd700-gui btd700-desktop ];

      # ── udev: access for the logged-in user + auto-connect on plug-in ──
      # 70- sorts before 73-seat-late, which applies the uaccess tag.
      # 3542:3001 = BTD 700 (3000 = BTD 600: firmware updates only, not handled).
      services.udev.packages = [
        (pkgs.writeTextDir "lib/udev/rules.d/70-btd700.rules" ''
          SUBSYSTEM=="usb", ATTR{idVendor}=="3542", ATTR{idProduct}=="3001", TAG+="uaccess"
          SUBSYSTEM=="hidraw", ATTRS{idVendor}=="3542", ATTRS{idProduct}=="3001", TAG+="uaccess", TAG+="systemd", ENV{SYSTEMD_USER_WANTS}+="btd700-connect.service"
        '')
      ];

      # ── Auto-connect the headset ──
      # Pulled in by the dongle's device unit (udev above), so it runs on plug-in
      # and at login. Exit 3 = dongle not plugged in: not an error.
      systemd.user.services.btd700-connect = {
        description = "Connect the headset to the Sennheiser BTD 700 dongle";
        after = [ "pipewire.service" ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${btd700}/bin/btd700 connect 30";
          SuccessExitStatus = 3;
        };
      };

      # ── PipeWire sink switcher (upstream daemon, calls wpctl) ──
      systemd.user.services.btd700d = {
        description = "Switch the default PipeWire sink to the BTD 700 while connected";
        after = [ "pipewire.service" "wireplumber.service" ];
        wantedBy = [ "default.target" ];
        path = [ pkgs.wireplumber ];
        serviceConfig = {
          ExecStart = "${btd700d}/bin/btd700d";
          Restart = "on-failure";
          RestartSec = 5;
        };
      };
    });
}
