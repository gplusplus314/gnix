attr=portable
if [[ -t 1 && -r /dev/tty ]]; then
  printf 'Also install & manage GUI apps? [y/N] '
  read -r reply </dev/tty || reply=""
  case "$reply" in
    [yY] | [yY][eE][sS])
      case "$(uname -s)" in
        Darwin) attr=portable-darwin ;;
        Linux) attr=portable-linux-desktop ;;
        *) echo "no GUI profile for $(uname -s); staying headless" >&2 ;;
      esac
      ;;
  esac
fi

echo "==> building $attr" >&2
out="$(nix build --impure --no-link --print-out-paths \
  --extra-experimental-features 'nix-command flakes' \
  "$GNIX_FLAKE#homeConfigurations.$attr.activationPackage")"

echo "==> activating" >&2
# Same as `home-manager switch -b backup`.
HOME_MANAGER_BACKUP_EXT=backup "$out/activate"
echo "Done. Open a new shell to use gnix."
