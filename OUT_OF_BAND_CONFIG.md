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

Install full Xcode and open it to finish its first-launch setup. If you use the
standard install path, select it with
`sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer`.

### After the first `nix run`

Log out and back in so the keyboard and shortcut settings take effect.

The Darwin desktop role builds `gspace` from
`~/src/github.com/gplusplus314/gspace` and adds its `build` directory to
`PATH`. To rebuild after editing the checkout, run `swiftly install` and
`./build-gspace.sh` from its root. Then quit `gspace` and reopen
`build/gspace.app` to load the new build.

If you apply gnix without a desktop session, open
`~/src/github.com/gplusplus314/gspace/build/gspace.app` after you sign in.
`gspace` registers that app for login when `start-at-login = true`.

### Privacy & Security

Under `System Settings -> Privacy & Security`:

- Grant Accessibility access to `gspace` and JankyBorders (`borders`).
- `Accessibility` and `Input Monitoring`: Karabiner-Elements
  (`karabiner_grabber` / Karabiner-Core-Service). Also approve its driver
  extension under `General -> Login Items & Extensions -> Driver Extensions`.
- `Accessibility`: Vicinae, for pasting, snippet expansion, and window
  switching. On Apple Silicon, select `/Applications/Vicinae.app`. `Full Disk Access` (optional) lets its file search cover the whole
  disk. Vicinae's first-run onboarding window asks for both.
