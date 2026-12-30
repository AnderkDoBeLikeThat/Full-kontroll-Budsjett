# Full kontroll: En budsjettapp

Norsk iPhone-app for privatøkonomi. Ta bilde av kvitteringen, så leser telefonen butikk, dato, sum og varer.

## Det appen gjør
- **Skanner kvitteringer og fakturaer** med kamera, bilder, skjermbilder eller PDF. Teksten leses minst tre ganger på ulike måter, og svarene sammenlignes. Stemmer ikke varene med summen, spør appen.
- **Mapper:** type butikk, butikk, kvittering. Hver kvittering vises med bildet øverst og en lesbar vareliste under.
- **Varer på tvers av butikker:** mengde, sum, prishistorikk og hvor varen var billigst, fra dato til dato.
- **Prosjekter** som oppussing eller ferie, med eget budsjett og PDF-rapport.
- **Kjøp uten kvittering:** skriv «2 melk og 3 tec7 på Byggmax i går», eller bare en sum.
- **Økonomi:** budsjett, faste poster, sparemål, garanti, bytterett, handleliste og egen prisvekst.

Alt lagres på telefonen. Ingen innlogging, reklame eller sporing.

## Kode
| Mappe | Innhold |
|---|---|
| `FullKontroll/Core` | Tolking, varegrupper og utregninger i ren Swift |
| `FullKontroll/Services` | Tekstgjenkjenning, lagring, varsler, PDF |
| `FullKontroll/Views` | Skjermene i SwiftUI |
| `Tests` | Tester, også ekte tekstgjenkjenning på tegnede kvitteringer |

Prosjektet lages med `xcodegen generate`. GitHub Actions bygger og tester hver gren under `claude/`. Skriv `[bilder]` i meldingen for skjermbilder. Push til `main` laster opp til TestFlight og krever `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID` og `ASC_KEY_P8` som secrets.
