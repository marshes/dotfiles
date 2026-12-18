{ pkgs, self, config, flakeTarget, ... }:

{
  # General Config
  # --------------
  system.primaryUser = "matmarsh";
  nix.settings.experimental-features = "nix-command flakes";        # Necessary for using flakes on this system.
  nixpkgs.hostPlatform = "aarch64-darwin";      # The platform the configuration will be used on.
  system.configurationRevision = self.rev or self.dirtyRev or null;     # Set Git commit hash for darwin-version.
  system.stateVersion = 6;     # Used for backwards compatibility, please read the changelog before changing.   # $ darwin-rebuild changelog

  # Security
  # --------
  security.pam.services.sudo_local.touchIdAuth = true;   # Enable Touch ID for sudo

  # System Packages
  # https://search.nixos.org/packages?channel=unstable
  # ---------------
  environment.systemPackages = with pkgs; [
     bat # replaces cat with prettier styling
     fzf # fuzzy search
     jq # to search json files through commandline
     micro # easier to use nano
     fastfetch # system info (replaced neofetch, which was removed from nixpkgs as unmaintained)
     ripgrep
     wget #...wget
     zoxide # to quickly jump to directories -replaces cd
    ];

  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = true;
      upgrade = true;
      # "uninstall": every rebuild removes any brew package/cask not declared below (but, unlike
      # "zap", LEAVES their config/data files — so ad-hoc trials can be reinstalled later with
      # settings intact). Because `mas` is installed, this ALSO removes any Mac App Store app not
      # in masApps (that's why Xcode/Gifski are declared in work-laptop.nix). Workflow: install
      # ad hoc for one-offs; if you keep using it, add it here, else the next rebuild removes it.
      cleanup = "uninstall";
      # No extraFlags needed: nix-darwin (since PR #1789, Jun 2026) passes `--force-cleanup` itself
      # for "uninstall"/"zap". Homebrew 7 rejects the old `--cleanup` flag outright, so a flake.lock
      # pinned before that PR breaks the rebuild no matter what extraFlags says.
      # https://github.com/nix-darwin/nix-darwin/issues/1787
    };

    brews = [
      "antidote"
      "FelixKratz/formulae/borders"
      "chezmoi" # <-- dot file manager
      "eza" # ls replacement, works well with additional aliases
      "gawk" # <-- needed for antidote zsh plugin manager
      "gh" # <-- github auth helper
      "mas"
    ];

    # TO TRY LATER (noted 2026-12-18; nothing installed yet):
    #   "dockdoor"  - window peeking / switcher (https://dockdoor.net), to replace alt-tab
    #   "kiwidesk"  - tiling window manager (https://kiwidesk.kiwicanopy.com)
    #   tatami      - tiling; not in Homebrew. Two macOS projects use the name:
    #                 github.com/gakonst/tatami (Zig tiling WM) and github.com/PangMo5/Tatami (BSP workspaces)
    casks = [
     "nikitabobko/tap/aerospace" #trying out hyprspace
     "MateoCerquetella/barik-enhanced/barik-enhanced" # active fork of abandoned mocki-toki/barik; keeps aerospace + original config schema
     "bluesnooze"
     "clop" # <-- macos image clipboard compression
     "cmux" # Ghostty-based terminal with vertical tabs for AI coding agents (shared; from manaflow-ai/cmux tap)
     "font-meslo-lg-nerd-font" # nerd glyphs for p10k prompt + `eza --icons` (Ghostty/cmux have a built-in fallback, but this covers every terminal)
     "ghostty"
     "hammerspoon"
     "imageoptim"
     "mac-mouse-fix@2" # @2 to keep it to version 2.2.5 which is free
     "notunes"
     "obsidian"
     "pearcleaner"
     "raycast"
     "rectangle"
     "rocket"
     "shortcat"
     "shottr"
     "snapzy" # screenshots + recording + annotation; trialling as a possible shottr replacement
     "spotify"
     "sublime-text"
     "thaw-app/tap/thaw@2" # menu bar manager (Ice fork, replaced jordanbaird-ice@beta). Thaw 3 (plain "thaw" cask) needs macOS 27; switch to "thaw" once every Mac is on 27
     "zen"
    ];

    # Homebrew 6+ refuses to load packages from untrusted third-party taps, and every cleanup
    # (`--force-cleanup`) RESETS Homebrew's trust store to whatever this Brewfile declares, so a
    # manual `brew trust` gets wiped on the next rebuild. Declare trust here instead. (Fully
    # qualified brews/casks like "nikitabobko/tap/aerospace" are trusted by default; unqualified
    # ones like "cmux" can only get trust from their tap.)
    taps = [
      { name = "FelixKratz/formulae"; trusted = true; }
      { name = "MateoCerquetella/barik-enhanced"; trusted = true; } # barik-enhanced fork (replaced mocki-toki/formulae, which only provided the now-abandoned barik + emitted a deprecation warning)
      { name = "manaflow-ai/cmux"; trusted = true; } # tap for cmux (shared)
      { name = "nikitabobko/tap"; trusted = true; } # tap for aerospace
      { name = "thaw-app/tap"; trusted = true; } # tap for thaw@2 (Thaw 2.x for macOS 26)
    ];

    masApps = {
     Amphetamine = 937984704;
    };

  };

  programs.zsh = {
    enable = true;
    promptInit = ''
    if [[ "$TERM_PROGRAM" == "vscode" || "$TERM_PROGRAM" == "claude" || "$TERM_PROGRAM" == "kiro" ]]; then
      # skips all custom prompts
    else
      # this act as your ~/.zshrc but for all users (/etc/zshrc)

      # Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
      # Initialization code that may require console input (password prompts, [y/n]
      # confirmations, etc.) must go above this block; everything else may go below.
      # double single quotes to escape the dollar char

      eval "$(/opt/homebrew/bin/brew shellenv)"

      if [[ -r "''${XDG_CACHE_HOME:-''$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
          source "''${XDG_CACHE_HOME:-''$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
      fi

      # Lazy-load antidote and generate the static load file only when needed
      zsh_plugins=$HOME/.zsh_plugins
      if [[ ! ''${zsh_plugins}.zsh -nt ''${zsh_plugins}.txt ]]; then
        (
          source /opt/homebrew/opt/antidote/share/antidote/antidote.zsh
          antidote bundle <''${zsh_plugins}.txt >''${zsh_plugins}.zsh
        )
      fi

      # source plugins established by antidote's zsh_plugins.txt file
      source ''${zsh_plugins}.zsh

      # remove duplicates from up arrow autocomplete history
      setopt HIST_FIND_NO_DUPS

      # zsh settings
      # ZSH_AUTOSUGGEST_STRATEGY=(history completion)
      # ZSH_AUTOSUGGESTION_HISTORY_IGNORE="man *"

      #p10k config
      [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

      # Zoxide
      eval "$(${pkgs.zoxide}/bin/zoxide init zsh)"

      # setup micro as default editor
      export EDITOR="micro"

    # custom command
      mkdircd() { mkdir -p "$1" && cd "$1"; }

    # alias for mkdircd
      alias mkcd=mkdircd
      alias mkz=mkdircd

    # Aliases
    # flakeTarget is the darwinConfigurations name, passed in by flake.nix's specialArgs, so
    # every build hard-wires its own target. Don't derive it from the hostname: Amazon device
    # management renamed the work Mac to its Wi-Fi MAC address (2026-12-18), and that broke a
    # `#$(scutil --get LocalHostName)` alias.
      alias rebuild='sudo darwin-rebuild switch --flake ~/.config/nix-darwin#${flakeTarget}'
      alias cd=z
      alias cat=bat
      alias sublime=subl
      alias cz=chezmoi

    # Eza ls aliases
      alias eza='eza --icons --group-directories-first'
      alias ls='eza'
      alias ll='eza -lh'
      alias la='eza -lah'
      alias tree='eza --tree --level=2'
      alias lt='eza -lh -s modified -r'

    # end vscode block 
    fi

    # backwards word delete, option backspace
    bindkey '^[[3;3~' kill-word

    # mapping fn+backspace to delete word in front of cursor
    bindkey "^[[3~" delete-char
    '';
  };

  # System defaults
  system.defaults = {
    dock = {
      autohide = true;
      autohide-delay = 0.0;
      orientation = "bottom";
      showAppExposeGestureEnabled = true;
      show-recents = false;
      wvous-tl-corner = 4;  # hot corner top left = desktop
      wvous-tr-corner = 4;  # hot corner top right = desktop
      wvous-bl-corner = 3;  # hot corner bottom left = application window
      wvous-br-corner = 2;  # hot corner bottom right = mission control
     # static-only = true;
     # tilesize = 32;
    };

    finder = {
      ShowPathbar = true;
      FXEnableExtensionChangeWarning = false;
      FXPreferredViewStyle = "Nlsv";
      FXRemoveOldTrashItems = true; # remove items in trash after 30 days
      ShowStatusBar = true;
    };

    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark"; # To set to light mode, set this to null and you’ll need to manually run defaults delete -g AppleInterfaceStyle. This option requires logging out and logging back in to apply.
      "com.apple.trackpad.forceClick" = false;
      "com.apple.trackpad.scaling" = 1.4;
    };
    trackpad = {
      #ActuationStrength = 0; # <--- this setting seems to be gone in newer macos versions
      Clicking = true;
      FirstClickThreshold = 0;
      ForceSuppressed = true;
      TrackpadThreeFingerTapGesture = 0;
    };
    WindowManager = {
      EnableStandardClickToShowDesktop = false;
    };
  };
}
