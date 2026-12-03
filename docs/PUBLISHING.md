# Publicering av Max Äventyr

Det här publika repot innehåller **en separat granskad kopia** av kod från det privata utvecklingsrepot. Det finns ingen automatisk koppling som kan publicera privata filer eller commit-historik.

## Så släpper vi en ny version

1. **Utveckla privat.** Skapa en feature-branch och Pull Request i `pcanka/Brotherhood`. Vänta på grön CI innan merge till `main`.
2. **Granska det som ska bli publikt.** Kopiera bara addonets runtimefiler (`Core.lua`, `.toc`), samtliga `src/`-moduler, `build.py`, `test_logic.py` och den granskade workflow-konfigurationen. **Kopiera aldrig privat Git-historik, persondata, interna testfiler, hemligheter eller planeringsdokument.**
3. **Förbered publik Pull Request** mot `pcanka/Max-Aventyr`. Håll `docs/RELEASE.md` och `README.md` aktuella. Se till att `src/01_Version.lua` och båda `.toc` visar samma versionsnummer.
4. **Granska och testa den publika koden** via CI i den publika Pull Requesten. Slå ihop först när kontrollerna är gröna.
5. **Publicera en release manuellt:** Öppna `Actions → Publish Max Äventyr Release → Run workflow`, välj branch `main` och ange versionsnumret utan `v`, t.ex. `1.12.8`.
6. **Kontrollera resultatet** under `Releases`. Där ska finnas `Brotherhood-vX.Y.Z.zip`, motsvarande `.sha256` och release notes.
7. **Verifiera i riktiga WoW-klienten.** Installera ZIP efter backup av `WTF`; testa UI, statistik, Lua-fel och synk på samma addonversion hos båda spelarna.

### Säkerhet och godkännande

- Vanliga pushes eller Pull Requests **kan inte** skapa en release. Release-workflow kräver ett manuellt knapptryck på `main`.
- Workflow kontrollerar att versionsnumret matchar båda `.toc`-filerna och `src/01_Version.lua`, kör byggkontroll och regressionstester före publicering och vägrar skriva över en befintlig tagg eller release.
- Workflow publicerar först som **prerelease**, eftersom WoW Forever-integrationen inte är fullt verifierad. Markera inte versionen som stabil förrän verkliga klienttester är gjorda.
- GitHub Actions har temporär `contents: write` **bara** i release-jobbet. Vanlig CI behåller `contents: read`.
- Ingen token med åtkomst till det privata repot lagras eller används i det publika repot.
- En källkodsversion som redan publicerats kan finnas kvar i Git-historik eller andra användares kloner. Granska **före** publicering.

### Vid fel

- Rött kryss i Actions: öppna den misslyckade körningen och steget som felade. **Ingen release ska skapas när testerna fallerar.**
- Meddelande att taggen eller releasen redan finns: välj ett **nytt** versionsnummer med uppdaterade källfiler. Skriv inte över gamla versioner.
- `403 Resource not accessible by integration`: kontrollera `Settings → Actions → General → Workflow permissions`, att GitHub Actions får skapa releases och att workflowets `contents: write` inte blockeras av policy.
- **Code → Download ZIP** är källkod, inte det färdiga installerbara addonpaketet. Använd ZIP-filen under `Releases`.

Se även [README](../README.md) och [release notes](RELEASE.md).
