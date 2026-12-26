# v1.9.1 audit disposition

Code changes are not equivalent to live verification.

| ID | Status |
|---|---|
| BH-01 | Mitigated: 15s heartbeat; snapshot queue at 2 messages/s; unchanged acknowledged route not resent. |
| BH-02 | Implemented complete snapshot, ACK, retry; no live packet-loss test. |
| BH-03 | Complete snapshot replaces extras; live reset test pending. |
| BH-04 | Fixed permanent host and warrior waiting; isolated host test passed. |
| BH-05 | Extra replacement writes actual extra entry; isolated data test passed, UI click untested. |
| BH-06 | Campaign edit guards added. |
| BH-07 | Warrior break request added; delivery unverified. |
| BH-08 | UI refresh twice per second when visible. |
| BH-09 | Partial validation of route, extras, numeric values and position; malformed bags and other fields still possible. |
| BH-10 | Open: party1 statistics and class-based trust; use duo only. |
| BH-11 | Platform limitation: local pause cannot suppress real party chat. |
| BH-12 | Chat mode included in host heartbeat. |
| BH-13 | Achievement check after snapshot application. |
| BH-14 | Partial reset of runtime state; full reset regression pending. |
| BH-15 | Legacy API fallback and API/event diagnostics; Forever support unverified. |
| BH-16 | Open: manual/automatic double counting; avoid manual increment if automatic event counted. |
| BH-17 | Platform limitation: normal logout writes SavedVariables; crashes may lose changes. |
| BH-18 | Open: live UI layout test. |
| BH-19 | Open: approximate dungeon levels. |
| BH-20 | Documentation supplemented; older historical instructions may remain. |

## Diagnostics scope
API presence and event registration are not proof that events fire. Sync button initiates sync, not an automatic end-to-end pass. Copy report after waiting. Only event handler errors are caught; use /console scriptErrors 1 for other Lua errors. No automatic disk write or full persistence test. No live client available. Test both clients, pause/resume, logout/relogin, add/replace/skip/reset, NPC chat and dungeon counters before LAN. Back up WTF first.


## v1.13.0 disposition (code changes are not live verification)

| ID | Status |
|---|---|
| BH-10 | Fixed in code: duo only after verified group of two and chosen partner; tolerant sender matching. Live test pending. |
| BH-21 | New, fixed in code: Flaskan lines reached only Drazzo because addon-message-only delivery depended on strict sender/name matching. Reproduced with a two-client simulation, now 25/25 format combinations pass. Live test pending. |
| BH-04, BH-07, BH-12 | Obsolete: host/warrior roles and snapshot sync removed. |
| BH-02, BH-03, BH-05, BH-06, BH-13 | Obsolete: campaign snapshot, extras and skip removed. |
| BH-16 | Open: manual/automatic double counting remains. |
| BH-19 | Obsolete: goals are user-defined; suggestions are approximate. |
