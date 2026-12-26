# Publicering av Max Äventyr

Allt utveckling och alla releaser sker i **ett** repo: `pcanka/Max-Aventyr`. (Det tidigare privata utvecklingsrepot `pcanka/Brotherhood` är arkiverat; historiken finns kvar där.)

## Så släpper vi en ny version

1. **Utveckla på en gren** (`feature/...` eller `fix/...`), öppna en Pull Request mot `main` och vänta på grön CI. Pusha aldrig direkt till `main`.
2. **Uppdatera dokumentationen i samma PR:** `CHANGELOG.md`, `docs/releases/RELEASE-X.Y.Z.md`, `docs/RELEASE.md` (aktuell version), `docs/BUGFIXES.md`, `README.md` och `TEST-RESULTS.txt`. Versionen måste vara densamma i `src/01_Version.lua` och båda `.toc`-filerna.
3. **Merga** när CI är grön.
4. **Godkänn releasen:** ägaren säger uttryckligen ja till en viss version. Skapa först då grenen `release/vX.Y.Z` **direkt från aktuell `main`**. Grenens skapande startar release-workflowet. Ingen vanlig push till `main` skapar en release.
   - **Reservväg:** `Actions → Publish Max Äventyr Release → Run workflow`, välj `main` och ange versionen utan `v`, t.ex. `1.13.0`.
5. **Kontrollera resultatet** under `Releases`: `Brotherhood-vX.Y.Z.zip`, motsvarande `.sha256` och release notes.
6. **Verifiera i riktiga WoW** enligt [LIVE-TEST.md](LIVE-TEST.md) (backup av `WTF` först, samma version hos båda spelarna).

### Säkerhet och godkännande

- Vanliga pushes och PR kan **inte** skapa en release. En avsiktligt skapad `release/vX.Y.Z` är det explicita godkännandet.
- Release-grenen måste peka på **exakt samma commit som `main`** och versionen i namnet måste stämma med källkod och `.toc`. Har `main` ändrats efter godkännandet avbryts publiceringen.
- Workflow kontrollerar versionsnumret, kör byggkontroll och alla tester (Lua 5.4 och 5.1, inklusive tvåklientstestet) före publicering och vägrar skriva över en befintlig tagg eller release.
- Releaser publiceras som **prerelease** tills riktiga klienttester är gjorda.
- `contents: write` ges bara release-jobbet. Vanlig CI har `contents: read`.
- Rekommenderat: skydda `main` (Settings → Branches) så att PR och grön CI krävs.
- Publicerad källkod finns kvar i Git-historiken. Granska innan du mergar.

### Vid fel

- Rött kryss i Actions: öppna den misslyckade körningen och steget som felade. Ingen release skapas när testerna fallerar.
- Taggen eller releasen finns redan: välj ett **nytt** versionsnummer. Skriv aldrig över gamla versioner.
- `403 Resource not accessible by integration`: kontrollera `Settings → Actions → General → Workflow permissions`.
- **Code → Download ZIP** är källkod, inte addonpaketet. Använd zippen under `Releases`.

Se även [README](../README.md) och [release notes](RELEASE.md).
