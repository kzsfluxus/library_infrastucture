#!/usr/bin/env bash
# Binary cache aláírókulcs generálása + sops titkosítás.
set -euo pipefail
cd "$(dirname "$0")/.."

nix key generate-secret --key-name library-cache-1 > /tmp/cache.sec
nix key convert-secret-to-public < /tmp/cache.sec > /tmp/cache.pub

TMP=$(mktemp)
cat > "$TMP" << YAML
nix-cache:
    signing-key: $(cat /tmp/cache.sec)
YAML
sops --encrypt "$TMP" > secrets/nix-cache.yaml
rm -f "$TMP" /tmp/cache.sec

echo "Publikus kulcs (írd be a modules/binary-cache.nix-be):"
cat /tmp/cache.pub
rm -f /tmp/cache.pub
