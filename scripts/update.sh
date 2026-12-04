#   nix run .#update                  # update gnix + hosts/<hostname>, apply, commit + push locks
#   nix run .#update -- <host>

gnix="${GNIX:-$(git rev-parse --show-toplevel 2>/dev/null || true)}"
if [[ -n $gnix && $(basename "$(dirname "$gnix")") == hosts ]]; then
  gnix="$(dirname "$(dirname "$gnix")")"
fi
[[ -n $gnix ]] || { echo "run inside a gnix checkout or set GNIX" >&2; exit 1; }

if [[ $# -gt 0 ]]; then
  host="$1"
elif [[ $(uname) == Darwin ]]; then
  host="$(scutil --get LocalHostName)"
else
  host="$(uname -n)"
  host="${host%%.*}"
fi
hostdir="$gnix/hosts/$host"

[[ -e $hostdir/flake.nix ]] || { echo "no host flake at $hostdir" >&2; exit 1; }
for repo in "$gnix" "$hostdir"; do
  allowed=(':!flake.lock')
  if [[ $repo == "$gnix" ]]; then allowed+=(':!modules/home/pnpm-release.json'); fi
  if [[ -n $(git -C "$repo" status --porcelain --untracked-files=no -- . "${allowed[@]}") ]]; then
    echo "$repo has uncommitted changes outside the dependency pins" >&2
    exit 1
  fi
done

gnix_base="$(git -C "$gnix" rev-parse HEAD)"
host_base="$(git -C "$hostdir" rev-parse HEAD)"

current_system() { readlink /run/current-system 2>/dev/null || true; }
failed_units() {
  command -v systemctl >/dev/null || return 0
  systemctl list-units --state=failed --plain --no-legend --full | awk '{print $1}' | paste -sd' ' -
}

changed_inputs() {
  local old
  old="$(git -C "$1" show "$2:flake.lock" 2>/dev/null)" || return 0
  OLD_LOCK="$old" NEW_LOCK="$(<"$1/flake.lock")" nix eval --raw --impure --expr '
    let
      old = builtins.fromJSON (builtins.getEnv "OLD_LOCK");
      new = builtins.fromJSON (builtins.getEnv "NEW_LOCK");
      locked =
        lock: name:
        let
          node = lock.nodes.root.inputs.${name} or null;
        in
        if builtins.isString node then lock.nodes.${node}.locked or null else null;
      names = builtins.attrNames new.nodes.root.inputs;
    in
    builtins.concatStringsSep ", " (builtins.filter (n: locked old n != locked new n) names)'
}

commit_lock() {
  local repo="$1" var="$2"
  shift 2
  if git -C "$repo" diff --quiet HEAD -- flake.lock "$@"; then
    printf -v "$var" "dependency pins unchanged"
  elif git -C "$repo" commit -q -m "Update dependency pins" -- flake.lock "$@"; then
    printf -v "$var" "dependency pins committed"
  else
    printf -v "$var" "flake.lock modified, commit failed"
    return 1
  fi
  if [[ -n $(git -C "$repo" rev-list '@{u}..HEAD' 2>/dev/null) ]]; then
    if git -C "$repo" push -q; then
      printf -v "$var" "%s, pushed" "${!var}"
    else
      printf -v "$var" "%s, push failed" "${!var}"
      return 1
    fi
  fi
}

system_status="not applied"
gnix_status="flake.lock not committed"
host_status="flake.lock not committed"
hint=""

summary() {
  local rc=$?
  local gnix_inputs host_inputs
  gnix_inputs="$(changed_inputs "$gnix" "$gnix_base" || true)"
  host_inputs="$(changed_inputs "$hostdir" "$host_base" || true)"
  {
    echo
    echo "==> summary ($host)"
    printf '  %-8s %s\n' "system:" "$system_status" \
      "gnix:" "$gnix_status${gnix_inputs:+ (inputs: $gnix_inputs)}" \
      "$host:" "$host_status${host_inputs:+ (inputs: $host_inputs)}"
    if ((rc != 0)) && [[ -z $hint ]]; then
      hint="fix the error above, then rerun nix run .#update"
    fi
    [[ -z $hint ]] || printf '  %-8s %s\n' "next:" "$hint"
  } >&2
  exit "$rc"
}
trap summary EXIT

echo "==> updating gnix inputs" >&2
nix flake update --flake "$gnix"
bash "$gnix/scripts/update-pnpm.sh" "$gnix/modules/home/pnpm-release.json"

echo "==> updating $host inputs except gnix" >&2
mapfile -t inputs < <(nix eval --raw --impure --expr "
  builtins.concatStringsSep \"\n\" (builtins.filter (n: n != \"gnix\") (builtins.attrNames
    (builtins.fromJSON (builtins.readFile $hostdir/flake.lock)).nodes.root.inputs))")
if ((${#inputs[@]})); then
  nix flake update --flake "$hostdir" "${inputs[@]}"
fi

echo "==> applying $host" >&2
before="$(current_system)"
apply_rc=0
GNIX="$gnix" gnix-apply --host "$host" || apply_rc=$?
after="$(current_system)"
name="${after#/nix/store/*-}"

if ((apply_rc == 0)); then
  if [[ $after == "$before" ]]; then
    system_status="unchanged${name:+ ($name)}"
  else
    system_status="switched${name:+ to $name}"
  fi
elif [[ -n $after && $after != "$before" ]]; then
  units="$(failed_units)"
  system_status="switched to $name, but apply exited $apply_rc${units:+; failed units: $units}"
  hint="reboot; services that won't restart across an upgrade usually recover"
else
  system_status="apply failed (exit $apply_rc); still on the previous system"
  exit 1
fi

if ((apply_rc == 0)) && [[ -n $after ]]; then
  for step in "$after"/etc/gnix/update.d/*; do
    [[ -f $step && -x $step ]] || continue
    echo "==> updating ${step##*/}" >&2
    "$step"
  done
fi

result=0
commit_lock "$gnix" gnix_status modules/home/pnpm-release.json || result=1
if ((result == 0)); then
  nix flake update --flake "$hostdir" gnix
  commit_lock "$hostdir" host_status || result=1
else
  host_status="gnix not re-pinned (gnix commit/push failed)"
fi
if ((result != 0)); then
  hint="${hint:+$hint; }fix the commit/push error above, then rerun nix run .#update"
fi
exit "$result"
