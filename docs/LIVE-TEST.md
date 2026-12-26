# Live test in WoW Forever (två spelare)

Offline-tester bevisar logiken, inte Forever. Gör detta när båda har installerat samma version.

**Före start:** båda säkerhetskopierar `WTF`, stänger WoW, ersätter mappen `Interface/AddOns/Brotherhood` med zippen och kör `/console scriptErrors 1`.

## 1. Var för sig (5 min)
1. Logga in, `/reload`. Inga Lua-fel? `/bh` öppnar fönstret.
2. Settings → Diagnostics → **Solo tests**: alla ska vara PASS.
3. Lägg till ett mål: `/bh goal add quest Testmål 10`, markera klart, ta bort. Statistiken från LAN-helgen ska finnas kvar och kampanjen ska ligga under Historik.
4. `/bh flaskan` och `/bh joke` ensam: du ska se en replik lokalt.

## 2. Tillsammans (10 min)
Bilda en grupp med **bara er två**. Kör `/reload` och `/bh sync` på båda.
1. Diagnostics ska visa `Party chat allowed: true`, `Peer addon version` lika på båda och `Version compatible: true`. **Spara `SENDER`-raderna.**
2. `/bh status` på båda: båda aktiva, en klient är "lead".
3. **Flaskan:** kör `/bh flaskan` på *Roffel* och på *Drazzo*. Båda ska se sin egen replik. Dö en gång och se att repliken syns hos den som dog.
4. **Bartendern:** `/bh joke` på båda; vänta på en måltidspåminnelse eller kör `/bh tavern`.
5. **Partner:** `/bh partner none` → inga delade repliker. `/bh partner max` tillbaka. Bjud in en tredje spelare: duo-funktionerna ska stängas av och slås på igen när hen lämnar.

## 3. Dungeon (en körning)
1. `/bh goal add dungeon <dungeon> <level>`.
2. Döda en vanlig boss (ingen popup) och sedan slutbossen: popup ska komma och bocka av målet. Ingen popup? `/bh complete` och notera dungeonens och bossens namn.

## Rapportera
Skicka Diagnostics-texten (kopiera från fönstret) från båda klienterna, plus vad som inte fungerade. Särskilt intressant: `SENDER`-rader, Lua-fel och bossnamn som inte gav popup.
