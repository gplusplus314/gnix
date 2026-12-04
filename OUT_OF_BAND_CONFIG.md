# Out-of-band configuration

Nix can't do everything. These are the things that must be done by hand.

## 1Password desktop app

1Password protects certain security-focused settings from external tampering.
Both settings below live in the desktop app under `Settings -> Developer`. The
NixOS role installs 1Password and its CLI. The darwin role doesn't, so on macOS
install them separately where they're wanted.

### `Integrate with 1Password CLI`

Lets `op` authenticate against the unlocked desktop app with biometric or
system auth, instead of a terminal session token. If `op whoami` succeeds
without running `op signin` first, then this is properly configured.

### Use the SSH agent

Creates the agent socket that `programs.ssh.settings."*".IdentityAgent` points
to: `~/.1password/agent.sock` on Linux,
`~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock` on macOS.
Until it's turned on, the socket doesn't exist and `ssh` falls back to whatever
on-disk keys are in `~/.ssh` without any warning. Check that the socket is
there and serving keys:

```sh
SSH_AUTH_SOCK=~/.1password/agent.sock ssh-add -l  # Linux
SSH_AUTH_SOCK=~/Library/Group\ Containers/2BUA8C4S2C.com.1password/t/agent.sock ssh-add -l  # macOS
```

## macOS

### Before the first `nix run`

Install [Homebrew](https://brew.sh). nix-darwin doesn't install it, and the
darwin role's casks are installed through `brew bundle` during activation.

`scripts/install` installs [Determinate Nix](https://docs.determinate.systems/)
if it's missing. nix-darwin doesn't manage Nix itself.

### After the first `nix run`

Log out and back in so the keyboard and shortcut settings take effect.

### Privacy & Security

Under `System Settings -> Privacy & Security`:

- `Accessibility`: dwmac and JankyBorders (`borders`).
- `Accessibility` and `Input Monitoring`: Karabiner-Elements
  (`karabiner_grabber` / Karabiner-Core-Service). Also approve its driver
  extension under `General -> Login Items & Extensions -> Driver Extensions`.
- `Accessibility`: Vicinae, for pasting, snippet expansion, and window
  switching. `Full Disk Access` (optional) lets its file search cover the whole
  disk. Vicinae's first-run onboarding window asks for both.

### Vicinae

Vicinae replaces Raycast and needs no setup beyond the permissions above.
`ctrl+space` toggles it, and Spotlight moves to `ctrl+cmd+space`. The Kitty and
Vim Pad script commands are installed in `~/.local/share/vicinae/scripts`.
