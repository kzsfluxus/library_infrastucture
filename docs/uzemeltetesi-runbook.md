# Üzemeltetési runbook

## Napi rutinok (automatizált, csak ellenőrzés)

| Mikor | Mi | Hol ellenőrizhető |
| --- | --- | --- |
| 03:30 | Kioszkok éjszakai reboot + friss generáció aktiválás | Grafana: uptime panel |
| napi | Borg mentések (Koha DB, Keycloak DB, Nextcloud) | Grafana: BorgBackupFailed riasztás |
| 05:00 | Offsite rsync a backup szerverről | dc-backup01: `systemctl status offsite-sync` |
| vasárnap 06:00 | `borg check` az összes repón | journal a dc-backup01-en |

## Változtatás kiadása

1. Módosítás egy branchen, PR a `main`-re.
2. CI: `nix flake check` — HA PIROS, NEM MEGY KI SEMMI.
3. Merge után a CI a staging Koha-ra deployol.
4. Kézi produkciós deploy: `scripts/deploy.sh <host>` vagy `--all-public`.
5. Probléma esetén: `ssh root@<host> nixos-rebuild switch --rollback` (másodpercek).

## Gyakori hibák

### Fiók VPN nem jön fel (BranchVpnDown riasztás)
```bash
# A hub oldalán: látszik-e handshake?
ssh root@dc-vpnhub01 wg show wg0 latest-handshakes | grep <fiók-pubkey-eleje>
# Ha nincs handshake: a fiók routere nem ér ki -> helyi ISP / áram probléma.
# Ha van, de régi: kulcs-eltérés -> ellenőrizd a lib/branches.nix pubkey-t.
```

### Kioszk "beragadt" állapotban
Reboot elég — a home tmpfs, minden állapot eltűnik:
```bash
ssh root@branch01-public03 reboot
```
Ha SSH sem megy: fiókban áramtalanítás; a gép PXE/lemezes boot után magától
tiszta állapotban indul.

### Koha konténer nem indul
```bash
ssh root@dc-koha01
systemctl status podman-koha
journalctl -u podman-koha -n 100
# Leggyakoribb: a koha-env unit nem futott le -> titok hiányzik (sops kulcs!)
systemctl restart koha-env podman-koha
```

### sops: "no key could decrypt"
Az adott gép SSH host kulcsa nincs a `.sops.yaml`-ban, vagy nem futott
`sops updatekeys` a felvétele után:
```bash
ssh root@<host> cat /etc/ssh/ssh_host_ed25519_key.pub | ssh-to-age
# -> kulcs be a .sops.yaml-ba, majd:
sops updatekeys secrets/*.yaml && git commit -am "sops: <host> kulcs"
```

### Deploy timeout lassú fiók-linken
A binary cache miatt normál esetben csak letöltés történik. Ha mégis lassú:
```bash
# Előre-buildelés és push a cache-be, deploy előtt:
nix build .#nixosConfigurations.branch07-public01.config.system.build.toplevel
nix copy --to http://dc-nixcache01.library.local ./result
```

## Heti/havi karbantartás

- nixpkgs input frissítés havonta: `nix flake update` -> PR -> staging egy hét -> tömeges deploy.
- FreeIPA replikáció ellenőrzés: `ipa-replica-manage list` (AlmaLinux VM-en).
- DR próba negyedévente: `docs/disaster-recovery.md` 1. forgatókönyv staging környezetben.
