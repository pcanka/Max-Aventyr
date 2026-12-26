# Max Äventyr v1.13.0 – Daily Adventurer

**Testing prerelease. For duo features both players must install v1.13.0.**

## What changed

- **Flaskan fix.** Flaskan lines used to reach Roffel only as addon messages, and Roffel's client showed them only once a strict name/class match and a host handshake had succeeded. With some Forever name formats that never happened, so every remark appeared only for Drazzo. Now every client picks and shows its own Flaskan remarks locally. Only the "lead" client (alphabetically first name) occasionally sends one shared remark to the party. Sender names are matched tolerantly (`Roffel`, `Roffel Toffel`, `Roffel-Forever`, ...). Unrecognised senders are logged as `SENDER ...` lines under Settings → Diagnostics.
- **Daily play instead of a weekend.** The Friday–Sunday campaign is replaced by an **Adventure list** of your own goals (quests, dungeons, zones) with *Open* and *Completed* views. Goal suggestions come from your level. Finishing a dungeon boss completes a matching dungeon goal. No host/warrior roles remain; the addon is active from the first start.
- **Works solo.** Without a partner every remark is a local line and nothing is sent. New singular Flaskan lines are used when playing alone.
- **Selectable partner.** Max (Roffel) is the default. `/bh partner <name>` picks another character, `/bh partner none` turns duo features off, `/bh partner max` restores the default. Duo features (party chat humor, shared remarks, partner stats) need a party of exactly two with the chosen partner. Lines that name Max are only shown when Roffel is the partner.
- **Old data.** On first start the old LAN campaign is archived under *History*. Statistics, deaths, quests, achievements and settings are kept. Old tables stay in the save file for rollback.
- **Removed.** Campaign snapshot sync, host/warrior roles and the day toggles.

## Commands

`/bh goals`, `/bh goal add quest|dungeon <name> [level]`, `/bh goal done|remove <n>`, `/bh partner [name|max|none]`, `/bh pause` / `/bh start`, plus the existing `help status sync flaskan joke tavern complete meals reset confirm undo`.

## Verification

Offline tests: built-in solo tests, Lua 5.1 stability scenarios and a two-client simulation in 25 name/sender format combinations all pass. **Not yet verified in the live game**: two real clients, real boss events. After installing, enable `/console scriptErrors 1`, `/reload`, run Settings → Diagnostics → Solo tests, and send the Diagnostics text if a `SENDER` line shows an unexpected format.
