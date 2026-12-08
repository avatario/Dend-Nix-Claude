# ══════════════════════════════════════════════════════════════════════
# Feature: zsh — wrapped zsh (config baked into the package) + login shell
# CHANGED: finished per backlog "finish configuring zsh": history path, aliases,
# completion / suggestions / highlighting; plus direnv, atuin and zoxide hooks.
# CHANGED (old-build import): history is atuin only (decision Q4), and the old
# aliases egrep / fgrep / mount / top / gs are back.
# ══════════════════════════════════════════════════════════════════════
{ inputs, moduleWithSystem, self, ... }: {

  # ── Wrapped zsh package ────────────────────────────────────────────
  flake.wrappers.zsh = moduleWithSystem ({ pkgs-unstable, ... }: { pkgs, ... }:
    let
      getExe = pkgs.lib.getExe;
      eza = "${getExe pkgs.eza} --icons=auto --group-directories-first";
    in {
      imports = [ inputs.wrappers.lib.wrapperModules.zsh ];

      # ── Aliases ──
      zshAliases = {
        some = getExe pkgs-unstable.vim;
        ff = getExe pkgs.fastfetch;
        cat = getExe pkgs.bat;
        # NEW
        ls = eza;
        ll = "${eza} -l --git";
        la = "${eza} -la --git";
        tree = "${eza} --tree";
        grep = "grep --color=auto";
        # NEW: from the old build's terminal.nix
        egrep = "grep -E --color=auto";   # old: egrep (deprecated by GNU grep)
        fgrep = "grep -F --color=auto";   # old: fgrep
        mount = "mount | column -t";
        top = "btop";
        gs = "git fetch; git status";
        nrs = "nh os switch";          # rebuild this host
        nru = "nh os switch --update"; # update inputs, then rebuild
        nclean = "nh clean all --keep 5";
      };

      zshrc.content = ''
        # ── Prompt: powerlevel10k ──
        source ${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme
      '' + builtins.readFile ./p10k.zsh + ''

        # ── History ── CHANGED (decision Q4): atuin only, like the old build
        # (history.size = 0 / save = 0). zsh keeps this session's lines in memory for
        # up-arrow; nothing is written to disk. atuin (Ctrl-R) is the real history.
        unset HISTFILE
        HISTSIZE=1000
        SAVEHIST=0
        setopt HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS

        # ── Completion ── NEW
        fpath=(${pkgs.zsh-completions}/share/zsh/site-functions $fpath)
        autoload -Uz compinit
        mkdir -p "''${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
        compinit -d "''${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump"
        zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'   # case-insensitive
        zstyle ':completion:*' list-colors "''${(s.:.)LS_COLORS}"
        source ${pkgs.zsh-fzf-tab}/share/fzf-tab/fzf-tab.plugin.zsh  # fuzzy completion menu (after compinit)

        # ── Tools ── NEW: direnv (per-project envs), zoxide (`z dir`), atuin (Ctrl-R history search)
        eval "$(${getExe pkgs.direnv} hook zsh)"
        eval "$(${getExe pkgs.zoxide} init zsh)"
        eval "$(${getExe pkgs.atuin} init zsh)"

        # ── Suggestions and highlighting ── NEW (highlighting must be sourced last)
        source ${pkgs.zsh-autosuggestions}/share/zsh-autosuggestions/zsh-autosuggestions.zsh
        source ${pkgs.zsh-syntax-highlighting}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
      '';
    });

  # ── NixOS side: login shell + the tools the hooks call ─────────────
  flake.nixosModules.zsh = moduleWithSystem ({ self', ... }: { lib, pkgs, ... }: {
    programs.zsh.enable = true;
    users.defaultUserShell = self'.packages.zsh;
    # CHANGED 2026-12-07 (foot opened zsh's first-run wizard, no settings): NixOS writes
    # the login shell as /run/current-system/sw/bin/zsh, and programs.zsh puts the PLAIN
    # zsh there. hiPrio makes that path the wrapped zsh (ZDOTDIR = the config above).

    # direnv with nix-direnv (`use flake` in .envrc), backlog "direnv"
    programs.direnv.enable = true;

    # backlog "atuin": shell history search; `atuin login` to sync (optional)
    environment.systemPackages = with pkgs; [
      (lib.hiPrio self'.packages.zsh)
      atuin zoxide eza bat fastfetch fzf
    ];
  });
}
