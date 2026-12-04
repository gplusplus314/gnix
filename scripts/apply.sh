#   nix run                           # switch this machine (portable config if it has no host)
#   nix run . -- test                 # any rebuild action; extra flags pass through
#   nix run . -- --host <name> build

gnix="${GNIX:-$(git rev-parse --show-toplevel 2>/dev/null || true)}"
if [[ -n $gnix && $(basename "$(dirname "$gnix")") == hosts ]]; then
  gnix="$(dirname "$(dirname "$gnix")")"
fi

host=
explicit=
if [[ ${1-} == --host ]]; then
  host="${2:?--host needs a name}"
  explicit=1
  shift 2
elif [[ $(uname) == Darwin ]]; then
  host="$(scutil --get LocalHostName)"
else
  host="$(uname -n)"
  host="${host%%.*}"
fi

hostdir="$gnix/hosts/$host"
if [[ -z $gnix || ! -e $hostdir/flake.nix ]]; then
  if [[ -z $explicit && ! -e /run/current-system ]]; then
    echo "==> no host flake for $host; applying the portable config" >&2
    exec gnix-portable
  fi
  echo "no host flake at $hostdir; run inside a gnix checkout or set GNIX" >&2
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
  --flake "$hostdir#$host" \
  --override-input gnix "$gnix" \
  --no-write-lock-file \
  "$@"
