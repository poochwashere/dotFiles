{ pkgs, dotfilesPath, ... }: {


  # Primary user (required by recent nix-darwin for user-specific settings)
  system.primaryUser = "jpuccinelli";

  # Required by Home Manager to resolve home.username / home.homeDirectory
  users.users.jpuccinelli = {
    name = "jpuccinelli";
    home = "/Users/jpuccinelli";
  };
  nix.enable = false;
  nixpkgs.config.allowUnfree = true;

  # 1. Nix-Managed CLI Tools
  environment.systemPackages = with pkgs; [
    # Core & Shell
    git direnv ripgrep zsh fd htop jq yq wget tree nmap fzf just pure-prompt htop dig curl openssh vim
    # Python / Node / Tools
    uv poetry pyenv nil nixpkgs-fmt
    # Kubernetes & Cloud (Pure Nix)
    kubectl argocd argo-workflows stern kubernetes-helm kubectx krew terraform
    # kubectl plugins (nixpkgs)
    kubecolor kubectl-tree kubectl-images kubeconform popeye
  ];

  # 2. Homebrew (For GUI Apps)
  # NOTE: Run `xcode-select --install` before first build (required by Homebrew)
  homebrew = {
    enable = true;
    onActivation.cleanup = "zap"; # Removes anything not in this list
    taps = [ "Azure/kubelogin" ];
    # Use full formula path so brew bundle installs Azure's kubelogin (AKS credential helper)
    # gh = formula (GitHub CLI); copilot-cli = cask — do not put gh under casks
    brews = [ "azure-cli" "node" "openssl" "kube-ps1" "Azure/kubelogin/kubelogin" "gh" "go" "calicoctl" ];
    casks = [
      "google-chrome"
      "brave-browser"
      "google-drive"
      "docker-desktop"
      "visual-studio-code"
      "cursor"
      "iterm2"
      "expressvpn"
      "miniconda"
      "slack"
      "rectangle"
      "bitwarden"
      "copilot-cli"
      "claude-code"
      "vlc"
      # Quicklook Plugins
      "suspicious-package" "apparency" "quicklookase" "quicklook-video"
    ];
  };

  # 3. Fonts (Required for Pure prompt icons)
  fonts.packages = [ pkgs.nerd-fonts.meslo-lg ];

  # 4. macOS System Preferences
  system.startup.chime = false;


  system.defaults.NSGlobalDomain = {
    AppleInterfaceStyle = "Dark";
    AppleShowAllFiles = true;
    # Two-finger swipe: left = back, right = forward (requires natural scroll direction)
    AppleEnableMouseSwipeNavigateWithScrolls = true;
    AppleEnableSwipeNavigateWithScrolls = true;
    AppleShowAllExtensions = true;
    "com.apple.trackpad.enableSecondaryClick" = true;
    "com.apple.trackpad.trackpadCornerClickBehavior" = 1;
    # true = natural scroll + horizontal swipe: left=back, right=forward; false = traditional scroll + right=back, left=forward
    "com.apple.swipescrolldirection" = true;
  };

  system.defaults.trackpad = {
    TrackpadRightClick = true;
    TrackpadThreeFingerDrag = true;
    TrackpadThreeFingerHorizSwipeGesture = 0;
    TrackpadFourFingerHorizSwipeGesture = 2;
  };

  # kubectl plugins not in nixpkgs — install via krew at build time (flame has no darwin/arm64)
  system.activationScripts.krewPlugins.text = ''
    sudo -u jpuccinelli /run/current-system/sw/bin/krew install ai deprecations 2>/dev/null || true
  '';

  # kubectl plugin symlinks (Nix installs some plugins under different names)
  system.activationScripts.kubectlPlugins.text = ''
    ln -sf /run/current-system/sw/bin/kubectx     /run/current-system/sw/bin/kubectl-ctx    2>/dev/null || true
    ln -sf /run/current-system/sw/bin/kubens       /run/current-system/sw/bin/kubectl-ns     2>/dev/null || true
    ln -sf /run/current-system/sw/bin/kubectl-tree /run/current-system/sw/bin/kubectl-tree   2>/dev/null || true
    ln -sf /run/current-system/sw/bin/popeye       /run/current-system/sw/bin/kubectl-popeye 2>/dev/null || true
  '';

  # Three-finger drag requires both trackpad domains on modern macOS
  system.activationScripts.threeFingerDrag.text = ''
    /usr/bin/defaults write com.apple.AppleMultitouchTrackpad TrackpadThreeFingerDrag -bool true
    /usr/bin/defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad TrackpadThreeFingerDrag -bool true
    /usr/bin/defaults write com.apple.AppleMultitouchTrackpad Dragging -bool false
    /usr/bin/defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Dragging -bool false
  '';

  # Enable macOS locate: load daemon (weekly Sat 03:15) and build DB at rebuild
  system.activationScripts.locate.text = ''
    launchctl load -w /System/Library/LaunchDaemons/com.apple.locate.plist 2>/dev/null || true
    /usr/libexec/locate.updatedb
  '';

  # iTerm2: copy on selection (select text → auto-copied to clipboard)
  system.activationScripts.iterm2CopyOnSelect.text = ''
    sudo -u jpuccinelli /usr/bin/defaults write com.googlecode.iterm2 CopySelection -bool true
  '';

  # iTerm2: disable bell noise/notifications
  system.activationScripts.iterm2DisableBell.text = ''
    sudo -u jpuccinelli /usr/bin/defaults write com.googlecode.iterm2 SilenceBell -bool true
  '';

  system.defaults.LaunchServices.LSQuarantine = false;

  system.defaults.controlcenter = {
    Bluetooth = true;
    Display = true;
  };

  system.defaults.finder = {
    FXPreferredViewStyle = "clmv";
    ShowPathbar = true;
    ShowStatusBar = true;
    FXDefaultSearchScope = "SCcf";
    _FXSortFoldersFirst = true;
    FXEnableExtensionChangeWarning = false;
  };

  system.defaults.screencapture = {
    location = "~/Desktop";
    type = "png";
    disable-shadow = true;
    target = "clipboard";  # Auto-copy screenshots to clipboard instead of saving to file
  };

  system.defaults.menuExtraClock = {
    ShowSeconds = true;
    Show24Hour = true;
    ShowDate = 1;
  };

  # Touch ID for sudo
  security.pam.services.sudo_local = {
    enable = true;
    touchIdAuth = true;
    reattach = true;
  };

  # firewall set to block and stealth mode
  networking.applicationFirewall = {
    enableStealthMode = true;
    blockAllIncoming = true;
  };

  system.defaults.dock = {
    appswitcher-all-displays = true;
    autohide = true;
    autohide-delay = 0.24;
    autohide-time-modifier = 0.8;
    dashboard-in-overlay = true;
    expose-group-apps = false;
    enable-spring-load-actions-on-all-items = true;
    #lock on the top left hot corner
    wvous-tl-corner = 13;
    persistent-apps = [
      { app = "/System/Applications/System Settings.app"; }
      { app = "/Applications/Google Chrome.app"; }
      { app = "/Applications/Brave Browser.app"; }
      { app = "/Applications/Visual Studio Code.app"; }
      { app = "/Applications/Cursor.app"; }
      { app = "/Applications/Slack.app"; }
      { app = "/System/Applications/Music.app"; }
      { app = "/System/Applications/Podcasts.app"; }
      { app = "/Applications/iTerm 2.app"; }
    ];
  };

  # 5. Shell & Aesthetics (dotfile .zshrc is the single source; Nix only enables zsh)
  programs.zsh.enable = true;

  # 6. Dotfiles via Home Manager (zsh, VS Code, Cursor, Terminal)
  home-manager.useGlobalPkgs = true;
  home-manager.backupFileExtension = "bak";
  home-manager.users.jpuccinelli = { pkgs, lib, ... }: {
    home.username = "jpuccinelli";
    home.homeDirectory = "/Users/jpuccinelli";
    home.stateVersion = "24.11";

    # Export ZSH to nix store path (Home Manager omits this; required for oh-my-zsh)
    home.sessionVariables.ZSH = "${pkgs.oh-my-zsh}/share/oh-my-zsh";

    programs.git = {
      enable = true;
      settings.core.sshCommand = "/usr/bin/ssh";
      settings.push.autoSetupRemote = true;
    };

    # zsh + oh-my-zsh (HM generates ~/.zshrc)
    programs.zsh = {
      enable = true;
      history = {
        extended = true;  # Save timestamps in history file (: timestamp:0;command)
        size = 50000;
        save = 50000;
        share = true;     # Share history between sessions
        ignoreDups = true;
      };
      oh-my-zsh = {
        enable = true;
        plugins = [ "git" ];
        theme = "";
      };
      initContent = ''
        # Show timestamps when running `history` command (oh-my-zsh)
        HIST_STAMPS="yyyy-mm-dd"

        # --- Pure prompt (Nix-installed, must be first) ---
        if type prompt_pure_setup &>/dev/null; then
          prompt pure
        fi

        # --- Kube-ps1 (load after Pure so we can append to its PROMPT line) ---
        for _kube_ps1 in /opt/homebrew/share/kube-ps1.sh /usr/local/share/kube-ps1.sh; do
          if [[ -f "$_kube_ps1" ]]; then
            source "$_kube_ps1"
            # Produces:
            # ~/path master* ⇣
            # [14:32:05] (⎈|cluster:namespace):conda_env ❯
            # ▌  ← cursor here
            PROMPT='%F{242}[%D{%H:%M:%S}]%f $(kube_ps1):''${CONDA_DEFAULT_ENV:-base} '$PROMPT$'\n'
            break
          fi
        done
        unset _kube_ps1

        # --- Direnv ---
        eval "$(direnv hook zsh)"

        # --- SSH (system ssh-add stores passphrase in macOS Keychain) ---
        /usr/bin/ssh-add --apple-use-keychain ~/.ssh/id_rsa 2>/dev/null

        # --- iTerm2 shell integration ---
        [[ -f "$HOME/.iterm2_shell_integration.zsh" ]] && source "$HOME/.iterm2_shell_integration.zsh"

        # --- FZF ---
        [[ -f ~/.fzf.zsh ]] && source ~/.fzf.zsh

        # --- Word jump (Option+Left/Right): stop Option from printing chars; use Esc+b / Esc+f ---
        # iTerm2: Preferences → Profiles → Keys → Left/Right Option = "Esc+"; add: Option+Left → Send "b", Option+Right → Send "f"
        bindkey "^[b" backward-word
        bindkey "^[f" forward-word
        bindkey "^[[1;3D" backward-word  # Option+Left (xterm-style)
        bindkey "^[[1;3C" forward-word   # Option+Right

        # --- Aliases ---
        alias k="kubecolor"       # colorized kubectl output
        alias kubectl="kubecolor" # make direct kubectl calls colorized too
        alias kk="krew"
        alias kctx="kubectx"
        alias kns="kubens"
        alias nix-rebuild="sudo darwin-rebuild switch --flake ~/workspace/code/per_pub/dotFiles/jpuccinelli"
        alias nix-rollback="sudo darwin-rebuild switch --rollback"
        # Homebrew cask `copilot-cli` installs the binary as `copilot` (not copilot-cli)
        alias copilot-cli="copilot"

        # --- Kubectl completion ---
        source <(kubectl completion zsh 2>/dev/null) || true
        export KUBE_EDITOR="vim"

        # --- Paths ---
        export PATH="/usr/local/opt/libpq/bin:$PATH"
        export PATH="''${KREW_ROOT:-$HOME/.krew}/bin:$PATH"
        export PATH="$HOME/go/bin:$PATH"
        export PATH="$HOME/.cargo/bin:$PATH"
        export PATH="/Applications/Cursor.app/Contents/Resources/app/bin:$PATH"
        export PATH="$HOME/.local/bin:$PATH"

        # --- Conda (disable its own prompt modification; we show env ourselves) ---
        export CONDA_CHANGEPS1=false
        if [[ -f "/opt/homebrew/Caskroom/miniconda/base/etc/profile.d/conda.sh" ]]; then
          . "/opt/homebrew/Caskroom/miniconda/base/etc/profile.d/conda.sh"
        else
          __conda_setup="$('/opt/homebrew/Caskroom/miniconda/base/bin/conda' 'shell.zsh' 'hook' 2>/dev/null)"
          [[ $? -eq 0 ]] && eval "$__conda_setup" || export PATH="/opt/homebrew/Caskroom/miniconda/base/bin:$PATH"
          unset __conda_setup
        fi
        export PATH="/opt/homebrew/Caskroom/miniconda/base/bin:$PATH"

        # --- Docker Desktop completions ---
        if [[ -d "$HOME/.docker/completions" ]]; then
          fpath=("$HOME/.docker/completions" $fpath)
          autoload -Uz compinit && compinit
        fi

        # --- NVM ---
        export NVM_DIR="$HOME/.nvm"
        [[ -s "/opt/homebrew/opt/nvm/nvm.sh" ]] && . "/opt/homebrew/opt/nvm/nvm.sh"
        [[ -s "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm" ]] && . "/opt/homebrew/opt/nvm/etc/bash_completion.d/nvm"

        # --- Functions ---
        function get-app-permissions {
          if (( $# == 1 )); then
            for env in dev stg prod; do
              principalId=$(az identity show --name ''${env}-$1-workload-identity -g ''${env}-mfcloud-internal-rg 2>/dev/null | jq -r .principalId)
              echo "*---  ''${env}     ---*"
              echo "''${env}-$1-workload-identity Principal ID:" $principalId
              az role assignment list --all --assignee $principalId 2>/dev/null | jq ".[] | {name: .roleDefinitionName, scope: .scope}"
            done
          fi
        }

        conda_activate() {
          PYENV_VERSION=""
          conda activate "$1"
        }
      '';
    };

    home.file = {
      "Library/Preferences/com.apple.Terminal.plist".source = dotfilesPath + "/terminal/com.apple.Terminal.plist";
      "Library/Application Support/Code/User/settings.json".source = dotfilesPath + "/vscode/settings.json";
      "Library/Application Support/Code/User/keybindings.json".source = dotfilesPath + "/vscode/keybindings.json";
      "Library/Application Support/Cursor/User/settings.json".source = dotfilesPath + "/cursor/settings.json";
      "Library/Application Support/Cursor/User/keybindings.json".source = dotfilesPath + "/cursor/keybindings.json";
    };
  };

  nixpkgs.hostPlatform = "aarch64-darwin";
  system.stateVersion = 5;
}
