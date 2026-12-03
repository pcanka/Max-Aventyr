# Changelog

## Unreleased: stability review (branch `stability/architecture-review`)

Stability fixes from the [stability and performance review](docs/STABILITY_REVIEW.md). Features, dialogue, UI text, the network message format and the SavedVariables schema are unchanged. On the normal path the addon behaves identically. Only failure handling changed, plus message pacing in the cases where the server would otherwise have dropped messages (H3). Open follow-ups are in [docs/TODO.md](docs/TODO.md). The version is still 1.12.8 (see TODO L7).

### Fixed
- **C1 (Critical): Errors in the per-frame update loop no longer repeat every frame for the rest of the session.** (`src/18_Events.lua`)
  - Each periodic step now runs protected, in the same order with the same timing: dungeon popup, snapshot queue, window refresh, sync heartbeat, meal check, innkeeper timers, achievements and Flaskan timer. A failing step no longer aborts the steps after it. Previously a failing sync heartbeat meant achievements and meal reminders never ran, and a failing popup check stalled the snapshot queue.
  - Each distinct failure is passed once to WoW's error handler, with the stack of the failing call, so `/console scriptErrors 1` and BugSack still show it, as they did before.
  - Each distinct failure is written to the Diagnostics log at most every 30 s, and any failure at most every 2 s. Players see at most one chat line a minute: "Update error; see Diagnostics." This message only appears when something has gone wrong.
  - If a Flaskan remark fails, its random timer still restarts instead of retrying every frame.
- **H1 (High): A UI that fails partway through construction no longer leaves a broken window on screen.** (`src/18_Events.lua`, `src/17_UI.lua`)
  - If building the window fails, for example because the client lacks a template or API, the half-built window and minimap button are hidden and discarded.
  - Tracking, sync, dialogue and all `/bh` commands keep working without the UI.
  - Diagnostics lives in the window, so the error text is printed in chat once, and again on `/bh` or `/bh tavern`. It is also still reported as before ("Event error; see Diagnostics.").
  - A fully built window whose first refresh fails is kept, as before. To make that distinction, the first `refresh()` moved from the end of `build()` to directly after it. The call order is unchanged.
- **H3 (High): Addon messages now stay within the server's budget instead of being lost.** (`src/08_Chat.lua`, `src/18_Events.lua`, `src/16_Diagnostics.lua`)
  - Modern clients allow each prefix 10 messages, refilling at 1 per second, and reject anything over that. The addon used to ignore the rejection. On a client that enforces this limit, campaign snapshots of 15 rows or more never arrived. The host then resent them every 15 s for the whole session, and Flaskan and innkeeper messages to Roffel were lost as well. Whether WoW Forever enforces the limit is not yet verified.
  - The addon now tracks that budget itself, with a 0.1 safety margin for network jitter.
    - A message within the budget goes out at once, as before. The margin can delay one by up to 0.1 s, for example the 10th message of a one-frame burst; the addon never sends such bursts.
    - Anything else waits in a short queue (at most 40 messages) and goes out as budget returns. State and dialogue messages go before snapshot rows.
    - A message the server still rejects is retried instead of dropped.
    - Waiting messages are discarded when the group changes, so they never reach a different group.
  - What players notice: nothing for a normal campaign. Large campaigns (up to 41 rows) take up to about 40 s to sync instead of never completing. During a big sync, dialogue can arrive about a second late instead of not at all.
  - Diagnostics now shows the send budget and queue length, and the `TX` lines include the server's result code. This helps verify whether WoW Forever enforces the limit.

### Added (development only, not part of the addon package)
- **H2 (High, mitigated): Lua 5.1 compatibility guard.** `tests/test_stability.py` checks that `Core.lua` compiles under Lua 5.1 (the client's runtime, while CI uses 5.4). It also checks that only allowlisted globals are used, that no 5.2+ library calls are present, and how much room is left under the 5.1 compiler limits. Running it in CI is TODO H2-CI (needs approval).
- `tests/test_stability.py` with `tests/stability_scenarios.lua` and `tests/wow_stubs.lua`:
  - fault-containment scenarios for C1 and H1, including the error handler, the rate limiter and the `/bh` commands without a window;
  - throttle scenarios for H3, using a mock server that enforces the documented limit, optionally with network jitter. They also cover every return shape of the send API, the queue cap and group changes;
  - two control scenarios that prove the normal path is unchanged.

  On the pre-fix `Core.lua`, 29 of the checks fail and one scenario cannot run. All 58 pass now.
- Follow-up to an independent review of these fixes (see the review document): `/bh` commands without a window, error-handler forwarding, per-error rate limiting, clearing the queue on group changes, corrected wording and numbers, and stronger tests.
- `tests/run_solo_tests.py`: runs the existing built-in solo tests with the same harness as `test_logic.py`, through any Lua executable (Windows and Lua 5.1 included).
- `docs/STABILITY_REVIEW.md` (findings and comparison with Ace3, BigWigs, DBM and Questie) and `docs/TODO.md` (open items, ready for pickup).

### Closed without change
- **H4: protocol version handshake.** Won't fix (owner decision): only the two known players use the addon, so a version mismatch is very unlikely.

### Unchanged
- `test_logic.py` and `soloTests()`: not modified. All 27 built-in solo tests pass under Lua 5.1.5.
- The version number, `.toc` files, CI and release workflows, README and release notes.
