# Brotherhood v1.12.3 – Forever Identity & Flaskan Dialogue Refresh

**Status:** Release candidate for LAN on Friday 4 December 2026.

## Fixed and improved
- Verified Drazzo input: UnitName = `Drazzo Oathkeeper`, UnitFullName = `Drazzo`, `Oathkeeper`. Identity now checks exact first name and correct class, cross-validating display name and surname.
- Simulated Roffel Toffel (Warrior) uses the same mechanism. Real Roffel API data and actual addon sender format remain unknown until LAN.
- Peer sender validation accepts only exact peer name variants, still guarded by party/class identity checks.
- Five user-authored Warrior lines and the exact line `Ge upp` in paladin, warrior and shared party pools.
- Replaced 15 repetitive generated lines and added 33 individually composed lines, while preserving all user-authored text.
- Mission level text now uses [Lv 32+] instead of a tilde incorrectly rendered by the Forever font.
- No changes to SavedVariables, addon sync message schemas or dungeon event logic.

## Install / smoke test
1. Copy your WoW `WTF` folder before replacing anything.
2. Close WoW. Install matching Core.lua, Brotherhood.toc and Brotherhood_Camelot.toc under Interface/AddOns/Brotherhood.
3. Enable Lua error reporting (`/console scriptErrors 1`) and `/reload`.
4. Check Drazzo's host state in Settings / Diagnostics, campaign start/pause, quest level text, /bh flaskan, and persistence after reload.
5. On LAN, surprise Max with Roffel's package. Both PCs must have v1.12.3. Only then test party sync and actual peer sender format.
6. Keep your v1.12.2 directory as rollback, but note that v1.12.2 has a known Forever host identity defect.

Automated tests cannot validate actual WoW Forever event delivery, sender forms, UI or persistence. Related: #4, #5, #6.
