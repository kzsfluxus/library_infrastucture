# Disaster Recovery — cél: RTO ≤ 4 óra

Az újraépítés forrásai: (1) ez a Git repó, (2) a Borg mentések a
dc-backup01-en / offsite-on, (3) a sops admin age-kulcs (SZÉFBEN, a repón kívül!).

**A sops admin kulcs elvesztése = a titkok elvesztése.** Két példány:
lezárt boríték a fenntartónál + jelszókezelőben az üzemeltetésnél.

## 1. forgatókönyv: egy szerver VM elveszett (pl. dc-koha01)

```bash
# 1. Új VM a Proxmoxon (a régi paraméterekkel), NixOS installer ISO-ról indítva
scripts/bootstrap-host.sh dc-koha01 <installer-ip>

# 2. Az új gép host-kulcsa be a .sops.yaml-ba, updatekeys, deploy
sops updatekeys secrets/*.yaml
scripts/deploy.sh dc-koha01

# 3. Adat-visszaállítás Borgból
ssh root@dc-koha01
borg extract borg@dc-backup01:/backups/dc-koha01/koha-db::$(borg list --last 1 --short borg@dc-backup01:/backups/dc-koha01/koha-db)
mysql koha_library < var/backup/koha/koha_*.sql
borg extract borg@dc-backup01:/backups/dc-koha01/koha-files::<utolsó archív>

# 4. Ellenőrzés
systemctl status podman-koha
curl -sk https://opac.library.local | grep -i koha
```
Becsült idő: 60–90 perc (a DB méretétől függően).

## 2. forgatókönyv: a teljes központ elveszett

Sorrend (függőségek szerint): Proxmox -> dc-nixcache01 -> FreeIPA (Alma VM,
saját backupjából: `ipa-backup` archív) -> dc-vpnhub01 -> dc-keycloak01 ->
dc-koha01 -> dc-nextcloud01 -> dc-monitoring01.

A fiókok eközben offline-üzemmódban működnek: a kioszkok lokálisan futnak
(OPAC nem elérhető), a kölcsönzés Koha offline circulation módban rögzíthető,
és a rendszer helyreállása után szinkronizálható.

## 3. forgatókönyv: hibás konfiguráció ment ki tömegesen

```bash
# Minden érintett gépen az előző generáció:
for h in $(scripts/deploy.sh --list 2>/dev/null || echo branch01-public01); do
  ssh root@$h nixos-rebuild switch --rollback &
done; wait
# Ezután: a hibás commit revertje a main-en, CI, újra-deploy.
```

## 4. forgatókönyv: zsarolóvírus / kompromittált mentőszerver

- A Borg repók append-only kulcsokkal bővíthetők (TODO: bekapcsolás a
  backup-server.nix authorized_keys parancsában: `--append-only`).
- Az offsite másolat a helyreállítás forrása; a dc-backup01 teljes újratelepítése
  után az offsite-ról rsync vissza.
