# ══════════════════════════════════════════════════════════════════════
# Feature: music — mpd + mpd-mpris + rmpc (NEW, imported from the old build's
# modules/homeManager/music/music.nix; decisions Q3, Q10)
#   • mpd runs as YOUR user service (as home-manager did), output to PipeWire,
#     listening on 127.0.0.1:6600 only. Library: `music.directory` (tempest: the NAS).
#     Database, playlists and state live in ~/.local/share/mpd + ~/.local/state/mpd.
#   • mpd-mpris: media keys / playerctl control mpd (upstream user unit).
#   • rmpc: the terminal client, with your old config baked in (rmpc.ron).
#   • spotdl: download tracks into the library.
# ══════════════════════════════════════════════════════════════════════
{ ... }: {
  flake.nixosModules.music = { config, lib, pkgs, ... }:
    let
      cfg = config.music;

      # ── mpd config (old: services.mpd + extraConfig) ──
      mpdConf = pkgs.writeText "mpd.conf" ''
        music_directory     "${cfg.directory}"
        playlist_directory  "~/.local/share/mpd/playlists"
        db_file             "~/.local/share/mpd/database"
        sticker_file        "~/.local/share/mpd/sticker.sql"
        state_file          "~/.local/state/mpd/state"
        bind_to_address     "127.0.0.1"
        port                "6600"

        audio_output {
          type            "pipewire"
          name            "PipeWire Sound Server"
        }
      '';

      # ── rmpc with your config (no ~/.config file needed) ──
      rmpc = pkgs.symlinkJoin {
        name = "rmpc-configured";
        paths = [ pkgs.rmpc ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/rmpc --add-flags "--config ${./rmpc.ron}"
        '';
        meta.mainProgram = "rmpc";
      };
    in {

      # ── Options (set per host) ──
      options.music.directory = lib.mkOption {
        type = lib.types.str;
        default = "~/music/maintained";
        example = "/mnt/NAS/media/music";
        description = "Music library mpd reads (the old build used ~/music/maintained).";
      };

      config = {
        environment.systemPackages = [ rmpc pkgs.mpd pkgs.spotdl ];

        # ── mpd (user service) ──
        systemd.user.services.mpd = {
          description = "Music Player Daemon";
          after = [ "pipewire.service" ];
          wantedBy = [ "default.target" ];
          serviceConfig = {
            ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p %h/.local/share/mpd/playlists %h/.local/state/mpd";
            ExecStart = "${lib.getExe pkgs.mpd} --no-daemon ${mpdConf}";
            Restart = "on-failure";
          };
        };

        # ── mpd-mpris (upstream user unit) ──
        systemd.packages = [ pkgs.mpd-mpris ];
        systemd.user.services.mpd-mpris = {
          wantedBy = [ "default.target" ];
          requires = [ "mpd.service" ];
        };
      };
    };
}
