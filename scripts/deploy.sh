#!/usr/bin/env bash
# Deploy segédscript.
#
#   scripts/deploy.sh <host>            – egy gép frissítése
#   scripts/deploy.sh --all-public      – összes kioszk, párhuzamosan (max 10)
#   scripts/deploy.sh --all-servers     – összes dc-* szerver, sorban
set -euo pipefail
cd "$(dirname "$0")/.."

hosts_from_flake() {
  nix eval --raw ".#nixosConfigurations" --apply \
    'cfgs: builtins.concatStringsSep "\n" (builtins.attrNames cfgs)'
}

deploy_one() {
  local host="$1"
  echo "==> $host"
  nixos-rebuild switch \
    --flake ".#${host}" \
    --target-host "root@${host}" \
    --use-remote-sudo=false
}

case "${1:?Használat: deploy.sh <host> | --all-public | --all-servers}" in
  --all-public)
    hosts_from_flake | grep -- '-public' | xargs -P 10 -I{} bash -c \
      'nixos-rebuild switch --flake ".#{}" --target-host "root@{}" \
        && echo "OK: {}" || echo "HIBA: {}"'
    ;;
  --all-servers)
    for h in $(hosts_from_flake | grep '^dc-'); do deploy_one "$h"; done
    ;;
  *)
    deploy_one "$1"
    ;;
esac
