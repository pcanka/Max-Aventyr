# Stability and performance review: Max Äventyr 1.12.8

Branch `stability/architecture-review`, reviewed 2026-12-03. The question was whether the addon can survive a long Friday–Sunday session without falling over, and what to fix first.

**Ground rules.** Strict *no functionality change*: only fixes that keep behavior identical on the normal path were implemented. Anything that would change what players see or what goes over the network is listed in [TODO.md](TODO.md) as *needs approval*, even if it is High. Existing tests (`test_logic.py` and `soloTests()`) were not modified. New tests live in [`tests/`](../tests/README.md).

## Summary

| Severity | Found | Fixed now | In TODO |
| --- | --- | --- | --- |
| Critical | 1 | 1 | 0 |
| High | 4 | 2 fixed (H1, H3), 1 mitigated (H2) | 1 needs approval (H2 CI wiring). H4 closed as won't fix by the owner. |
| Medium | 9 | 0 | 9 |
| Low | 8 | 0 | 8 |

The codebase is in better shape than most hobby addons. Buffers are bounded, every wire field is validated, privacy is fail-closed, event handlers are protected, and no global variable leaks out. The one structural weakness was the per-frame update loop. It was the only entry point with no error protection, so any single unexpected value would have repeated as an error every frame for the rest of the session. That is fixed (C1). The biggest network risk was sending past the server's message budget. That is fixed too (H3), with the owner's approval.

## Architecture in brief

`build.py` concatenates 19 modules from `src/` into a single Lua chunk, `Core.lua`. All state lives in file-level locals: at most 133 are active at once in the main chunk, out of Lua 5.1's limit of 200. One hidden frame drives everything:

```
CreateFrame('Frame') ──┬─ OnEvent  → pcall(handleEvent)                        [protected before this review]
                       └─ OnUpdate → every frame                               [protected now: C1]
                             ├─ every frame: regain send budget, send waiting messages     [new: H3]
                             ├─ every 0.5 s: dungeon popup · 1 queued snapshot message if budget allows · refresh() if window open
                             ├─ every 15 s : send() heartbeat (P17 state, stats, snapshot re-queue)
                             └─ while campaign active: playtime · innkeeper timers · meal check (15 s)
                                                       achievements (15 s) · Flaskan random timer
```

- **Roles.** Drazzo (paladin) is the host and owns campaign state. Roffel (warrior) mirrors it. Identity requires both name and class to match, and party humor needs a verified two-person party (fail-closed).
- **Sync** runs over addon messages with prefix `Brotherhood111` on PARTY:
  - The host sends `P17` state and a stats line every 15 s.
  - The campaign snapshot travels as `B191`/`R191`/`E191` chunks. Each snapshot carries a serial number, is applied all-or-nothing, and is acknowledged with `A191`.
- **Dialogue** messages refer to Flaskan lines by category and index (`F193`). The partner only accepts innkeeper text that exists in its own pool (`H16`, `IL111`).
- **Persistence** is `BrotherhoodDB` (schema 1). `init()` validates and clamps every field it knows. Hand-maintained `content11x` flags reset the dialogue shuffle state.

### What is already solid (keep it)

- **Bounded memory.** The trace log is capped at 80 entries and Flaskan history at 8. The snapshot queue is replaced, never appended to, and holds at most 43 messages. Incoming snapshots hold at most 41 rows and are replaced by the next `B191`. The UI is built once, with no frame creation afterwards. Nothing grows over a session except plain counters.
- **Input validation.** Every inbound message is checked for prefix, channel, length (240 bytes or less), exact pattern and numeric ranges. Snapshots are applied atomically and only from a verified paladin.
- **Sender verification.** Only an exact name form of the verified partner is accepted, and class is checked too. This is stricter than the comparison addons below.
- **Defensive API use.** Secret values are guarded with `issecretvalue`. Event registration and send calls are wrapped in `pcall`. Group checks fail closed.
- **No accidental globals.** Static analysis with `luac5.1 -l` shows only `BrotherhoodDB` and the two slash variables are written, and every global read is a WoW or Lua API.

### Performance profile

| Cadence | Work |
| --- | --- |
| Every frame (60–144 Hz) | Roughly 9–15 cheap C API calls for identity checks (`active()`, `flaskHost()`, `peerUnit()`). On the host, one small table allocation in `innTick` (M3). Now also 2–3 protected calls (`xpcall`; C1 and H3, negligible) and no new allocations. |
| Every 0.5 s | Popup check and one queued message. With the window open: a full `refresh()`, including two `SetPortraitTexture` calls (M5). |
| Every 15 s | Heartbeat: 2 addon messages from the host and 1–2 from the partner, plus achievements, plus the meal check. |
| On change | Snapshot burst of up to 43 messages: 2 per second while budget lasts, then 1 per second (H3). |

