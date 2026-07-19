# FreeIPA szerver telepítése (AlmaLinux 9)

A nixpkgs **csak a FreeIPA klienst** csomagolja (`security.ipa`), a szervert nem.
Ezért a két IPA szerver (dc-freeipa01 primary + dc-freeipa02 replica) AlmaLinux 9
VM-eken fut a Proxmoxon. Ez az egyetlen nem-NixOS elem a rendszerben — cserébe
a FreeIPA a natúr, upstream által támogatott környezetében él.

## VM paraméterek

| VM | vCPU | RAM | Disk | IP |
| --- | --- | --- | --- | --- |
| dc-freeipa01 | 2 | 4 GB | 40 GB | 10.0.0.11 |
| dc-freeipa02 | 2 | 4 GB | 40 GB | 10.0.0.12 |

## Telepítés (primary)

```bash
dnf install -y ipa-server ipa-server-dns
ipa-server-install \
  --domain=library.local \
  --realm=LIBRARY.LOCAL \
  --hostname=dc-freeipa01.library.local \
  --setup-dns --forwarder=1.1.1.1 --forwarder=8.8.8.8 \
  --no-ntp        # NTP-t a chrony viszi hálózatszinten
```

## Replica

```bash
# a replikán:
ipa-client-install --domain=library.local --server=dc-freeipa01.library.local
ipa-replica-install --setup-dns --setup-ca --forwarder=1.1.1.1
```

## Konfiguráció mint kód

Bár a szerver nem NixOS, a *tartalom* (userek, csoportok, sudo szabályok,
host groupok) verziókezelten kezelendő: `ansible-freeipa` playbookkal.
Javasolt bővítés: `freeipa-ansible/` alkönyvtár ebben a repóban, CI-ból futtatva.

Minimális kézi alapstruktúra:
```bash
ipa group-add konyvtarosok --desc "Könyvtárosi munkakör"
ipa group-add gazdasagi    --desc "Gazdasági osztály"
ipa group-add vezetes      --desc "Vezetés"
ipa group-add uzemeltetes  --desc "IT üzemeltetés"
ipa sudorule-add uzemeltetes-sudo --hostcat=all --cmdcat=all
ipa sudorule-add-user uzemeltetes-sudo --groups=uzemeltetes
```

## Mentés

```bash
# cron.daily a VM-en:
ipa-backup --data --online
# az archívum a /var/lib/ipa/backup alatt -> Borg klienssel a dc-backup01-re
```

## NixOS kliensek beléptetése

A NixOS oldali konfiguráció: `modules/freeipa-client.nix`. A domain-join
egyszeri művelet gépenként (keytab generálás):
```bash
ssh root@branch01-staff01 ipa-client-install --principal admin --force-join
```
