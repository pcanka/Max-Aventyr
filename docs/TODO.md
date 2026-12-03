# Stability TODO

Open items from the [stability and performance review](STABILITY_REVIEW.md) (2026-12-03). Critical and High items that keep behavior identical are already fixed (see [CHANGELOG.md](../CHANGELOG.md)). This list holds:

- the **Medium** and **Low** items;
- the **High** items whose fix would change what players see or what goes over the network. These are marked **needs approval**.

## Rules for picking up an item

1. **Approval.** Items marked **needs approval** change visible behavior or the wire protocol. Don't start them until the owner says yes. Items marked **not needed** must keep behavior identical for valid data. Only error paths and performance may change.
2. **Edit `src/`, never `Core.lua` directly.** Rebuild with `python build.py`, and commit `Core.lua` together with the source change.
3. **Don't modify existing tests** (`test_logic.py`, `soloTests()` in `src/16_Diagnostics.lua`) to make them pass. Put new tests in `tests/` (see [tests/README.md](../tests/README.md)). Don't add tests to `soloTests()`: it already uses 50 of Lua 5.1's 60 upvalues.
4. **Stay compatible with Lua 5.1**, the client's runtime. If you touch the wire format, remember that both players must run the same build.
5. **Definition of done:** all of these pass with Lua 5.1 (`LUA=/path/to/lua5.1`):
   - `python build.py --check`
   - `python tests/run_solo_tests.py`
   - `python tests/test_stability.py`
   - `python3 test_logic.py` (in CI, or on Linux with `liblua5.4`)

   Then add a regression test that fails before your change and passes after it (check with `--core <old Core.lua>`). Finally, update [STABILITY_REVIEW.md](STABILITY_REVIEW.md), this file and [CHANGELOG.md](../CHANGELOG.md).

Line numbers refer to `src/` as of commit `stability/architecture-review`.

---

## High: needs approval

### H2-CI: Run the Lua 5.1 guard and the stability tests in CI
- **Severity:** High (follow-up to H2) · **Approval:** needed (changes the CI and release workflows) · **Where:** `.github/workflows/ci.yml`, `.github/workflows/release.yml`
- **Problem:** CI only runs `test_logic.py` on Lua 5.4. `tests/test_stability.py` (which checks Lua 5.1 compile, the global allowlist, 5.2+ API calls and limit headroom) and `tests/run_solo_tests.py` only run when someone starts them by hand. A change that compiles on 5.4 but not on 5.1 could still be released and stop the addon from loading in game.
- **Proposed fix:** In both workflows, `sudo apt-get install -y lua5.1` (the package provides `lua5.1` and `luac5.1`), then run `LUA=lua5.1 LUAC=luac5.1 python3 tests/run_solo_tests.py` and `... python3 tests/test_stability.py` next to the existing steps. Keep the existing steps unchanged.
- **Acceptance:** CI fails when `Core.lua` contains, say, `local x = 7 // 2` or a misspelled global. It passes on the current tree.

### H3: Respect the addon-message throttle and stop the snapshot resend loop
- **Severity:** High · **Approval:** needed (changes message pacing, retries and what Diagnostics shows) · **Where:** `src/08_Chat.lua:5-9` (`flaskSend`), `src/13_Sync.lua:8-20` (`send`, re-queue condition at line 13), `src/18_Events.lua:21` (queue drain)
- **Problem:**
  - **The throttle.** Modern clients give each prefix 10 messages, refilling at 1 per second (Warcraft Wiki, `C_ChatInfo.SendAddonMessage`). An over-budget send returns `Enum.SendAddonMessageResult.AddonMessageThrottle` (3) and the message is not sent.
  - **The addon loses those messages.** `flaskSend` ignores the return value, so throttled messages are lost, and its trace logs `pcall`'s success flag rather than the result.
  - **The snapshot exceeds the budget.** It sends n+2 messages, one every 0.5 s, right after the heartbeat has used 2 messages. From **15 rows** (11 base missions plus 4 extras) the tail is rejected. The partner discards the incomplete snapshot and never sends an ACK. The host then re-queues the full snapshot on every 15 s heartbeat for the rest of the session. That keeps the prefix budget exhausted, so Flaskan whispers (`F193`) and innkeeper relays to Roffel are dropped too.
  - **Other triggers.** The same endless resend happens whenever no ACK can arrive: the partner has no addon, a different version (see H4), or fails identity verification.
  - **Unverified.** It is not confirmed that WoW Forever enforces this throttle. Check it in game first (Diagnostics shows the `TX` lines).