There are no leaks, and the steady-state CPU and garbage cost is small. Performance items are therefore Medium. The real long-session risks were fault amplification (C1) and network behavior (H3). Both are fixed.

## Comparison with established addons

| Concern | Max Äventyr | Ace3 (WoWUIDev/Ace3) | BigWigs / DBM | Questie |
| --- | --- | --- | --- | --- |
| Error isolation | `pcall` around events and sends. The update loop was unprotected. Since C1 it runs under `xpcall`, and each distinct error goes once to `geterrorhandler()`, the ChatThrottleLib pattern. Event errors still go to an internal log only (M1). | CallbackHandler dispatches handlers through `securecallfunction`. ChatThrottleLib wraps sends in `xpcall(..., geterrorhandler())`. | DBM is reported to use `xpcall(v, geterrorhandler())` in `ADDON_LOADED`¹ | `pcall` around `OnCommReceived`. |
| Timers | One always-on per-frame `OnUpdate`. | AceTimer uses `C_Timer.After` with a 0.01 s minimum, drift compensation and no OnUpdate. ChatThrottleLib's frame hides itself when its queues are empty. | Scheduler-based. BigWigs debounces with `C_Timer.NewTimer`¹. | `C_Timer.After` and `C_Timer.NewTicker` stagger broadcasts. |
| Comms throttling | Before: a fixed 2 messages/s for snapshots, with the API result ignored, so throttled messages were lost. Now (H3): a budget of 10 that refills at 1 per second, with a 0.1 margin. Messages are re-queued on `AddonMessageThrottle`, and state and dialogue go before snapshot rows. | ChatThrottleLib: `MAX_CPS=800`, `BURST=4000`, `MSG_OVERHEAD=40`. Three priorities with round-robin. Maps `Enum.SendAddonMessageResult` and re-queues on `AddonMessageThrottle`. | BigWigs retries a throttled send after 3 s¹. DBM rate-limits per target (1 s) and per timer request (10 s). | AceComm on top of ChatThrottleLib. Sheds load above 15 group members. |
| Version negotiation | None. Not needed for two known players (H4 closed). | Not applicable (libraries). | BigWigs sends an integer version plus hash in `Q^`/`V^` messages and warns when out of date. DBM sends `DBMSyncProtocol` with every sync. | `commMessageVersion` with a floor comparison. Incompatible versions are dropped with a warning once per session. |
| Large state transfer | Own chunk protocol with a serial number, bounds, atomic apply and an ACK. | AceComm splits into 254-byte multipart chunks. Its spool has no timeout (an open TODO in its source). | Not applicable. | Splits quest logs into about 200-byte blocks on a ticker. |
| SavedVariables | Explicit per-field validation, plus schema 1 and ad-hoc content flags. | AceDB applies defaults and strips them at `PLAYER_LOGOUT`. It only validates profile keys. | Not reviewed. | Numbered migrations (`Migration.lua`, `migrationVersion`). |
| Sender trust | Verified partner only, with an exact name form and a class check. | Not applicable. | `Ambiguate` plus a channel filter¹. | Drops group messages from non-members. |

¹ Taken from a model summary of a large source file rather than read verbatim. Verify before relying on it. Everything else was read from source.

**What this means for Max Äventyr.** Its validation and trust model are at least as strict as the established addons. Its gaps are the ones those addons solved years ago:

- **Error containment in the update loop.** Fixed in C1.
- **Respecting the server's message budget.** Fixed in H3, following ChatThrottleLib's design.
- **Protocol version negotiation.** Not needed for this two-player addon (H4 closed).
- **Timers instead of an always-on frame.** L5, using AceTimer's design.

