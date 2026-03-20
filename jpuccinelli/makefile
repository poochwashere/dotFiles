HOSTNAME := $(shell hostname -s)

switch:
	nix run nix-darwin -- switch --flake .#$(HOSTNAME)

update:
	nix flake update
	nix run nix-darwin -- switch --flake .#$(HOSTNAME)

clean:
	nix-collect-garbage -d
	