- **Proposed fix:**
  1. Read the send result. Current clients return the enum, and some return it as the last value, so use `select(-1, ...)`. Older clients return a boolean. Log the result in the `TX` trace.
  2. Keep a small budget so the addon never sends more than the server allows, modelled on ChatThrottleLib (`MAX_CPS`, `BURST`, priorities). Alternatively, embed ChatThrottleLib itself. On `AddonMessageThrottle`, keep the message at the head of the queue and retry later instead of dropping it.
  3. Back off unacknowledged snapshots, for example doubling the resend interval up to 5 minutes and resetting on ACK, a key change or a roster change.
  4. Optional: send the heartbeat state (`P17`) at NORMAL priority and the snapshot as BULK.
- **Acceptance:**
  - Under a stub that enforces 10 messages plus 1 per second, a 41-row snapshot completes and is acknowledged.
  - With no partner reply, traffic falls below 1 message per minute after back-off.
  - No message is lost because of a throttle result.
  - Existing tests still pass.

### H4: Protocol version handshake
- **Severity:** High · **Approval:** needed (new wire message plus a visible warning). The README already plans this for v1.12.9. · **Where:** `src/10_Flaskan.lua:87,102-103` (index-based `F193`), `src/13_Sync.lua` (snapshot assumes identical base missions), `src/01_Version.lua`
- **Problem:** Flaskan lines travel as category plus index, and snapshots assume the same base mission list. With mismatched builds the partner silently shows the wrong line or nothing, or rejects every snapshot, which also feeds H3's resend loop. Neither player gets any hint.
- **Proposed fix:** Add a protocol number, separate from the display version, to the heartbeat. Use a new optional message (for example `V1:<protocol>:<version>`) so older builds simply ignore it, the way BigWigs uses `Q^`/`V^` and Questie floors `commMessageVersion`. On a mismatch:
  - show one local warning per session, naming both versions;
  - stop sending index-based dialogue and snapshots to that partner;
  - show the state in `/bh status` and in Diagnostics.
- **Acceptance:**
  - Two simulated clients on different protocol numbers each print exactly one warning per session and exchange no `F193`/`R191` messages.
  - Same-version clients behave exactly as today.

---

## Medium

### M1: Caught errors are invisible to error tools and disappear from Diagnostics
- **Approval:** needed (Diagnostics output and error reporting change) · **Where:** `src/08_Chat.lua:3` (`trace`, 80-entry ring), `src/16_Diagnostics.lua:131`, `src/18_Events.lua:85` (OnEvent catch), `src/18_Events.lua` `fault()`
- **Problem:** Caught errors only go to the trace ring. They share it with every RX/TX line, and a normal 15 s sync exchange adds several lines, so an error is pushed out within minutes. Players asked to "see Diagnostics" usually find nothing. Error tools such as BugSack/!BugGrabber never see these errors either.
- **Proposed fix:** Keep a separate bounded error ring (for example the 20 most recent errors, each with a count and the playtime when first seen). Show it at the top of Diagnostics. Optionally also forward each distinct error once to `geterrorhandler()`, which is what ChatThrottleLib and DBM do.
- **Acceptance:** an error from 30 minutes ago, followed by heavy sync traffic, is still listed in Diagnostics.

### M2: Event errors print a chat line on every failing event
- **Approval:** not needed (error path only) · **Where:** `src/18_Events.lua:85`
- **Problem:** A persistent fault in `update()` (for example `refresh()`) prints "Event error; see Diagnostics." on every event that reaches it: zone changes, deaths, levels, roster updates and so on.
- **Proposed fix:** Route the event catch through the same `fault()` rate limiter the update loop uses (move `fault` above both handlers). Keep the existing message text.
- **Acceptance:** a scenario that fires 100 failing events in 10 s prints at most one notice. The first error is still traced.

### M3: `innTick` allocates a new table every frame
- **Approval:** not needed · **Where:** `src/09_Tavern.lua:13`
- **Problem:** `for _,kind in ipairs({'reminder','water','ale','general'})` builds a new table each call. That happens every frame on the host while the campaign is active: about 1 allocation per frame, which turns into constant garbage-collector work over a long session.
- **Proposed fix:** Hoist it to a file-level constant (for example `local innKinds={'reminder','water','ale','general'}`). Keep the same order, so the order of random-number draws doesn't change. Check the upvalue and local headroom afterwards with `test_stability.py`.
- **Acceptance:** identical behavior. `collectgarbage('count')` stays flat over 10,000 simulated `innTick` calls.

