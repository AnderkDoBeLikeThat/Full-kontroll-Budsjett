# Full kontroll: En budsjettapp

Norsk iPhone-app for privatøkonomi. Ta bilde av kvitteringen, så leser telefonen butikk, dato, sum og varer.

## Det appen gjør
- **Skanner kvitteringer og fakturaer** med kamera, bilder, skjermbilder eller PDF. Teksten leses minst tre ganger på ulike måter, og svarene sammenlignes. Stemmer ikke varene med summen, spør appen.
- **Mapper:** type butikk, butikk, kvittering. Hver kvittering vises med bildet øverst og en lesbar vareliste under.
- **Varer på tvers av butikker:** mengde, sum, prishistorikk og hvor varen var billigst, fra dato til dato.
- **Prosjekter** som oppussing eller ferie, med eget budsjett og PDF-rapport.
- **Kjøp uten kvittering:** skriv «2 melk og 3 tec7 på Byggmax i går», eller bare en sum.
- **Middager:** ukeplan, over 70 retter med oppskrift (hjemmelaget eller med ferdigprodukt), bytte av ingredienser, egne oppskrifter, «har jeg fra før» og handleliste ordnet etter avdelingene i butikken, og statistikk over hva dere spiser.
- **Økonomi:** budsjett, faste poster, sparemål, garanti, bytterett, handleliste og egen prisvekst.
- **Husstand:** del kvitteringer, budsjett og handleliste med dem du bor med. Velg for hvert prosjekt om det skal være felles eller privat. Alle bruker sin egen telefon, og endringer deles gjennom iCloud.

Alt lagres på telefonen, og i iCloud bare hvis du starter eller blir med i en husstand. Ingen egen innlogging, reklame eller sporing. Når du selv velger «Finn varen hos butikken», åpnes et nettsøk (Google, eller DuckDuckGo hvis du velger det) med bare navnet på varen.

## Kode
| Mappe | Innhold |
|---|---|
| `FullKontroll/Core` | Tolking, varegrupper og utregninger i ren Swift |
| `FullKontroll/Services` | Tekstgjenkjenning, lagring, varsler, PDF |
| `FullKontroll/Views` | Skjermene i SwiftUI |
| `Config` | iCloud-rettigheter og databaseskjema for husstanden |
| `Tests` | Tester, også ekte tekstgjenkjenning på tegnede kvitteringer |

Prosjektet lages med `xcodegen generate`. GitHub Actions bygger og tester hver gren under `claude/`. Skriv `[bilder]` i meldingen for skjermbilder. Push til `main` laster opp til TestFlight og krever `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID` og `ASC_KEY_P8` som secrets.

## Slå på deling i husstanden
Dette gjøres én gang hos Apple. Uten det bygges appen uten deling, og resten virker som før.
1. På developer.apple.com, under Identifiers: åpne `com.anderkdobelikethat.fullkontroll`, slå på **iCloud** (med CloudKit) og **Push Notifications**, og lag containeren `iCloud.com.anderkdobelikethat.fullkontroll`.
2. På icloud.developer.apple.com: velg containeren, importer `Config/husstand.ckdb` under Development, og velg **Deploy Schema Changes** til Production. Typen `cloudkit.share` må være med, ellers kan ingen husstand opprettes i TestFlight og App Store.
3. Kjør «TestFlight» på nytt under Actions.
