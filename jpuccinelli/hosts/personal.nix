# Personal Mac: modules/common.nix with no corporate tooling.
{ username, ... }: {

  system.defaults.dock.persistent-apps = [
    { app = "/System/Applications/System Settings.app"; }
    { app = "/Applications/Google Chrome.app"; }
    { app = "/Applications/Firefox.app"; }
    { app = "/Applications/Visual Studio Code.app"; }
    { app = "/System/Applications/Music.app"; }
    { app = "/System/Applications/Podcasts.app"; }
    { app = "/Applications/iTerm.app"; }  # the iterm2 cask installs iTerm.app
  ];

  home-manager.users.${username} = {
    programs.git.settings.user.email = "lamemail@gmail.com";
  };
}