### M4: Identity is recomputed with WoW API calls every frame
- **Approval:** not needed (must give identical results) · **Where:** `src/08_Chat.lua:4` (`active`), `src/07_PartyPrivacy.lua:11-16,33-37` (`identity`, `flaskHost`, `peerUnit`)
- **Problem:** `active()` and `flaskHost()` run `UnitName`, `UnitFullName` and `UnitClass` several times per frame. On Roffel's side, `peerUnit()` also scans party1–party4. That's roughly 9–15 C calls per frame for values that only change when the roster changes.
- **Proposed fix:** Cache the player identity and the peer unit, and invalidate the cache on `GROUP_ROSTER_UPDATE`, `UNIT_NAME_UPDATE` and `PLAYER_ENTERING_WORLD`. Keep the fail-closed semantics: no cache entry means not verified. Solo mode must bypass the cache.
- **Acceptance:** all privacy tests still pass. A scenario that switches roster and names mid-session never uses a stale identity. Per-frame API call count is 0 in steady state.
- **Risk:** stale-cache bugs would weaken the privacy checks. Do it only together with in-game verification.

### M5: Window refresh re-renders portraits every 0.5 s and runs while hidden
- **Approval:** not needed (output must stay identical) · **Where:** `src/18_Events.lua:21`, `src/14_UIRefresh.lua:9`, `src/15_RuntimeState.lua:1`
- **Problem:** While the window is open, `refresh()` runs every 0.5 s and calls `SetPortraitTexture` for both portraits, which renders a 3D model to a texture, and rebuilds every string. `update()` also calls `refresh()` on every event even when the window is hidden.
- **Proposed fix:** Update portraits only when the unit changes (`UNIT_PORTRAIT_UPDATE`, or a roster change). Skip the full refresh while hidden, but still update the minimap launcher, which `refresh()` also desaturates (`src/14_UIRefresh.lua:24`). When the window is shown, refresh it once.
- **Acceptance:** the visible output is unchanged in the `normal_session` scenario. The launcher state stays correct while the window is hidden.

### M6: Persisted shuffle bags are trusted without bounds checks
- **Approval:** not needed (identical for valid data) · **Where:** `src/04_TavernDialogue.lua:15-25` (`pickJoke`), `src/10_Flaskan.lua:49-73` (`flaskPick`), `src/11_Persistence.lua:5,8,15`
- **Problem:** `db.jokeBags` and `db.flaskBags` store line indexes in SavedVariables. They are reset only by hand-maintained `content11x` flags. Two cases leave out-of-range indexes behind: a downgrade, or a future content change that shrinks a pool without bumping the flag. `pickJoke` then calls `pool[bag[i]]:match(...)` on `nil` and fails before it removes the entry, so that innkeeper category errors on every call, across sessions, until a reset. `flaskPick` tolerates bad indexes, but it then sends a line index that doesn't exist.
- **Proposed fix:** Before using a bag, drop entries that aren't integers in `1..#pool`, and rebuild the bag if it ends up empty. Apply the same check to `lastJoke` and `flaskLast`.
- **Acceptance:** with `db.jokeBags.general={999,1}`, `pickJoke('general')` returns a valid line and never raises an error. Bags with valid data produce the same sequence as before (same RNG draws).

### M7: Some saved fields are not type-checked in `init()`
- **Approval:** not needed (identical for valid data) · **Where:** `src/11_Persistence.lua:11` (`startLevel`), `db.innLast` (unchecked; used by `refresh()`), `db.meals.lunch` and `db.meals.dinner` (unchecked; used in arithmetic at `src/09_Tavern.lua:24`)
- **Problem:** A corrupt or hand-edited value makes `achievements()`, `refresh()` or `mealTick()` fail on every run. Since C1 the session survives this, but the subsystem stays broken. The `corrupt_saved_value` scenario reproduces it with `startLevel='corrupt'`.
- **Proposed fix:** In `init()`:
  - `startLevel` must be a number from 1 to 60, otherwise `nil`;
  - `innLast` must be a string, otherwise `nil`;
  - each meal time must be a number from 0 to 1439, otherwise `nil` (so the default applies).
- **Acceptance:** a scenario with these corrupt values logs in, refreshes and runs a heartbeat without any error. Valid saves load unchanged.

### M8: Roffel stops counting for up to 15 s after a roster update or `/reload`
- **Approval:** needed (changes counting behavior and message timing) · **Where:** `src/18_Events.lua:63` (resets `receivedHost`), `src/08_Chat.lua:4` (`active()` requires `receivedHost`), `src/13_Sync.lua:18` (`P17:Q` only on the 15 s heartbeat)
- **Problem:** After any `GROUP_ROSTER_UPDATE`, or after login or `/reload`, Roffel's `active()` stays false until the next host heartbeat, which can be up to 15 s away. Deaths, quests and level-ups in that window are not counted, and Flaskan and innkeeper requests are dropped.
- **Proposed fix:** Send `P17:Q` immediately after a roster change and after login (rate-limited). Optionally keep the last known host state for a short grace period, until the host confirms or denies it.
- **Acceptance:** in a two-client simulation, a quest turned in by Roffel 1 s after a roster update is counted.

