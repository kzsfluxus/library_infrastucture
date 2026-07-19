# Koha üzemeltetés

## Miért konténer, és mikor válassz Debian VM-et

A koncepció-dokumentum `services.koha` példát mutat — ilyen NixOS modul
**nem létezik**. Két reális út van:

| Szempont | OCI konténer NixOS-en (ez a repó) | Debian 12 VM + koha-common |
| --- | --- | --- |
| Deklaratívság | Teljes (image tag = verzió a Gitben) | Részleges (a VM belseje imperatív) |
| Upstream támogatás | Közösségi image-ek | Hivatalos csomag, ez a fő út |
| Frissítés | image tag csere + rebuild | apt upgrade + séma-migráció |
| Koha közösségi tudás | Kevesebb | Sok (levlisták, wiki) |
| Egy plusz OS a parkban | Nem | Igen (Debian) |

Ha az üzemeltetésben Debian-tapasztalat van és a Koha-t mélyen testre kell
szabni (perl pluginek, Zebra/Elasticsearch finomhangolás), a **Debian VM
a biztonságosabb választás** — a repóban ekkor a `servers/koha.nix`-ből csak
a nginx reverse proxy + backup rész marad, a VM pedig a FreeIPA-ba léptetve,
Borg klienssel felszerelve üzemel.

## Adatmigráció (koncepció 2. fázis)

1. **MARC export** a régi rendszerből (ISO2709 vagy MARCXML).
2. Tesztimport staging Koha-ba:
   ```bash
   koha-shell library -c "misc/migration_tools/bulkmarcimport.pl -b -file /import/records.mrc -v 2"
   ```
3. Validáció: rekordszám, ékezetek (utf8mb4!), példányadatok (952-es mezők),
   authority rekordok.
4. Olvasói adatok: CSV -> `misc/import_borrowers.pl`. GDPR: csak a szükséges
   mezők, a régi rendszer adatbázisa a migráció után archiválandó és zárolandó.
5. Aktív kölcsönzések: SQL szintű átvétel az `issues` táblába — ezt próbáld
   ki kétszer stagingben, mielőtt élesben megy.
6. Cutover hétvégén: régi rendszer read-only -> friss export -> import ->
   ellenőrzés -> DNS átállítás az OPAC-ra.

## Napi üzemeltetés

- Verziófrissítés: image tag emelése a `servers/koha.nix`-ben -> PR -> staging
  (CI automatikusan deployol) -> egy hét -> éles. A Koha DB sémamigrációt
  az updatedatabase.pl a konténer indulásakor futtatja — **mindig legyen
  friss DB dump előtte** (a napi Borg ezt adja).
- Indexelés: a konténeres alap Zebra-t használ; 100k+ rekord felett érdemes
  Elasticsearch-re váltani (külön VM/konténer, `ES_HOST` env).
- OPAC a DMZ-ből elérhető, staff UI csak belső hálózatról (nginx allow-lista
  a `servers/koha.nix`-ben).
