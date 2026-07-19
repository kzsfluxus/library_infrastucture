# Új fiókkönyvtár bekötése

Előfeltétel: a fiókban van internet (bármilyen ISP, NAT mögött is jó — a
spoke kezdeményez), és egy router-gép két hálókártyával (wan/lan), plusz a
kliensgépek.

## 1. Inventory + kulcsok (központban, 5 perc)

```bash
nix develop
scripts/new-branch.sh 7 "Keleti Fiókkönyvtár" 4 2
# -> kiírja a lib/branches.nix-be illesztendő blokkot; illeszd be, commit.
```

## 2. Hub frissítése

```bash
scripts/deploy.sh dc-vpnhub01
```

## 3. Router telepítése

A router gépre NixOS installer ISO, majd:
```bash
scripts/bootstrap-host.sh branch07-router <installer-ip>
# host kulcs -> .sops.yaml (a branch07.yaml-hoz), sops updatekeys, deploy
```
Interfész-nevek: a `hosts/branches/router.nix` `wan`/`lan` neveket vár —
a konkrét gépen systemd .link szabállyal nevezd át a NIC-eket, vagy tedd
a fiók-specifikus felülírást a bootstrap során generált hardware configba.

## 4. Ellenőrzés

```bash
ssh root@dc-vpnhub01 wg show wg0        # van-e handshake a 10.10.7.0/24-re
ping 10.10.7.1                           # router elérhető a VPN-en
```
A Grafanán a branch-routers job alatt megjelenik az új célpont (a monitoring
konfiguráció is az inventoryból generálódik — deploy a dc-monitoring01-re).

## 5. Kliensgépek

```bash
scripts/bootstrap-host.sh branch07-public01 <installer-ip>
# ... public02-04, staff01-02 ugyanígy
```
A staff gépeket a FreeIPA domainbe is be kell léptetni (egyszeri, gépenként):
```bash
ssh root@branch07-staff01 ipa-client-install --principal admin --force-join
```

## 6. Átadás

- Kioszk teszt: reboot után OPAC kezdőlap, nincs mentett állapot.
- Staff teszt: FreeIPA-s belépés, Koha staff elérés, nyomtatás.
- Fiók felvétele a backup/monitoring ellenőrzőlistára (runbook).
