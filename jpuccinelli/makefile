# Flake output to build: the hostname on the work Mac; pass HOST=personal on the personal one.
HOST ?= $(shell hostname -s)

switch:
	nix run nix-darwin -- switch --flake .#$(HOST)

update:
	nix flake update
	nix run nix-darwin -- switch --flake .#$(HOST)

clean:
	nix-collect-garbage -d
