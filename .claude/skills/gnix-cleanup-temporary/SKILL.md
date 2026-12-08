---
name: gnix-cleanup-temporary
description: Remove gnix's expired temporary workarounds. Use when `nix run` or `nix run .#temporary` reports an expired temporary workaround, or when asked to clean them up.
---

# Clean up expired temporary workarounds

A temporary workaround is a file `modules/common/temporary/<id>.nix` that
patches a nixpkgs-unstable package until nixpkgs fixes it. It starts with this
marker comment:

```nix
# gnix-temporary: <what breaks without the workaround>
# Cleanup: <what to remove once it expires>
```

The attrset under the comment holds the expiry data (`system`, `package`,
`version`, `file`, `needle`, `sha`) and the `patch`.

## Steps

1. From the gnix checkout root, run `nix run .#temporary`. It is read-only, and
   it is the same check that `nix run` runs before it rebuilds. It prints three
   signals for each workaround:
   - `version`: `same`, or `changed` when the locked `package` is no longer
     `version`.
   - `needle`: `absent`, or `found` when `needle` appears in nixpkgs' `file`.
   - `sha`: `pending`, `landed` when the fix commit is in the locked
     nixos-unstable, or `unknown` when GitHub was unreachable.
2. Run `git grep -n '^# gnix-temporary:' -- '*.nix'`. Each hit is a marker, and
   its id is the file name without `.nix`. If a marker has no entry in the
   check output, or an entry has no marker, stop and ask the user.
3. Handle each workaround:
   - `active`: leave it.
   - `expired` with `needle found` and `sha landed`: nixpkgs has the fix. Do
     what its `Cleanup:` line says. Use `git rm` to delete files.
   - Any other `expired`: the signals disagree, so change nothing. Show the
     user its three signals and ask. For example, `sha landed` with
     `needle absent` can mean the fix was reverted or reworked. `version
     changed` alone means the package moved without the fix, so the patch no
     longer applies and the bug may be back.
4. Run `nix fmt`, `nix flake check --no-build --all-systems`, and
   `nix run .#temporary`. The removed ids must be gone from the check output.
5. Show `git status` and `git diff HEAD`. Don't commit. Tell the user to commit
   the cleanup and then rerun `nix run` or `nix run .#update`. `update` refuses
   to run with uncommitted changes besides `flake.lock`.