Sources: [ChatThrottleLib.lua](https://github.com/WoWUIDev/Ace3/blob/master/AceComm-3.0/ChatThrottleLib.lua), [AceComm-3.0.lua](https://github.com/WoWUIDev/Ace3/blob/master/AceComm-3.0/AceComm-3.0.lua), [CallbackHandler-1.0.lua](https://github.com/WoWUIDev/Ace3/blob/master/CallbackHandler-1.0/CallbackHandler-1.0.lua), [AceTimer-3.0.lua](https://github.com/WoWUIDev/Ace3/blob/master/AceTimer-3.0/AceTimer-3.0.lua), [AceDB-3.0.lua](https://github.com/WoWUIDev/Ace3/blob/master/AceDB-3.0/AceDB-3.0.lua), [BigWigs Loader.lua](https://github.com/BigWigsMods/BigWigs/blob/master/Loader.lua), [DBM-Core.lua](https://github.com/DeadlyBossMods/DeadlyBossMods/blob/master/DBM-Core/DBM-Core.lua), [QuestieComms.lua](https://github.com/Questie/Questie/blob/master/Modules/Network/QuestieComms.lua), [Questie Migration.lua](https://github.com/Questie/Questie/blob/master/Modules/Migration.lua), and the [Warcraft Wiki page for C_ChatInfo.SendAddonMessage](https://warcraft.wiki.gg/wiki/API_C_ChatInfo.SendAddonMessage) (throttle rules and result codes).

## Findings

Severity scale:

- **Critical:** a single fault takes the addon, or the player's frame rate, down for the rest of the session.
- **High:** a realistic condition breaks a subsystem or stalls sync for the session, or a gap lets a regression that breaks loading ship unnoticed.
- **Medium:** degrades performance, diagnosability or accuracy, or needs unusual data to trigger.
- **Low:** hygiene and maintainability.

### Critical

**C1: The per-frame update loop had no error containment.** Status: **fixed**.
`src/18_Events.lua`, the `OnUpdate` handler. `OnEvent` was wrapped in `pcall`, but `OnUpdate`, which runs every frame for the whole session, was not. Any error in its work raised a Lua error every frame or every tick for the rest of the session. That work includes the dungeon popup, the snapshot queue, `refresh()`, `send()`, meals, the innkeeper, achievements and Flaskan. The README itself asks players to enable `scriptErrors`. Each error also aborted the rest of that frame's steps:

- A failing `send()` meant achievements and meal reminders never ran, because they only run on the heartbeat frame.
- A failing popup check stalled the snapshot queue.
- A failing Flaskan remark never reset its timer, so it retried every frame.

Plausible triggers include an unexpected API return on the not-yet-verified WoW Forever client, or a corrupt saved value. **Fix:** each step runs protected (`xpcall`), in the same order with the same timing.
- **WoW's error handler.** Each distinct error goes there once, with the stack of the failing call, so `scriptErrors` and BugSack still show it, as they did before.
- **Diagnostics log.** Each distinct error is logged at most every 30 s, and any error at most every 2 s, so no error is starved by others.
- **Chat.** The notice "Update error; see Diagnostics." appears at most once a minute.
- **Flaskan.** The timer restarts even when a remark fails.

### High

**H1: A UI that fails partway through construction survives as a broken window.** Status: **fixed**.
`src/17_UI.lua` `build()` and `src/18_Events.lua` `PLAYER_LOGIN`. `build()` assigns `ui` first and hides the window last. If any widget call failed in between (a missing template or API on the client), the half-built window stayed visible. The update loop then called `refresh()` on it every 0.5 s, and every event's `update()` failed on missing fields, so tracking events reported an error each time. **Fix:** `buildSafely()` discards a window whose construction failed: it hides the frame and launcher and sets `ui=nil`.
- **Reporting.** Diagnostics lives in that window, so the error text is printed in chat once, and again when the player types `/bh` or `/bh tavern`. The error is then re-raised, so it is also reported as before.
- **What keeps working.** Tracking, sync, dialogue and every other `/bh` command work without the UI.
- **Complete windows are kept.** A fully built window whose first `refresh()` fails is kept, as before. To support that, the first `refresh()` moved from the end of `build()` into `buildSafely()`, with the same call order.

**H2: Nothing tests the game's Lua 5.1.** Status: **mitigated**, with CI wiring in TODO (needs approval).
`.github/workflows/ci.yml` and `test_logic.py`. CI runs the tests on Lua 5.4, while the client embeds Lua 5.1. On 5.4, functions can have up to 255 upvalues, and newer syntax and library functions exist. `soloTests()` already uses **50 of Lua 5.1's 60 upvalues**. A few more test lines there, or one 5.4-only construct, would make `Core.lua` fail to compile in game, so the addon would not load at all, while CI stayed green. **Mitigation:** `tests/test_stability.py` checks four things: it compiles under 5.1, uses only allowlisted globals (which catches typos that become nil globals), contains no 5.2+ library calls, and stays within the compiler limits. `tests/run_solo_tests.py` runs the existing suite under 5.1. Wiring these into CI is in the TODO list.

**H3: Sends ignore the per-prefix throttle and the API result, so snapshot sync can livelock.** Status: **fixed** (approved by the owner, 2026-12-03).
`flaskSend()` in `src/08_Chat.lua` and `send()` in `src/13_Sync.lua:8-20`.

- **The documented throttle.** Modern clients (retail since 10.2.7, Classic since 4.4.0) give each prefix **10 messages, refilling at 1 per second**. When that runs out, `SendAddonMessage` returns `AddonMessageThrottle` and the message is not sent.
- **The addon ignores the result.** `flaskSend` logs only `pcall`'s success flag, so throttled messages vanish, and the Diagnostics log still says `true`.
- **The snapshot burst exceeds the budget.** A snapshot sends n+2 messages, one every 0.5 s, right after the heartbeat has used 2 messages of the budget. From **15 rows** on (the 11 base missions plus 4 extra missions), the last messages are rejected, and any dialogue traffic in the same window makes it worse. The receiver then rejects the incomplete snapshot and never sends an ACK.
- **The result is a livelock.** The host re-sends the whole snapshot every 15 s for the rest of the session. That traffic also starves Flaskan whispers and innkeeper relays to Roffel, which use the same prefix.
- **The same loop runs whenever no ACK can arrive:** the partner lacks the addon, runs a different version, or fails the identity check (Roffel's name format is not yet live-verified).

Whether WoW Forever enforces this throttle is unverified.

**Fix** (`src/08_Chat.lua`, `src/18_Events.lua`, plus a Diagnostics line in `src/16_Diagnostics.lua`):
- **Local budget.** The addon tracks the same budget as the server: 10 messages, refilling at 1 per second. A message needs 1.1 of budget, leaving 0.1 as a margin for clock jitter.
- **Normal case unchanged.** A message within the budget goes out at once, as before. The 0.1 margin can delay a message the server would just have accepted by up to 0.1 s, for example the 10th message of a burst sent in a single frame. The addon never sends such bursts.
- **Group changes.** Waiting messages are discarded when the group changes, like the snapshot queue, so they never reach a different group.
- **Over budget.** A message waits in a short first-in-first-out queue (at most 40 entries) that empties as budget returns. Snapshot rows only go out when nothing else is waiting.
- **Server says no.** If the server still returns `AddonMessageThrottle`, the message goes back to the front of the queue instead of being lost.
- **Diagnostics.** The `TX` trace now shows the send result code, and Diagnostics shows the current budget and queue length.

**What players notice:**
- **Normal 11-row campaign:** the snapshot goes out at exactly the same pace as before (checked by a control scenario).
- **Larger campaigns:** the snapshot takes longer, up to about 40 s for 41 rows, but now arrives complete.
- **Busy moments:** dialogue may be delayed by about a second rather than lost.

The resend of snapshots that are never acknowledged remains as L8 (needs approval). It now stays within budget.

**H4: No protocol version negotiation.** Status: **closed, won't fix** (owner decision, 2026-12-03).
Dialogue is sent as a category plus a numeric index (`F193`), and snapshots assume identical base missions. With mismatched builds the partner would show the wrong Flaskan line or nothing at all, or keep rejecting snapshots. Only the two known players use the addon, and the README requires both to run the same release, so a mismatch is very unlikely. A handshake is not worth the extra protocol.

### Medium and Low

All Medium and Low findings (M1–M9, L1–L8) are written up in [TODO.md](TODO.md) with location, impact, proposed fix and acceptance criteria. In short:

| ID | Sev. | Finding | Approval |
| --- | --- | --- | --- |
| M1 | Medium | Caught errors are invisible to standard tooling (BugSack) and pushed out of the 80-entry Diagnostics log within minutes by RX/TX traffic | needed |
| M2 | Medium | Event-handler failures print "Event error; see Diagnostics." on every failing event, with no rate limit | not needed |
| M3 | Medium | `innTick` allocates a new table every frame on the host | not needed |
| M4 | Medium | Identity checks make about 9–15 WoW API calls every frame; could be cached per roster change | not needed |
| M5 | Medium | `refresh()` every 0.5 s while open re-renders both 3D portraits; `update()` also refreshes the hidden window on every event | not needed |
| M6 | Medium | Persisted shuffle bags are used without bounds checks, so a downgrade or a forgotten `content11x` bump breaks the innkeeper permanently | not needed |
| M7 | Medium | `startLevel`, `innLast` and `meals.*` are not type-checked in `init()`; a corrupt value keeps a subsystem failing | not needed |
| M8 | Medium | Roffel stops counting deaths and quests for up to 15 s after every `GROUP_ROSTER_UPDATE` or `/reload` | needed |
| M9 | Medium | Sync traffic still goes to PARTY in groups larger than two (README limitation) | needed |
| L1 | Low | Dense formatting (lines up to 2,800 characters) makes review and diffs error-prone | not needed |
| L2 | Low | `build.py` doesn't check that each module ends with a newline | not needed |
| L3 | Low | Dead or legacy state: `tavernElapsed`, `lastInn`, `T191`, `db.timers.tavern` | not needed |
| L4 | Low | `/bh status` calls `GetBuildInfo()` without a guard | not needed |
| L5 | Low | Always-on OnUpdate instead of timers (the AceTimer and ChatThrottleLib pattern) | not needed |
| L6 | Low | Hand-maintained `content11x` flags instead of numbered migrations (Questie pattern) | not needed |
| L7 | Low | This build still reports v1.12.8 even though `Core.lua` differs from the published prerelease | owner decision |
| L8 | Low | Unacknowledged snapshots are still resent every 15 s (now within budget) | needed |

## Independent review of the fixes

A second agent reviewed the fixes on 2026-12-03, without trusting this document. It compared the old and new code over an hour-long simulated session at two frame rates, and found the normal path identical: sent messages and timing, chat output, counters and the random-number sequence all matched. It also confirmed the test counts and compiler-limit numbers. Its findings, all fixed on this branch:

| Severity | Finding | Fix |
| --- | --- | --- |
| Medium | After a failed window build, every `/bh` command was silently ignored, and the "see Diagnostics" hint pointed to a window that no longer existed. | All commands work without the window, and the window commands print the build error. |
| Medium | C1 hid update-loop errors from WoW's error handler, so `scriptErrors` and BugSack no longer saw them. | Each distinct error goes once to `geterrorhandler()`, from inside `xpcall`, so the stack is the real one. |
| Low | Waiting messages survived a group change and could reach a larger group. The receiver still blocked them, because it checks the party. | The queue is cleared on `GROUP_ROSTER_UPDATE`. |
| Low | With three or more errors in every frame, the rate limiter starved one of them, and error lines crowded out the log. | Rate limiting is per error: each at most every 30 s, any at most every 2 s. |
| Low | "Anything the server would accept goes out exactly as before" overstated it, because of the 0.1 margin. | Reworded everywhere. A scenario now pins the actual behavior. |
| Nit | Stale numbers in this document, and tests that missed these cases. | Corrected. New scenarios cover each finding and the API's return shapes. A jitter scenario fails if the margin is removed. |

## Changelog

See [CHANGELOG.md](../CHANGELOG.md). Fixed: **C1**, **H1** and **H3**. Mitigated: **H2** (offline Lua 5.1 guard). Closed: **H4** (won't fix).

## Verification

| Check | Result |
| --- | --- |
| `python build.py --check` | PASS: `Core.lua` matches the sources byte-for-byte |
| Existing solo tests under Lua 5.1.5 (`tests/run_solo_tests.py`, same harness as `test_logic.py`) | PASS, 27 of 27, before and after the changes |
| `tests/test_stability.py` under Lua 5.1.5 | PASS, 58 of 58 checks |
| Same suite against the pre-fix `Core.lua` (`--core`) | 29 checks FAIL, and the `fault_rate_limit` scenario cannot run, because the code it tests did not exist. For example, 33 messages are rejected and the snapshot breaks at row 15. Both control scenarios (`normal_session`, `small_campaign_timing`) pass on both versions. |
| Same suite against this branch before the independent review's fixes | 9 checks FAIL, one or more for each of the review's findings |
| Lua 5.1 headroom after the changes | 50/60 upvalues (`soloTests`), at most 133/200 locals active at once (main chunk), 137/250 registers |

**Not verified here:**

- **`python3 test_logic.py` itself.** It needs Linux `liblua5.4`, which isn't installed on this machine. CI runs it. The Lua code added here uses only constructs common to 5.1 and 5.4.
- **The WoW Forever client.** Before publishing, follow the README's in-game check: `/console scriptErrors 1`, `/reload`, then Settings → Diagnostics → Solo tests, followed by a live two-client session.
