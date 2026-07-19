#!/usr/bin/env bash
# Új fiókkönyvtár felvétele: WireGuard kulcspár generálása, a privát kulcs
# sops-titkosítása, és a lib/branches.nix bővítéséhez szükséges sor kiírása.
#
# Használat: scripts/new-branch.sh <id 1-40> "<Fiók neve>" [public_db] [staff_db]
set -euo pipefail
cd "$(dirname "$0")/.."

ID="${1:?Hiányzó fiók-azonosító (1-40)}"
NAME="${2:?Hiányzó fióknév}"
PUBLIC="${3:-3}"
STAFF="${4:-1}"
PAD=$(printf "%02d" "$ID")

command -v wg >/dev/null   || { echo "wireguard-tools hiányzik (nix develop)"; exit 1; }
command -v sops >/dev/null || { echo "sops hiányzik (nix develop)"; exit 1; }

PRIV=$(wg genkey)
PUB=$(echo "$PRIV" | wg pubkey)

# Privát kulcs titkosítva a fiók secret-fájljába.
TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT
cat > "$TMP" << YAML
wireguard:
    branch-private: $PRIV
YAML
sops --encrypt "$TMP" > "secrets/branch${PAD}.yaml"

echo "Titkosított kulcs: secrets/branch${PAD}.yaml"
echo
echo "Add hozzá a lib/branches.nix listájához:"
echo
echo "  (mkBranch $ID \"$NAME\" {"
echo "    publicTerminals = $PUBLIC;"
echo "    staffWorkstations = $STAFF;"
echo "    wgPublicKey = \"$PUB\";"
echo "  })"
echo
echo "Ezután: git add + commit, majd a hub frissítése:"
echo "  nixos-rebuild switch --flake .#dc-vpnhub01 --target-host root@dc-vpnhub01"
