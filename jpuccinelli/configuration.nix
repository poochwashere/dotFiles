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
    # Rust (toolchains live in ~/.rustup; cargo-installed bins in ~/.cargo/bin)
    rustup
    # Kubernetes & Cloud (Pure Nix)
    kubectl argocd argo-workflows stern kubernetes-helm kubectx krew terraform google-cloud-sdk
    # kubectl plugins (nixpkgs)
    kubecolor kubectl-tree kubectl-images kubeconform popeye
    # Expose kubectx / kubens / popeye as kubectl plugins: `kubectl ctx`, `kubectl ns`, `kubectl popeye`
    (runCommand "kubectl-plugin-aliases" { } ''
      mkdir -p $out/bin
      ln -s ${kubectx}/bin/kubectx $out/bin/kubectl-ctx
      ln -s ${kubectx}/bin/kubens  $out/bin/kubectl-ns
      ln -s ${popeye}/bin/popeye   $out/bin/kubectl-popeye
    '')
  ];

  # 2. Homebrew (For GUI Apps)
  # NOTE: Run `xcode-select --install` before first build (required by Homebrew)
  homebrew = {
    enable = true;
    onActivation.cleanup = "zap"; # Removes anything not in this list
    taps = [ "Azure/kubelogin" "derailed/k9s" "nvidia/openshell" ];
    # Use full formula path so brew bundle installs Azure's kubelogin (AKS credential helper)
    # gh = formula (GitHub CLI); copilot-cli = cask — do not put gh under casks
    brews = [ "azure-cli" "node" "openssl" "kube-ps1" "Azure/kubelogin/kubelogin" "gh" "go" "calicoctl" "opentofu" "linkerd"
      # k8sgpt backs the local MCP server (LaunchAgent local.k8sgpt.mcp); egctl = Envoy Gateway CLI
      "k8sgpt" "egctl" "derailed/k9s/k9s"
      # OpenShell gateway used by NemoClaw (brew service homebrew.mxcl.openshell, listens on :8080)
      { name = "nvidia/openshell/openshell"; start_service = true; }
    ];
    casks = [
      "google-chrome"
      "firefox"
      "google-drive"
      "docker-desktop"
      "visual-studio-code"
      "iterm2"
      "expressvpn"
      "miniconda"
      "slack"
      "rectangle"
      "bitwarden"
      "copilot-cli"
      "claude-code"
      "claude"
      "microsoft-azure-storage-explorer"
      # Ollama.app's own server (127.0.0.1:11434) backs Squirt's memory_search embeddings
      # (nomic-embed-text via host.docker.internal). Never also run `ollama serve`.
      "ollama-app"
      "qflipper"
      "vlc"
      # Quicklook Plugins
      "suspicious-package" "apparency" "quicklookase" "quicklook-video" "qlvideo"
    ];
  };

  # Homebrew 6 refuses formulae from untrusted third-party taps; trust ours before `brew bundle`.
  # extraActivation is one of the hook names nix-darwin actually runs (custom names are ignored).
  system.activationScripts.extraActivation.text = ''
    if [ -x /opt/homebrew/bin/brew ]; then
      sudo --user=jpuccinelli --set-home /opt/homebrew/bin/brew trust --tap azure/kubelogin >/dev/null 2>&1 || true
      sudo --user=jpuccinelli --set-home /opt/homebrew/bin/brew trust --formula derailed/k9s/k9s nvidia/openshell/openshell >/dev/null 2>&1 || true
    fi
  '';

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
    # nix-darwin writes trackpad keys to both the built-in and Bluetooth trackpad domains
    Dragging = false;  # tap-to-drag off (three-finger drag instead)
  };

  # nix-darwin only runs its named hooks (preActivation / extraActivation / postActivation);
  # custom names like system.activationScripts.foo are silently ignored.
  system.activationScripts.postActivation.text = ''
    # kubectl plugins not in nixpkgs — install via krew (flame has no darwin/arm64)
    sudo --user=jpuccinelli --set-home ${pkgs.krew}/bin/krew install ai deprecations cert-manager ktop kubetail neat node-shell resource-capacity view-secret >/dev/null 2>&1 || true

    # macOS locate: enable the weekly updatedb daemon (Sat 03:15); build the DB now only if missing
    launchctl load -w /System/Library/LaunchDaemons/com.apple.locate.plist 2>/dev/null || true
    [ -s /var/db/locate.database ] || /usr/libexec/locate.updatedb
  '';

  # iTerm2: copy on selection (select text → auto-copied to clipboard).
  # Bell silencing is per-profile in iTerm2 ("Silence Bell", already on in the Default profile).
  system.defaults.CustomUserPreferences."com.googlecode.iterm2".CopySelection = true;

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
      { app = "/Applications/Firefox.app"; }
      { app = "/Applications/Visual Studio Code.app"; }
      { app = "/Applications/Slack.app"; }
      { app = "/System/Applications/Music.app"; }
      { app = "/System/Applications/Podcasts.app"; }
      { app = "/Applications/iTerm.app"; }  # the iterm2 cask installs iTerm.app
    ];
  };

  # 5. Shell & Aesthetics (dotfile .zshrc is the single source; Nix only enables zsh)
  programs.zsh.enable = true;

  # 6. Dotfiles via Home Manager (zsh, VS Code, Terminal)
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
      settings.user.name = "Jeff Puccinelli";
      settings.user.email = "jpuccinelli@mulliganfunding.com";
      settings.init.defaultBranch = "main";
      settings.core.sshCommand = "/usr/bin/ssh";
      settings.push.autoSetupRemote = true;
      # Written to ~/.config/git/ignore (git's default excludes file; replaces ~/.gitignore_global)
      ignores = [ ".claude/" ];
    };

    # Restarts the Squirt NemoClaw gateway when it drops (script lives in the squirt repo)
    launchd.agents.squirt-gateway-autoheal = {
      enable = true;
      config = {
        Label = "com.mulliganfunding.squirt-gateway-autoheal";
        ProgramArguments = [ "/bin/bash" "/Users/jpuccinelli/workspace/code/squirt/nemo_scripts/squirt-gateway-autoheal.sh" ];
        StartInterval = 120;
        RunAtLoad = true;
        StandardOutPath = "/Users/jpuccinelli/.local/state/nemoclaw/squirt-autoheal/launchd.out";
        StandardErrorPath = "/Users/jpuccinelli/.local/state/nemoclaw/squirt-autoheal/launchd.err";
        ProcessType = "Background";
      };
    };

    # k8sgpt MCP server on 127.0.0.1:8089 (registered with Claude Code at user scope)
    # PATH must include /opt/homebrew/bin so the kubeconfig exec plugin (kubelogin) resolves
    # --port 18080 moves k8sgpt's own server off its default :8080, which the openshell gateway holds
    launchd.agents.k8sgpt-mcp = {
      enable = true;
      config = {
        Label = "local.k8sgpt.mcp";
        ProgramArguments = [ "/opt/homebrew/bin/k8sgpt" "serve" "--mcp" "--mcp-http" "--mcp-port" "8089" "--port" "18080" ];
        EnvironmentVariables.PATH = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin";
        WorkingDirectory = "/Users/jpuccinelli";
        RunAtLoad = true;
        KeepAlive = true;
        StandardOutPath = "/Users/jpuccinelli/Library/Logs/k8sgpt-mcp-launchagent.log";
        StandardErrorPath = "/Users/jpuccinelli/Library/Logs/k8sgpt-mcp-launchagent.log";
      };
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

        # Claude Code through the local AI gateway (+ OTEL). Plain `claude` goes direct.
        # Falls back to direct if nothing is listening on the gateway port.
        claude-gw() {
          local gw_settings="$HOME/.claude/gateway-settings.json"
          local code=$(curl -s -m 2 -o /dev/null -w '%{http_code}' http://localhost:9086/llm/anthropic)
          if [[ "$code" == 000 ]]; then
            print -u2 "claude-gw: gateway :9086 unreachable, using direct API"
            claude "$@"
          else
            env -u ANTHROPIC_AUTH_TOKEN claude --settings "$gw_settings" "$@"
          fi
        }
      '';
    };

    home.file = {
      "Library/Preferences/com.apple.Terminal.plist".source = dotfilesPath + "/terminal/com.apple.Terminal.plist";
      "Library/Application Support/Code/User/settings.json".source = dotfilesPath + "/vscode/settings.json";
      "Library/Application Support/Code/User/keybindings.json".source = dotfilesPath + "/vscode/keybindings.json";
      # Opt-in gateway env for Claude Code, used by `claude-gw` (kept out of ~/.claude/settings.json)
      ".claude/gateway-settings.json".source = dotfilesPath + "/claude/gateway-settings.json";
      ".vimrc".text = "set mouse=a\n";
    };
  };

  nixpkgs.hostPlatform = "aarch64-darwin";
  system.stateVersion = 5;
}
