# macOS Nix Configuration

Declarative macOS setup using...
* [nix-darwin](https://github.com/LnL7/nix-darwin)
* [Home Manager](https://github.com/nix-community/home-manager)
* [nix-homebrew](https://github.com/zhaofengli-wip/nix-homebrew).

One rebuild sets up CLI tools, GUI apps, system preferences, dock, dotfiles, fonts, and shell.

---

## How it works

```
flake.nix               ← dependency pins (nixpkgs, nix-darwin, home-manager, nix-homebrew)
configuration.nix       ← everything: packages, macOS settings, dotfiles
dotfiles/               ← zsh, VS Code, Cursor, Terminal configs (symlinked by Home Manager)
```

The flake is the entry point. It locks all dependencies to exact commits in `flake.lock` so builds are reproducible.

`configuration.nix` declares the full desired state of the machine. Running `darwin-rebuild switch` makes the system match that declaration.

---

## Fresh Install

### 1. Prerequisites

```bash
# Install Xcode Command Line Tools (required by Homebrew)
xcode-select --install

# Install Nix (multi-user, with flakes enabled)
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
```

### 2. Bootstrap nix-darwin (first time only)

```bash
# From the repo root
nix run nix-darwin -- switch --flake ./nix/jpuccinelli
```

After the first build, the `darwin-rebuild` command is on your PATH and you use that going forward.

### 3. All subsequent rebuilds

```bash
# From repo root
sudo darwin-rebuild switch --flake ./nix/jpuccinelli
```

---

## Day-to-day Care and Feeding

### Apply a config change

Edit `configuration.nix` (or any dotfile in `dotfiles/`), then:

```bash
sudo darwin-rebuild switch --flake ./nix/jpuccinelli
```

Every rebuild is atomic — if something goes wrong, roll back (see below).

---

### Add a CLI tool (Nix-managed)

Find the package name at [search.nixos.org](https://search.nixos.org/packages):

```nix
# configuration.nix → environment.systemPackages
environment.systemPackages = with pkgs; [
  git ripgrep     # existing
  your-new-tool   # add here
];
```

Then rebuild.

---

### Add a GUI app (Homebrew cask)

Find the cask name at [formulae.brew.sh](https://formulae.brew.sh/cask/):

```nix
# configuration.nix → homebrew.casks
casks = [
  "google-chrome"   # existing
  "your-new-app"    # add here
];
```

> `onActivation.cleanup = "zap"` means **anything not in this list gets uninstalled** on the next rebuild. Keep this list complete.

---

### Add a Homebrew formula (CLI via Homebrew)

```nix
# configuration.nix → homebrew.brews
brews = [ "azure-cli" "node" "openssl" "your-new-brew" ];
```

---

### Add an app to the Dock

```nix
# configuration.nix → system.defaults.dock.persistent-apps
persistent-apps = [
  { app = "/Applications/Your App.app"; }         # Homebrew cask
  { app = "/System/Applications/Your App.app"; }  # built-in macOS app
];
```

Use `ls /System/Applications/` and `ls /Applications/` to find the exact path and name.

---

### Update a dotfile (zsh, VS Code, Cursor, Terminal)

Edit the file directly in `dotfiles/`:

| File | Path in repo |
|------|-------------|
| zsh | `nix/jpuccinelli/dotfiles/zsh/.zshrc` |
| VS Code | `nix/jpuccinelli/dotfiles/vscode/settings.json` |
| Cursor | `nix/jpuccinelli/dotfiles/cursor/settings.json` |
| Terminal.app | `nix/jpuccinelli/dotfiles/terminal/com.apple.Terminal.plist` |

Home Manager symlinks these into your home directory. Changes take effect on next shell open (`.zshrc`) or app restart (VS Code, Cursor).

---

## Updating Dependencies

### Update all inputs (nixpkgs, nix-darwin, home-manager)

```bash
cd nix/jpuccinelli
nix flake update          # rewrites flake.lock with latest commits
sudo darwin-rebuild switch --flake .
```

### Update a single input

```bash
nix flake update nixpkgs
nix flake update home-manager
```

### Check what will change before updating

```bash
nix flake update --dry-run
```

---

## Rollbacks

Every `darwin-rebuild switch` creates a new system **generation**. You can instantly roll back to any previous one.

### Roll back to previous generation

```bash
sudo darwin-rebuild switch --rollback
```

### List all generations

```bash
sudo nix-env --list-generations --profile /nix/var/nix/profiles/system
```

### Switch to a specific generation

```bash
sudo nix-env --switch-generation 5 --profile /nix/var/nix/profiles/system
sudo /nix/var/nix/profiles/system/activate
```

### Roll back Home Manager separately

```bash
home-manager generations          # list
home-manager switch --rollback    # roll back
```

---

## Garbage Collection

Old generations and unused packages accumulate in the Nix store. Clean up periodically:

```bash
# Remove all old generations and unused store paths
nix-collect-garbage -d

# Or via the makefile
cd nix/jpuccinelli && make clean
```

> After garbage collection you can no longer roll back to deleted generations. Run it when you're confident the current generation is stable.

---

## Makefile Shortcuts

From `nix/jpuccinelli/`:

```bash
make switch   # rebuild (uses hostname to select the right flake output)
make update   # update all flake inputs and rebuild
make clean    # garbage collect old generations
```

---

## Repo Layout

```
nix/jpuccinelli/
  flake.nix           ← inputs and output definitions
  flake.lock          ← pinned dependency versions (commit this)
  configuration.nix   ← full system declaration
  makefile            ← shortcuts
  dotfiles/
    zsh/.zshrc
    vscode/settings.json
    vscode/keybindings.json
    cursor/settings.json
    cursor/keybindings.json
    terminal/com.apple.Terminal.plist
    iterm2/iTerm2-State.itermexport  ← import manually in iTerm2
```

---

## Reference

| Resource | URL |
|----------|-----|
| nix-darwin options | https://mynixos.com/nix-darwin/options |
| Home Manager options | https://mynixos.com/home-manager/options |
| Nixpkgs search | https://search.nixos.org/packages |
| Homebrew casks | https://formulae.brew.sh/cask/ |
| nix-darwin GitHub | https://github.com/LnL7/nix-darwin |
