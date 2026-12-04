# Out-of-band configuration

Nix can't do everything. These are the things that must be done by hand.

## 1Password desktop app

1Password protects certain security-focused settings from external tampering,
so these need to be done manually. Both live in the desktop app under
`Settings -> Developer`. The darwin role doesn't install 1Password or its CLI;
on macOS, install them separately where they're wanted.

### `Integrate with 1Password CLI`

Lets `op` authenticate against the unlocked desktop app (biometric / system
auth) instead of a terminal session token. If `op whoami` succeeds without
running `op signin` first, then this is properly configured.

### Use the SSH agent

Creates the agent socket that `programs.ssh.settings."*".IdentityAgent` points
to: `~/.1password/agent.sock` on Linux,
`~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock` on macOS.
Until it's turned on, the socket doesn't exist and `ssh` falls back to whatever
on-disk keys are in `~/.ssh` without any warning. Check that the socket is
there and serving keys:

```sh
SSH_AUTH_SOCK=~/.1password/agent.sock ssh-add -l
SSH_AUTH_SOCK=~/Library/Group\ Containers/2BUA8C4S2C.com.1password/t/agent.sock ssh-add -l  # macOS
```

## macOS

### Nix and Homebrew

nix-darwin installs neither. Install
[Determinate Nix](https://docs.determinate.systems/) and
[Homebrew](https://brew.sh) before the first `./apply`; the darwin role's casks
are installed through `brew bundle` during activation.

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

Vicinae replaces Raycast and needs no setup beyond the permissions above:
`ctrl+space` toggles it (Spotlight is moved to `ctrl+cmd+space`), and the Kitty,
Kitty Quick Access Terminal, and Vim Pad script commands are installed in
`~/.local/share/vicinae/scripts`.