### M9: Sync traffic is sent in groups larger than two
- **Approval:** needed (changes what goes over the network). This limitation is already listed in the README. · **Where:** `src/08_Chat.lua:7`, `src/13_Sync.lua:9`
- **Problem:** `flaskSend` and `send()` only refuse raids. In a 3–5 player party, heartbeat, snapshot and dialogue messages go to everyone's client.
- **Proposed fix:** Send technical messages only when the verified pair is the whole group, using the same `partyChatAllowed()`-style check. Alternatively, use WHISPER to the verified partner, which also falls outside the instance throttle.
- **Acceptance:** with `GetNumGroupMembers()==3`, no addon messages are sent. With 2 members, the traffic is identical to today.

---

## Low

### L1: Dense formatting
- **Approval:** not needed · **Where:** all of `src/`, in particular `src/14_UIRefresh.lua`, `src/17_UI.lua`, `src/11_Persistence.lua:5`, and the dialogue tables
- **Problem:** Many statements per line, and lines up to 2,800 characters. Reviews and diffs are hard to read, and a misplaced `end` is easy to miss.
- **Proposed fix:** Reformat one module at a time, with no logic change. Verify by comparing `luac5.1 -l` listings with line information stripped, and by running all tests.
- **Acceptance:** identical bytecode apart from line numbers. All tests pass.

### L2: `build.py` doesn't check module boundaries
- **Approval:** not needed · **Where:** `build.py:8`
- **Problem:** Modules are concatenated with no separator. A module that loses its trailing newline would merge its last line with the next module's first line. For example, a trailing `-- comment` would silently comment out the next module's first statement. All modules end with a newline today.
- **Proposed fix:** Fail the build if any module doesn't end with `\n`. Don't insert separators, because that would change `Core.lua`'s bytes.
- **Acceptance:** removing the final newline from a module makes `python build.py` fail with a clear message.

### L3: Dead and legacy state
- **Approval:** not needed · **Where:** `src/04_TavernDialogue.lua:1` (`tavernElapsed`, only ever reset), `src/09_Tavern.lua:1` (`lastInn`, never read), `src/18_Events.lua:67` (`T191` only resets `tavernElapsed`), `src/15_RuntimeState.lua:7` (`db.timers.tavern` is persisted)
- **Proposed fix:** Remove them. Keep ignoring `T191` silently: drop the handler body but make sure an incoming `T191` still returns early and isn't parsed as stats. That frees 2 file-level locals.
- **Acceptance:** all tests pass, and an incoming `T191` has no effect.

### L4: `/bh status` calls `GetBuildInfo()` without a guard
- **Approval:** not needed · **Where:** `src/18_Events.lua:102`
- **Proposed fix:** Use `if GetBuildInfo then ... end`, as Diagnostics does.

### L5: An always-on per-frame loop instead of timers
- **Approval:** not needed if all timings are kept · **Where:** `src/18_Events.lua:19-38`
- **Problem:** Everything runs from one `OnUpdate` that fires every frame, even while the campaign is paused, the player is solo, or a loading screen is up. AceTimer uses `C_Timer.After` instead, and ChatThrottleLib hides its frame when idle.
- **Proposed fix:** Move the 0.5 s and 15 s cadences to `C_Timer.NewTicker`, when it is available, with an OnUpdate fallback. Accrue playtime from `GetTime()` differences. Do this together with M3 and M4, otherwise the gain is small.
- **Acceptance:** the same cadences, verified by the scenarios. No per-frame work while idle.

### L6: Hand-maintained content flags instead of numbered migrations
- **Approval:** not needed · **Where:** `src/11_Persistence.lua:5,8` (`content110`, `content111`, `content112`)
- **Proposed fix:** Replace them with a `db.migration` number and an ordered list of migration steps, as in Questie's `Migration.lua`. Map the existing flags to migration levels so that existing saves aren't reset a second time.
- **Acceptance:** a save from 1.12.8 loads without its dialogue bags being reset. A fresh save applies all steps exactly once.

### L7: Version label for this change set
- **Approval:** owner decision · **Where:** `src/01_Version.lua`, both `.toc` files, `.github/workflows/ci.yml` (hard-coded `v1.12.8` artifact name)
- **Problem:** This branch changes `Core.lua` but still reports v1.12.8, the same as the published prerelease. The wire format is unchanged, so mixing it with 1.12.8 is safe, but bug reports would be ambiguous.
- **Proposed fix:** Pick the next version when this is released, for example by bumping all four places together. The release workflow checks that they match.
