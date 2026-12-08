#   nix run                           # switch this machine (portable config if it has no host)
#   nix run . -- test                 # any rebuild action; extra flags pass through
#   nix run . -- --host <name> build

gnix="${GNIX:-$(git rev-parse --show-toplevel 2>/dev/null || true)}"
if [[ -n $gnix && $(basename "$(dirname "$gnix")") == hosts ]]; then
  gnix="$(dirname "$(dirname "$gnix")")"
fi

if [[ -n $gnix ]]; then
  GNIX="$gnix" gnix-temporary
fi

host=
if [[ ${1-} == --host ]]; then
  host="${2:?--host needs a name}"
  shift 2
elif [[ $(uname) == Darwin ]]; then
  host="$(scutil --get LocalHostName)"
else
  host="$(uname -n)"
  host="${host%%.*}"
fi

hostdir="$gnix/hosts/$host"
if [[ -z $gnix || ! -e $hostdir/flake.nix ]]; then
  if [[ -t 1 && -r /dev/tty ]]; then
    printf 'No host flake for %s. Install the portable config? [y/N] ' "$host"
    read -r reply </dev/tty || reply=""
    case "$reply" in
      [yY] | [yY][eE][sS]) exec gnix-portable ;;
    esac
    exit 1
  fi
  if [[ ! -e /run/current-system ]]; then
    echo "==> no host flake for $host; applying the portable config" >&2
    exec gnix-portable
  fi
  echo "no host flake at $hostdir" >&2
  exit 1
fi

action=switch
if (($#)) && [[ $1 != -* ]]; then
  action="$1"
  shift
fi

if [[ $(uname) == Darwin ]]; then
  rebuild="$(command -v darwin-rebuild)"
else
  rebuild="$(command -v nixos-rebuild)"
fi

echo "==> $action $host, gnix from $gnix" >&2
exec sudo "$rebuild" "$action" \
  --option extra-experimental-features "nix-command flakes" \
  --flake "$hostdir#$host" \
  --override-input gnix "$gnix" \
  --no-write-lock-file \
  "$@"
