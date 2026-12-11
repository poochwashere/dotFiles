{
  description = "Pooch MacOS Configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:LnL7/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    # Pin newer Homebrew than nix-homebrew default (5.0.12); required for casks
    # using generate_completions_from_executable (e.g. copilot-cli) and newer
    # Cask DSL stanzas (e.g. command_wrapper, uninstall_preflight_steps).
    brew-src = {
      url = "github:Homebrew/brew/6.0.15";
      flake = false;
    };
    nix-homebrew = {
      url = "github:zhaofengli-wip/nix-homebrew";
      inputs.brew-src.follows = "brew-src";
    };
  };

  outputs = inputs@{ self, nix-darwin, nixpkgs, home-manager, nix-homebrew, ... }:
    let
      # configName is the flake output name; the nix-rebuild alias switches to it explicitly.
      mkDarwin = { configName, username, hostModule }: nix-darwin.lib.darwinSystem {
        specialArgs = { inherit self username configName; dotfilesPath = self + "/dotfiles"; };
        modules = [
          ./modules/common.nix
          hostModule
          home-manager.darwinModules.home-manager
          nix-homebrew.darwinModules.nix-homebrew
          {
            nix-homebrew = {
              enable = true;
              user = username;
              autoMigrate = true;
            };
          }
        ];
      };
    in {
      # Work Mac: output name is its hostname, so `make switch` finds it
      darwinConfigurations."K3HKWFFXY3" = mkDarwin {
        configName = "K3HKWFFXY3";
        username = "jpuccinelli";
        hostModule = ./hosts/work.nix;
      };

      # Personal Mac: first build with `nix run nix-darwin -- switch --flake .#personal`
      darwinConfigurations."personal" = mkDarwin {
        configName = "personal";
        username = throw "set the personal Mac's username in flake.nix";  # TODO: output of `whoami`
        hostModule = ./hosts/personal.nix;
      };
    };
}
