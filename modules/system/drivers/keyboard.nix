# CHANGED: moved from modules/features/keyboard/default.nix (voidarc layout, see docs/dendritic-references.md)
# Keyboard remapping for solanum's own peripherals (Corne v4, Dell keyboard, Razer mouse).
# Import `keyboard` in a host to enable it; the device IDs below are specific to those devices.
# CHANGED 2026-12-07: optional and safe on real hardware.
#   keyboard.enable = false;          turns all of it off (one line in the host)
#   keyboard.corne / dell / razer     per device (default: on)
#   keyboard.openrgb                  OpenRGB service (default: on)
# CHANGED 2026-12-07 (recovered from the old build, anna-s-h/dotfiles b0cd3de
# modules/features/_keyboard, which was never wired in): conditional on the device.
#   • Each kanata keyboard runs ONLY while its keyboard is plugged in: udev starts
#     kanata-<name> when the device appears, and the service is bound to the device,
#     so it stops when it's unplugged. Nothing runs at boot without the keyboard.
#   • Corne plugged in → kanata layout AND the xkb patch (_keyboard/keymap.xkb: RAlt
#     symbol/number layer for the @sym key). kanata's output device for the Corne is
#     named "kanata-corne"; Hyprland applies the keymap to that device only
#     (features/hyprland: hl.device "kanata-corne" → /etc/keyboard/corne.xkb).
{ ... }: {
  flake.nixosModules.keyboard = { config, lib, utils, ... }:
    let
      cfg = config.keyboard;
      opt = desc: lib.mkOption { type = lib.types.bool; default = true; description = desc; };
      # every kanata keyboard: pass unmapped keys through. (The NixOS module itself adds
      # linux-continue-if-no-devs-found.)
      defCfg = "process-unmapped-keys yes";

      corneDev = "/dev/input/by-id/usb-foostan_Corne_v4_vial:f64c2b3c-event-kbd";
      dellDev = "/dev/input/by-id/usb-DELL_Dell_USB_Wired_Entry_Keyboard-event-kbd";
      # kanata keyboard name → its device, for the keyboards that are switched on
      kanataDevs = lib.optionalAttrs cfg.corne { fortysix = corneDev; }
        // lib.optionalAttrs cfg.dell { sixty = dellDev; };
      # systemd's unit for a device path (exists while the device is plugged in)
      deviceUnit = dev: "${utils.escapeSystemdPath dev}.device";
    in {
    options.keyboard = {
      enable = opt "Keyboard / mouse remapping (kanata, keyd) and OpenRGB.";
      corne = opt "Corne v4, while it is plugged in: kanata layout (Colemak-DH, games, nav) + the xkb symbol patch.";
      dell = opt "kanata layout for the Dell USB keyboard (qwerty / Colemak-DH / games), while it is plugged in.";
      razer = opt "keyd: Razer mouse side buttons as right Shift / right Ctrl.";
      openrgb = opt "OpenRGB server for the RGB devices.";
    };

    config = lib.mkIf cfg.enable {
    services.hardware.openrgb.enable = cfg.openrgb;

    # ── kanata only while its keyboard is plugged in ──
    # udev: tag the keyboard for systemd (→ a .device unit) and pull in its kanata service
    services.udev.extraRules = lib.concatStrings (lib.mapAttrsToList (name: dev: ''
      SUBSYSTEM=="input", SYMLINK=="${lib.removePrefix "/dev/" dev}", TAG+="systemd", ENV{SYSTEMD_WANTS}+="kanata-${name}.service"
    '') kanataDevs);
    systemd.services = lib.mapAttrs' (name: dev: lib.nameValuePair "kanata-${name}" {
      wantedBy = lib.mkForce [ ];        # not at boot: udev starts it when the keyboard is there
      bindsTo = [ (deviceUnit dev) ];    # unplugged → stopped
      after = [ (deviceUnit dev) ];
    }) kanataDevs;

    # ── xkb patch for the Corne (Hyprland loads it for the "kanata-corne" device) ──
    environment.etc."keyboard/corne.xkb" = lib.mkIf cfg.corne { source = ./_keyboard/keymap.xkb; };

    services.keyd = {
      enable = cfg.razer;
      keyboards = {
        mouse = {
          ids = ["1532:00b2:19ad785e"];
          settings = {
            main = {
              mouse2 = "rightshift";
              mouse1 = "rightcontrol";
            };
          };
        };
      };
    };

    services.kanata = {
      enable = cfg.corne || cfg.dell;
      keyboards = lib.optionalAttrs cfg.corne {
        fortysix = {
          devices = [ corneDev ];
          # named output device: Hyprland gives exactly this device the xkb patch
          extraDefCfg = ''
            ${defCfg}
            linux-output-device-name kanata-corne
          '';
          config = ''
          (defsrc
            grv  q    w    f    p    b    \        del    j    l    u    y    '    bspc
            esc  a    r    s    t    g    lctl     prnt   m    n    e    i    o    ;
            tab  z    x    c    d    v                    k    h    ,    .    /    ret
                                lalt spc  ralt     lmet   rsft rctl
          )

          (defalias
            ;; tap: backtick (grave), hold: toggle layer-switching layer while held
            grl (tap-hold 200 200 grv (layer-toggle modeswitch))
            cmk (layer-switch colemakdh)
            ;;qwr (layer-switch qwerty)
            gam (layer-switch games)

            nav (layer-toggle nav)

            ;; modkey stickiness
            sft (fork (one-shot 500 lsft) 0 (ralt))
            ctl (one-shot 500 lctl)
            met (one-shot 500 lmet)
            alt (one-shot 500 lalt)
            sym (one-shot 500 ralt)

            ;; experimental
            tab (tap-hold 200 200 tab alt)
          )

          (deflayer colemakdh
            @grl q    w    f    p    b    \         del  j    l    u    y    '    bspc
            esc  a    r    s    t    g    @alt      prnt m    n    e    i    o    -
            @tab z    x    c    d    v                   k    h    ,    .    /    ret
                                @nav spc  @sym      @met @sft @ctl
          )

          (deflayer games
            @grl q    w    f    p    b    XX        del  j    l    u    y    '    bspc
            esc  a    r    s    t    g    XX        prnt m    n    e    i    o    -
            @tab z    x    c    d    v                   k    h    ,    .    /    ret
                                ctl  spc  lalt      @met @sft @sym
          )

          (deflayer nav
            @grl f1   f2   f3   f4   f5   f6        ins  XX   XX   XX   XX   XX   bspc
            esc  f7   f8   f9   f10  f11  f12       XX   left down up   rght XX   XX
            tab  f13  f14  XX   XX   XX                  XX   XX   XX   XX   XX   ret
                                @alt @sft lalt      @met spc  @ctl
          )

          (deflayer modeswitch
            XX   @cmk @gam XX   XX   XX   XX        XX   XX   XX   XX   XX   XX   XX
            XX   XX   XX   XX   XX   XX   XX        XX   XX   XX   XX   XX   XX   XX
            XX   XX   XX   XX   XX   XX                  XX   XX   XX   XX   XX   XX
                                XX   XX   XX        XX   XX   XX
          )
          '';
        };
      } // lib.optionalAttrs cfg.dell {
        sixty = {
          devices = [ dellDev ];
          extraDefCfg = defCfg;
          config = ''
          (defsrc
            grv  1    2    3    4    5    6    7    8    9    0    -    =    bspc
            tab  q    w    e    r    t    y    u    i    o    p    [    ]    \
            caps a    s    d    f    g    h    j    k    l    ;    '    ret
            lsft z    x    c    v    b    n    m    ,    .    /    rsft
            lctl lmet lalt           spc            ralt rmet rctl
          )

          (defalias
            ;; tap: backtick (grave), hold: toggle layer-switching layer while held
            grl (tap-hold 200 200 grv (layer-toggle layers))

            ;; layer-switch changes the base layer.
            qwr (layer-switch qwerty)
            cmk (layer-switch colemakdh)
            gam (layer-switch games)

            ;; tap for escape, hold for control
            cap (tap-hold-press 200 200 esc lctl)

            ;; modkey stickiness
            sft (one-shot 500 lsft)
            ctl (one-shot 500 lctl)
            met (one-shot 500 lmet)
            alt (one-shot 500 lalt)
          )

          (deflayer qwerty
            @grl 1    2    3    4    5    6    7    8    9    0    -    =    bspc
            tab  q    w    e    r    t    y    u    i    o    p    [    ]    \
            @cap a    s    d    f    g    h    j    k    l    ;    '    ret
            @sft z    x    c    v    b    n    m    ,    .    /    rsft
            @ctl @met @alt           spc            ralt rmet rctl
          )

          (deflayer games
            @grl 1    2    3    4    5    6    7    8    9    0    -    =    bspc
            tab  q    w    e    r    t    y    u    i    o    p    [    ]    \
            @cap a    s    d    f    g    h    j    k    l    ;    '    ret
            lsft z    x    c    v    b    n    m    ,    .    /    rsft
            lctl lmet lalt           spc            ralt rmet rctl
          )

          (deflayer colemakdh
            @grl 1    2    3    4    5    6    7    8    9    0    -    =    bspc
            tab  q    w    f    p    b    j    l    u    y    ;    [    ]    \
            @cap a    r    s    t    g    m    n    e    i    o    '    ret
            @sft x    c    d    v    z    k    h    ,    .    /    rsft
            @ctl @met @alt           spc            ralt rmet rctl
          )

          (deflayer layers
            _    @qwr @cmk @gam    _    _    _    _    _    _    _    _    _    _
            _    _    _    _    _    _    _    _    _    _    _    _    _    _
            _    _    _    _    _    _    _    _    _    _    _    _    _
            _    _    _    _    _    _    _    _    _    _    _    _
            _    _    _              _              _    _    _
          )
          '';
        };
      };
    };
  };
  };
}
