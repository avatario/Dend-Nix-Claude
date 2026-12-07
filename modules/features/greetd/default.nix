# ══════════════════════════════════════════════════════════════════════
# Feature: greetd — login screen (NEW, backlog "fix or replace sddm")
# Replaces SDDM (missing cursor, invisible popup), chosen 2026-12-06.
# tuigreet is a text login on tty1 that starts Hyprland directly: nothing to theme or break.
# ══════════════════════════════════════════════════════════════════════
{ ... }: {
  flake.nixosModules.greetd = { config, lib, pkgs, ... }: {
    # ── State kept across reboots (tmpfs root) ── NEW: per-feature persistence
    persist.directories = [
      { directory = "/var/cache/tuigreet"; user = "greeter"; group = "greeter"; } # last user / session
    ];

    services.greetd = {
      enable = true;
      useTextGreeter = true; # keeps boot messages from drawing over the greeter
      settings.default_session = {
        user = "greeter";
        # --remember: last user · --asterisks: show typed password length · --time: clock
        command = lib.concatStringsSep " " [
          (lib.getExe pkgs.tuigreet)
          "--time --remember --remember-user-session --asterisks"
          "--greeting 'Welcome to ${config.networking.hostName}'"
          # CHANGED 2026-12-07: Hyprland 0.53+ wants its watchdog launcher (restarts it after a
          # crash, else it warns "started without start-hyprland"). The wrapped package's
          # start-hyprland links to the unwrapped one, so --path points it at the wrapped
          # Hyprland (with our Lua config).
          "--cmd '${config.programs.hyprland.package}/bin/start-hyprland --path ${lib.getExe config.programs.hyprland.package}'"
        ];
      };
    };
  };
}
