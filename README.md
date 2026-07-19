# library-infrastructure

Városi könyvtári hálózat teljes IT-infrastruktúrája **egyetlen Git repóban**, deklaratívan.
40 fiókkönyvtár, 100–150 publikus terminál (kioszk), 20–30 dolgozói munkaállomás és a központi
szerverek (Koha, Keycloak, Nextcloud, monitoring, backup, VPN hub) konfigurációja innen épül fel.

A repó a *„Nyílt forráskódú könyvtári IT infrastruktúra – modernizációs koncepció"* dokumentum
műszaki megvalósítása. A koncepciótól való tudatos eltéréseket lásd lentebb.

## Gyors áttekintés

```
flake.nix                  – belépési pont; MINDEN host innen épül
lib/branches.nix           – fiók-nyilvántartás (egyetlen forrás)
lib/mkHost.nix             – közös host-építő
hosts/dc/                  – központi szerverek (dc-koha01, dc-vpnhub01, ...)
hosts/branches/            – fiók-gép SABLONOK (router, kioszk, staff)
roles/                     – kliens szerepkörök (public-kiosk, librarian, finance, management)
servers/                   – szerver-szolgáltatások (koha, keycloak, nextcloud, monitoring, ...)
modules/                   – közös építőelemek (VPN, backup, secrets, monitoring agent, ...)
scripts/                   – üzemeltetési scriptek (deploy, új fiók, bootstrap)
secrets/                   – sops-szal titkosított titkok
docs/                      – üzemeltetési dokumentáció (runbook, DR, FreeIPA, Koha)
.gitea/workflows/ci.yml    – CI: flake check + build + binary cache push
```

## A fiókok NEM kézzel írt fájlok

A koncepció-dokumentum 80+ kézzel írt host-fájlt sugall (`branch01-public01.nix` …
`branch40-staff01.nix`). Ez 40 fióknál karbantarthatatlan, ezért itt **minden fiók-gép
generált**: a `lib/branches.nix`-ben egy bejegyzés írja le a fiókot (id, név, subnet,
gépszámok, WG publikus kulcs), és ebből a flake automatikusan előállítja:

- a `branchNN-router`, `branchNN-publicNN`, `branchNN-staffNN` hostokat,
- a VPN hub teljes peer-listáját,
- a Prometheus scrape-célpontokat.

Új fiók felvétele **egy parancs**: `scripts/new-branch.sh 4 "Nyugati Fiókkönyvtár" 4 2`
(kulcsgenerálás + sops titkosítás + a beillesztendő inventory-sor kiírása).

## Tudatos eltérések a koncepció-dokumentumtól

| Koncepció                              | Itt                                                                          | Miért                                                                                                                                    |
| -------------------------------------- | ---------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| `services.koha` NixOS modul            | Koha OCI-konténerben (podman), MariaDB natívan a hoszton                     | `services.koha` **nem létezik** a nixpkgs-ben; a Koha Debian-csomagként érkezik. Alternatíva: Debian VM, lásd `docs/koha-uzemeltetes.md` |
| FreeIPA szerver NixOS-en               | FreeIPA szerver **AlmaLinux 9 VM-en**, NixOS-en csak kliens (`security.ipa`) | A nixpkgs csak a FreeIPA klienst csomagolja                                                                                              |
| `/run/secrets/*` kézzel                | **sops-nix**: titkok age-titkosítva a repóban                                | Reprodukálható, auditálható, gépenkénti hozzáférés                                                                                       |
| Kioszk: `rm -rf ~/.mozilla` kilépéskor | Kioszk home **tmpfs-en** + éjszakai reboot + Firefox enterprise policy       | Erősebb garancia: a lemezre eleve nem íródik állapot                                                                                     |
| Kézi WG peer-lista                     | Generált a `lib/branches.nix`-ből                                            | 40 fióknál a kézi lista hibaforrás                                                                                                       |
| ERPNext                                | Nincs a repóban                                                              | A koncepció maga is külön projektként javasolja; a gazdasági kliens-profil (`roles/finance-desktop.nix`) RDP/web elérésre készült        |

## Napi munkafolyamat

```bash
# Fejlesztői környezet (sops, wg, deploy eszközök)
nix develop

# Változtatás -> ellenőrzés (minden host buildje)
nix flake check

# Egy gép frissítése
scripts/deploy.sh branch01-public01

# Összes kioszk párhuzamosan
scripts/deploy.sh --all-public

# Rollback egy gépen
ssh root@branch01-public01 nixos-rebuild switch --rollback
```

A `main` ágra érkező push után a CI buildel mindent és feltölti a belső binary
cache-be (`dc-nixcache01`) — a kliensek deploykor már csak letöltenek, nem buildelnek.

## Első üzembe helyezés (sorrend)

1. Proxmox cluster + ZFS a koncepció szerint (a hypervisor a repón kívül él).
2. `dc-nixcache01` és `dc-monitoring01` telepítése: `scripts/bootstrap-host.sh`.
3. FreeIPA AlmaLinux VM-ek: `docs/freeipa-szerver.md`.
4. `dc-vpnhub01`, majd az első fiók: `scripts/new-branch.sh 1 "Központi Könyvtár" 8 4`.
5. `dc-keycloak01` + FreeIPA federáció: `docs/keycloak-freeipa-federacio.md`.
6. `dc-koha01` + adatmigráció: `docs/koha-uzemeltetes.md`.
7. `dc-nextcloud01`, `dc-backup01`.
8. Pilot fiók kliensgépei (koncepció 3. fázis), majd tömeges kiterjesztés.

## Dokumentáció

- `docs/uzemeltetesi-runbook.md` – napi/heti teendők, gyakori hibák
- `docs/disaster-recovery.md` – 4 órás RTO helyreállítási forgatókönyvek
- `docs/uj-fiok-onboarding.md` – új fiókkönyvtár bekötése lépésről lépésre
- `docs/freeipa-szerver.md` – FreeIPA szerver telepítés (AlmaLinux)
- `docs/koha-uzemeltetes.md` – Koha konténer vs. Debian VM, adatmigráció
- `docs/keycloak-freeipa-federacio.md` – SSO lánc beállítása
- `docs/headscale-alternativa.md` – mikor váltsunk WireGuardról Headscale-re
