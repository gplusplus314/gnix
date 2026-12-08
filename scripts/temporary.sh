#   nix run .#temporary               # check temporary workarounds; exit 1 if one has expired

gnix="${GNIX:-$(git rev-parse --show-toplevel 2>/dev/null || true)}"
if [[ -n $gnix && $(basename "$(dirname "$gnix")") == hosts ]]; then
  gnix="$(dirname "$(dirname "$gnix")")"
fi
[[ -n $gnix ]] || { echo "run inside a gnix checkout or set GNIX" >&2; exit 1; }

# Prints behind or identical once commit $2 is in $1.
compare() {
  local path="repos/NixOS/nixpkgs/compare/$1...$2?per_page=1" out
  if command -v gh >/dev/null && out="$(timeout 30 gh api "$path" --jq .status 2>/dev/null)"; then
    echo "$out"
  else
    curl -fsS --max-time 30 "https://api.github.com/$path" | jq -r .status
  fi
}

status="$(nix eval --json --extra-experimental-features 'nix-command flakes' "$gnix#lib.temporary")"

expired=()
while IFS=$'\t' read -r id sha rev package version current file needle version_changed needle_found; do
  state=active
  v=same
  n=absent
  if [[ $version_changed == true ]]; then
    v=changed
    state=expired
  fi
  if [[ $needle_found == true ]]; then
    n=found
    state=expired
  fi
  case "$(compare "$rev" "$sha" </dev/null || true)" in
    behind | identical)
      s=landed
      state=expired
      ;;
    ahead | diverged) s=pending ;;
    *)
      s=unknown
      echo "warning: $id: couldn't ask GitHub whether nixpkgs $sha has landed; skipping that check" >&2
      ;;
  esac
  if [[ $state == expired ]]; then
    expired+=("$id")
  fi
  {
    echo "==> temporary workaround $id: $state"
    printf '      %-8s%-9s%s\n' \
      version "$v" "$package $current, pinned $version" \
      needle "$n" "$needle in $file" \
      sha "$s" "nixpkgs ${sha:0:12} in nixos-unstable ${rev:0:12}"
  } >&2
done < <(jq -r '.[] | [.id, .sha, .rev, .package, .version, .current, .file, .needle, .versionChanged, .needleFound] | @tsv' <<<"$status")

if ((${#expired[@]})); then
  echo "error: temporary workarounds expired: ${expired[*]}" >&2
  echo "Remove them with the gnix-cleanup-temporary skill: type /gnix-cleanup-temporary in Claude Code." >&2
  exit 1
fi
