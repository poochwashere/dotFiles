# Work Mac (Mulligan Funding): corporate tooling layered on modules/common.nix.
{ pkgs, lib, username, ... }: {

  environment.systemPackages = with pkgs; [
    argocd argo-workflows google-cloud-sdk
  ];

  homebrew = {
    taps = [ "Azure/kubelogin" "nvidia/openshell" ];
    # Use full formula path so brew bundle installs Azure's kubelogin (AKS credential helper)
    brews = [ "azure-cli" "Azure/kubelogin/kubelogin" "calicoctl" "linkerd"
      # egctl = Envoy Gateway CLI
      "k8sgpt" "egctl"
      # OpenShell gateway used by NemoClaw (brew service homebrew.mxcl.openshell, listens on :8080)
      { name = "nvidia/openshell/openshell"; start_service = true; }
    ];
    casks = [
      "google-drive"
      "slack"
      "copilot-cli"
      "microsoft-azure-storage-explorer"
    ];
  };

  # Tap + trust before `brew bundle` (see the note in modules/common.nix)
  system.activationScripts.homebrew.text = lib.mkOrder 750 ''
    if [ -x /opt/homebrew/bin/brew ]; then
      sudo --user=${username} --set-home /opt/homebrew/bin/brew tap Azure/kubelogin >/dev/null 2>&1 || true
      sudo --user=${username} --set-home /opt/homebrew/bin/brew tap nvidia/openshell >/dev/null 2>&1 || true
      sudo --user=${username} --set-home /opt/homebrew/bin/brew trust --tap azure/kubelogin >/dev/null 2>&1 || true
      sudo --user=${username} --set-home /opt/homebrew/bin/brew trust --formula nvidia/openshell/openshell >/dev/null 2>&1 || true
    fi
  '';

  system.defaults.dock.persistent-apps = [
    { app = "/System/Applications/System Settings.app"; }
    { app = "/Applications/Google Chrome.app"; }
    { app = "/Applications/Firefox.app"; }
    { app = "/Applications/Visual Studio Code.app"; }
    { app = "/Applications/Slack.app"; }
    { app = "/System/Applications/Music.app"; }
    { app = "/System/Applications/Podcasts.app"; }
    { app = "/Applications/iTerm.app"; }  # the iterm2 cask installs iTerm.app
  ];

  home-manager.users.${username} = {
    programs.git.settings.user.email = "jpuccinelli@mulliganfunding.com";

    # Restarts the Squirt NemoClaw gateway when it drops (script lives in the squirt repo)
    launchd.agents.squirt-gateway-autoheal = {
      enable = true;
      config = {
        Label = "com.mulliganfunding.squirt-gateway-autoheal";
        ProgramArguments = [ "/bin/bash" "/Users/${username}/workspace/code/squirt/nemo_scripts/squirt-gateway-autoheal.sh" ];
        StartInterval = 120;
        RunAtLoad = true;
        StandardOutPath = "/Users/${username}/.local/state/nemoclaw/squirt-autoheal/launchd.out";
        StandardErrorPath = "/Users/${username}/.local/state/nemoclaw/squirt-autoheal/launchd.err";
        ProcessType = "Background";
      };
    };

    # Appended after the shared zsh init in common.nix
    programs.zsh.initContent = ''
      # Homebrew cask `copilot-cli` installs the binary as `copilot` (not copilot-cli)
      alias copilot-cli="copilot"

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
    '';
  };
}
