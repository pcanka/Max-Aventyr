# Max Äventyr v1.12.10 – LAN Party Identity Hotfix

**Current public testing prerelease. Both players must install v1.12.10.**

This hotfix addresses a real Forever client issue: on Roffel's computer, `UnitName("player")` and the first return value of `UnitFullName("player")` both reported `Roffel Toffel`. Previous code expected `UnitFullName` to return separate `Roffel` and `Toffel` values, so party recognition failed and campaign sync and Flaskan manual requests did not work on Max's client.

Both exact known full-name and split-name forms now work for Drazzo (Paladin) and Roffel (Warrior), with strict class checks and safe sender matching. New Lua 5.1 regression test reproduces observed name forms, validates the host-status handshake and confirms Max's `Taunt me, Flaskan` request is emitted.

The campaign save format and data, dialogues, achievements, and mission logic are unchanged. v1.12.9's sync hardening is retained. Live two-client testing is still required.

**Install:** Close both WoW clients, back up `WTF`, and replace `Interface/AddOns/Brotherhood` on BOTH computers using `Brotherhood-v1.12.10.zip`. Keep the folder named `Brotherhood`. **Do not reset or delete SavedVariables**. Never mix v1.12.9 and v1.12.10.

After joining a party containing only Drazzo and Roffel, run `/reload`, then `/bh sync` on both clients. In Settings → Diagnostics confirm `Party chat allowed: true`, `Peer addon version: 1.12.10`, `Version compatible: true`. After Drazzo starts the campaign, Roffel should show `Host status received: true` and `Active: true`. Test `/bh flaskan` on Roffel.
