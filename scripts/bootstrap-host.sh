#!/usr/bin/env bash
# Új gép első telepítése hálózatról (nixos-anywhere nélküli, egyszerű út):
# a gépet NixOS installer ISO-ról indítjuk, majd innen távolról telepítjük.
#
# Használat: scripts/bootstrap-host.sh <flake-host-név> <installer-ip>
set -euo pipefail
cd "$(dirname "$0")/.."

HOST="${1:?flake host név}"
IP="${2:?installer gép IP}"

echo "1/4 Partícionálás és mount az installeren (kézi lépés lehet szükséges)"
ssh "root@${IP}" bash -s << 'REMOTE'
set -e
if ! mountpoint -q /mnt; then
  parted -s /dev/vda mklabel msdos mkpart primary ext4 1MiB 100%
  mkfs.ext4 -L nixos /dev/vda1
  mount /dev/disk/by-label/nixos /mnt
fi
REMOTE

echo "2/4 Telepítés a flake alapján"
nixos-install --no-root-passwd \
  --flake ".#${HOST}" \
  --target-host "root@${IP}" 2>/dev/null || \
  nix run nixpkgs#nixos-install -- --flake ".#${HOST}" --root /mnt

echo "3/4 SSH host kulcs -> age kulcs a sops-hoz"
ssh "root@${IP}" cat /mnt/etc/ssh/ssh_host_ed25519_key.pub 2>/dev/null | \
  nix run nixpkgs#ssh-to-age || true
echo "   ^ Vedd fel a .sops.yaml-ba, majd: sops updatekeys secrets/*.yaml"

echo "4/4 Reboot után a gép production-kész: ssh root@${HOST}"
