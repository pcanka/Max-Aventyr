# Max Äventyr (addon folder `Brotherhood`) – notes for AI agents and contributors

World of Warcraft **Forever** addon (Lua 5.1, Interface 16001). Daily-play adventure list, statistics, achievements,
and the fictional NPCs Bromli (innkeeper) and Flaskan (rival). Works solo or with a chosen partner (default Roffel/Max).
User-facing language: Swedish in chat and docs where the repo already uses it; addon UI text is English.

## Rules that are easy to break
- **Never edit `Core.lua` by hand.** It is generated: edit `src/*.lua`, then `python3 build.py`. CI runs `build.py --check`.
- **Module order matters.** All modules share one lexical scope and are concatenated in the order listed in `build.py` (`MODULES`).
  A function can only see locals declared *above* it; a missing forward declaration silently becomes a nil global.
- **Lua 5.1 limits** (the WoW client): max 60 upvalues per function, 200 locals per chunk. `soloTests` is close to the upvalue limit.
  No 5.2+ APIs (`table.unpack`, `//`, `goto`, ...). Python-side tests use Lua 5.1; `test_stability.py` allowlists globals.
- **No hard-coded character names** except the default partner (`DEFAULT_ROFFEL`/`DEFAULT_DRAZZO` in `src/07_PartyPrivacy.lua`).
  Names come from `identity()`; sender names are matched tolerantly (`senderRole`). Forever reports names as `Roffel Toffel`,
  `Roffel`, `Roffel-Forever` etc. depending on API and context.
- **Remarks are generated per client.** Never make a player's own remark depend on a message from the partner.
  Only the lead (`isLead()`) sends the occasional shared `F193:Party` line. Duo features need a verified group of exactly two.
- **Lines that name Max** (`Max`, `Roffel`) must stay behind `nameSet`/`lineAllowed` so they only show for Roffel.
- **Authored Flaskan lines are exact.** Do not edit user-written lines or reorder arrays (indices matter between versions).
- **SavedVariables** (`BrotherhoodDB`): schema stays 1; migrations are additive and keep old tables. Back up `WTF` before upgrading.
- **Version** lives in `src/01_Version.lua` and both `.toc` files; CI requires them to match.

## Build and test (Python 3 + a Lua 5.1 interpreter)
```bash
python3 build.py && python3 build.py --check
LUA=lua5.1 LUAC=luac5.1 python3 tests/run_solo_tests.py   # built-in soloTests()
LUA=lua5.1 LUAC=luac5.1 python3 tests/test_stability.py   # Lua 5.1 guards + fault scenarios
LUA=lua5.1 python3 tests/test_duo.py                      # two clients, name formats, solo, partner, migration
python3 test_logic.py                                     # CI entry point (Lua 5.4 via liblua5.4)
```
Without `luac` the global-allowlist and limit-headroom checks are skipped locally; CI runs them. Passing tests are **not** live
verification: the real two-client behaviour in Forever must be checked in the game (`docs/LIVE-TEST.md`).

## Workflow
- Develop on a branch, open a PR, wait for green CI. Never push to `main`.
- Private `pcanka/Brotherhood` is the development repo; `pcanka/Max-Aventyr` is the reviewed public copy that builds releases
  (`docs/PUBLISHING.md`). A release (`release/vX.Y.Z` in the public repo) needs the owner's explicit approval.
- Update `docs/RELEASE.md` and `docs/releases/RELEASE-X.Y.Z.md`, README and `docs/LIVE-TEST.md` with each version (CHANGELOG and BUGFIXES live in the private repo).
- One agent per branch; do not work on the same branch from two tools at once.
