# Offline tests

These scripts are not part of the addon package (CI zips only `Core.lua`, the `.toc` files and `README.md`). They need Python 3 and a **standalone Lua executable**, ideally **Lua 5.1**, the version the WoW client embeds.

| Script | What it checks |
| --- | --- |
| `../test_logic.py` | CI entry point. Runs the built-in solo tests through the Linux `liblua5.4` shared library. Unchanged. |
| `run_solo_tests.py` | The same built-in solo tests with the same harness, run through a Lua executable. Works on Windows and under Lua 5.1. |
| `test_stability.py` | Lua 5.1 compatibility guards and fault-containment scenarios (see below). |

```bash
# Point LUA at a Lua 5.1 interpreter (LUAC is found next to it, or set it too)
export LUA=/path/to/lua5.1           # Windows (Git Bash): LUA="C:/path/to/lua5.1.exe"
python build.py --check
python tests/run_solo_tests.py
python tests/test_stability.py
```

Both scripts accept `--core PATH` to test another `Core.lua` (for example an older build, to confirm that a new test actually catches the old defect).

## `test_stability.py`

**Lua 5.1 compatibility.** CI runs the solo tests on Lua 5.4, but the game runs Lua 5.1. Code that only works on 5.4 passes CI and then stops the whole addon from loading in game. This covers newer syntax, newer library functions, and exceeding 5.1's compiler limits (60 upvalues or 200 active locals per function). The script checks four things:

- `Core.lua` compiles under Lua 5.1.
- Every global that `Core.lua` reads or writes is on an allowlist. A misspelled local silently becomes a `nil` global and only fails when that code path runs, so the allowlist catches it early. A genuinely new WoW API must be added to `ALLOWED_READS` on purpose.
- No Lua 5.2+ library calls are used.
- It reports how much headroom is left under the 5.1 limits. `soloTests()` already uses 50 of the 60 allowed upvalues: new tests belong here, not in `soloTests()`.

**Fault-containment scenarios** (`stability_scenarios.lua`, using the WoW API mock in `wow_stubs.lua`). Each scenario runs in a fresh Lua state, with the scenario code appended to `Core.lua` so it can reach the addon's file-level locals.

| Scenario | Covers |
| --- | --- |
| `normal_session` | Control case: login, `/bh`, a minute of play with the window open, all without errors. Checks that the mock is faithful and that the normal path is unchanged. |
| `heartbeat_fault` | C1: a heartbeat step that keeps failing neither escapes the update loop nor starves later steps. |
| `corrupt_saved_value` | C1: `refresh()` and achievements fail on every run because of a corrupt saved value. The session keeps going, notices are rate-limited, and the complete window is kept. |
| `flaskan_timer_fault` | C1: a failing Flaskan remark restarts its timer instead of retrying every frame. |
| `partial_ui_build` | H1: a UI that fails partway through construction is discarded instead of failing on every refresh, event and slash command. |
| `small_campaign_timing` | H3 control case: under the server throttle, a normal 11-row snapshot goes out exactly as before (13 messages, 0.5 s apart, none rejected). |
| `throttle_budget` | H3: the largest campaign (41 rows) under the server throttle arrives complete, no send is rejected, and the heartbeat continues. |
| `throttle_retry` | H3: with a server stricter than the local budget, rejected messages are retried in order instead of lost. |

The mock server enforces the documented per-prefix throttle (`STUB.server.burst`, refilling at 1 per second of game time). Run against the pre-fix `Core.lua`, 16 of these checks fail. Run against the current one, all pass.

To add a scenario, write a function `S.<name>` in `stability_scenarios.lua` and add the name to `SCENARIOS` in `test_stability.py`. If the code under test calls a WoW API the mock lacks, add it to `wow_stubs.lua`.
