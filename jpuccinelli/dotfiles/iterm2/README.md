# iTerm2

- **iTerm2-State.itermexport** – Full profile/state export. Import in iTerm2: **Preferences → General → Preferences → Load preferences from a custom folder**, or drag the file onto iTerm2.
- The app also writes **~/Library/Preferences/com.googlecode.iterm2.plist**; that file is managed by iTerm2 at runtime. This folder is for the export backup and Nix-deployed import.

## Option+Arrow word jump (fix “prints characters instead of moving”)

1. **Preferences → Profiles → select your profile → Keys**
2. **Left Option Key** and **Right Option Key** → set to **Esc+** (so Option doesn’t type symbols like ∂).
3. **Key Mappings** → **+** to add:
   - **Option+Left Arrow** → Action: **Send Escape Sequence** → type **b** → OK
   - **Option+Right Arrow** → Action: **Send Escape Sequence** → type **f** → OK

Restart iTerm2 or open a new tab; Option+Left/Right should move by word in zsh.
