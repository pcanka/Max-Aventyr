## 1.13.0 – Daily Adventurer (2026-12-26)
- **Flaskan-buggen:** Flaskans repliker till Roffel gick bara som addonmeddelanden och visades först efter strikt namn-/klassmatchning och värdhandskakning. Med vissa Forever-namnformat (`Roffel Toffel`, `Roffel-Toffel`) etablerades synken aldrig och Max såg inget. Varje klient visar nu sina egna repliker lokalt; bara leadklienten (alfabetiskt först) skickar ibland en delad Party-replik.
- Tolerant avsändarmatchning (för- och efternamn, realm-suffix) samt `SENDER`-loggning i Diagnostics.
- **Dagligt läge:** LAN-kampanjen (dagar, poäng, uppdrag, värd/krigare-roller, snapshot-protokoll) ersätts av en äventyrslista per karaktär med Öppna/Klara, nivåförslag och historik. Aktivt från första start.
- **Solo:** alla repliker lokala, nya singulära Flaskan-pooler.
- **Valbar partner:** `/bh partner <namn|max|none>`; inga hårdkodade karaktärer. Max-repliker visas bara för Roffel.
- Dungeonslutförande gäller alla spelare och klarar matchande dungeonmål.
- Migrering vid första start: LAN-kampanjen arkiveras, statistik/achievements behålls, gamla tabeller ligger kvar i sparfilen. Schema oförändrat (1).
- Nya tester: soloTests omskrivna, stabilitetsscenarier uppdaterade och `tests/test_duo.py` (tvåklientssimulering i 25 namn-/avsändarformat, solo, partnerbyte, tredje spelare, versionsskillnad och migrering) som körs i CI.
- Nytt: `CLAUDE.md` (regler för agenter/bidragsgivare) och `docs/LIVE-TEST.md` (testlista för två spelare).
- Båda spelarna måste uppdatera för duo-funktionerna. Live-verifiering i Forever återstår.

## 1.12.10 – Forever party identity hotfix (2026-12-04)
- Accepts observed full-name UnitFullName results for both Drazzo and Roffel, retaining split-name behavior and strict class checks.
- Sender verification uses canonical short and full names when both players are verified group members, restoring campaign status and Flaskan requests to Roffel.
- New offline Lua 5.1 regression scenario reproduces Max's actual client strings; no saved data changes.
- Both players must update to v1.12.10; two-client confirmation pending.

## 1.12.9 – Sync stability prerelease candidate (2026-12-03)
- Integrates Claude's protected update loop, safer UI build recovery, bounded addon message budgeting and Lua 5.1 checks.
- Negotiates exact addon version; mismatched versions cannot apply remote campaign updates or indexed dialogue.
- Duo-only addon message routing; roster resets, snapshot timeout and stale snapshot defenses.
- Adds three exact user-supplied Max/Roffel-only Flaskan lines without changing previous lines or indexes.
- Live Forever two-client verification remains required.

## 1.12.8 – Flaskan smart variation (2026-12-03)
- Theme-aware phrase selection avoids repeating the same topic (navigation, shield, bubble, faith, pulling, deaths and more) across Paladin, Warrior and Party.
- Bounded eight-line global recent-history guards against exact repetition even when category shuffle bags refill. Maintains fair bag depletion; always selects a line and keeps manual triggers working.
- New solo regression tests cover thematic alternation, shuffle exhaustion, bounded history, original dialogue preservation.
- All existing 142 authored dialogue strings and their numeric indices, host privacy, cooldown and sync message format remain unchanged. No SavedVariables changes.
- See docs/releases/RELEASE-1.12.8.md for installation and testing; live Forever verification required.

## 1.12.7 – Named achievements and Flaskan dialogue refresh (2026-12-02)
- All 45 tier achievements have distinct names instead of generic category/rank labels, with exact threshold in the notification.
- Local personal achievements explicitly identify Drazzo or Roffel. Duo objectives explicitly identify Drazzo & Roffel. Messages remain local only; no automatic party announcement.
- Remove six large noun-swapping Flaskan template banks; add 55 individual, original taunts with more distinct situations.
- All six user-authored Flaskan lines remain exact; no changes to cooldown, targeting, party privacy or sync protocol.
- SavedVariables keys, threshold rules and existing unlocks preserved; new titles appear for future notifications only.
- See docs/releases/RELEASE-1.12.7.md; Forever client verification pending.

## 1.12.6 – Campaign and Tavern UI polish (2026-12-02)
- Campaign: compact mission rows in subtle blue panels, clearer selected day and enabled state, grouped side-quest area.
- Tavern: smaller hearth panel, distinct recent quote, direct Ask Bromli and Taunt me Flaskan buttons, privacy/cooldown guidance.
- Active tab button is visibly disabled to show current tab. User-visible chat prefix and Diagnostics heading use Max Äventyr.
- Cosmetic UI only: campaign and sync logic, user-authored dialogue, SavedVariables and wire protocol unchanged.
- See docs/releases/RELEASE-1.12.6.md. In-game layout verification required.

## 1.12.5 – Flaskan name repetition bugfix (2026-12-02)
- Suppress duplicate addressee names in Flaskan messages for Drazzo and Roffel, using shared formatter for whispers and PARTY. Authored lines beginning with `Drazzo,`, `Roffel,` or their name followed by space/colon are displayed unchanged; other lines retain the normal targeted prefix.
- User-supplied dialogue strings are unchanged. Sender, privacy, sync and campaign code unaffected.
- Add offline Lua regression tests for Drazzo, Roffel and exact user-authored dialogue.
- See docs/releases/RELEASE-1.12.5.md.

## 1.12.4 – Max Äventyr display name (2026-12-02)
- Rename the addon’s visible title in both .toc files to **Max Äventyr**.
- Update the window heading, minimap launcher tooltip and Tavern title.
- Keep internal addon folder, SavedVariables, addon-message prefix, slash commands, file names and WoW frame IDs unchanged for backwards compatibility.
- No campaign, Flaskan, host or sync logic changes.
- See docs/releases/RELEASE-1.12.4.md.

## 1.12.3 – Forever Identity & Flaskan Dialogue Refresh (2026-12-02)
- Fix Drazzo/Roffel Forever identity and peer sender validation using exact known names and classes. Roffel simulated until LAN.
- Six exact user-authored Flaskan lines; new individually written insults and fewer repeated text templates.
- Display recommended quest levels as [Lv 32+] to avoid tilde font issue. SavedVariables and wire protocol unchanged.
- See docs/releases/RELEASE-1.12.3.md. Actual client/duo testing remains necessary.

# v1.11.0 – The Alliance Chronicle

Larger window, live character portraits with class-icon fallback, campaign icons and spacing, statistics cards, achievement progress bars, warm Tavern panel and grouped settings. No saved data changes. Live client layout not verified.

# 1.10.1 — A Warm Hearth
- Bromli Hearthbrew: 250 distinct English lines across eight categories (combinations of themed openings and endings).
- Automatic active-play timers: atmosphere 12–20 min, tavern 35–55 min, water 45–60 min, rest 60–90 min. Shared three-minute cooldown; blocked or colliding lines are discarded, not queued.
- Level, death, dungeon and first campaign start dialogue. No explicit campaign finish control or farewell in this build.
- Tavern is read-only: status and last line. Innkeeper toggle in Settings. Uses native beer icon, no custom artwork.
- No manual drink/food/break logging or new tavern achievements. Old saved counters and unlocked achievements are retained. Campaign schema unchanged; dialogue shuffle bags reset for new library.
- Real PARTY mode follows existing chat setting; only Drazzo sends; exact duo required. Local fallback if API immediately fails. Both clients must upgrade.
- Actual Forever UI, network, events and persistence require live testing.
# v1.9.5 – Party Privacy Mode

Party humor is allowed only in a verified two-person Drazzo/Roffel party. Public and simulated party messages are suppressed otherwise, including incoming messages. Tavern reminders remain local; private Flaskan whispers and existing campaign sync are unchanged. No replay queue for suppressed humor. Diagnostics reports privacy status; Solo tests include group size, incoming/outgoing and resume checks. Unknown roster API state fails closed. Live Forever testing remains required.

# v1.9.4 - Solo Test Mode
Diagnostics > Solo tests runs isolated simulated partner checks. No network sends or saved campaign changes. Copy the report. Live transport, disk persistence and real game events remain unverified.

## 1.9.3
- Shared simulated party taunts and private whispers; removed Flaskan NPC suffix.
- Updated Flaskan wire message to F193.

# v1.9.2 – Personal Vendetta

Drazzo (Paladin) is the sole host; Roffel (Warrior) is the named partner. Flaskan uses local pink NPC whispers, never actual chat messages. Death/level/manual requests target the requesting player; random taunts select one available player. Innkeeper chat is unchanged. Both clients require v1.9.2. Older Flaskan party-chat instructions below are superseded. No live client test performed.

## 1.8.0 – Alliance UI

- Alliance blue and gold sections, campaign progress bar, active/paused status, selected day indicator, minimap tooltip and automatic window scaling.
- Existing saved data and gameplay logic retained. Live client visual testing pending.

## v1.7.0 – AFK & Persistence

Paladin controls Start / Pause all. Warrior can right-click the minimap icon for local pause; host right-click toggles shared pause. Pause state is broadcast on changes and periodic sync. Timers, active playtime, selected day, window position and remaining joke bags persist via per-character SavedVariables on normal logout or reload. Public party chat already sent cannot be hidden by local pause. Keep both clients on v1.7.0. Abrupt crashes may lose changes since last normal save. Existing schema retained; earlier transient timers/history cannot be recovered. Live client testing pending.

## 1.6.0 – Party Chat Update
- Paladin hosts both NPCs. Shared local chat by default; optional public PARTY mode.
- Warrior requests event/manual jokes; host deduplicates automatic innkeeper categories for 30 seconds.
- New humor wire format; install on both clients.

## 1.4.0 – Flaskan Strikes Back
- 46 fictional NPC taunts, six categories, local chat only.
- Random timer, event triggers, cooldown, toggle and preview.

## 1.3.0
- Automatic and editable levels, minimap launcher, sync button, level guidance.
- Best-effort encounter and LFG completion events with manual fallback.
- Save schema and protocol unchanged.

# v1.2.0 – The Grumpy Innkeeper
- 68 repliker i fyra kategorier, slumpning utan upprepning per omgång.
- /bh joke och Ask innkeeper-knapp; kommentarer vid dödsfall och manuella dungeon clears.
- Oförändrat sparschema och sync-protokoll. Live-test återstår.

# v1.1.0 – Tavern Update
- Frivilliga tavern-pauser, påminnelser, fem bartenderrepliker och sex achievements.
- Befintligt sparschema och sync-protokoll bibehålls.
- Live-test återstår.

# Changelog
## 1.0.0 — 2026-12-01
- Initial LAN campaign: eleven missions, three chapters, points, random side quests.
- Saved per-character progress, pause/resume, level/death/quest counters.
- Manual boss, run and epic counters; seven achievements.
- Best-effort party statistics sync, diagnostic and reset commands.
- Interface 16001, Camelot and fallback TOC, schema and protocol v1.
- Live acceptance pending.

## 1.5.0
- 46 Swedish Flaskan lines; host-selected shared taunts via F15 messages.
- Paladin event requests; warrior host cooldown; existing save schema retained.

## 1.9.0
- Host-managed replace, skip, undo skip and add dungeon; paged campaign, saved route and shared completion. Suggested levels are approximate. Extra dungeons award 150 points.

## 1.9.1 – Stability & Diagnostics
- Permanent paladin host; warrior waits for host status.
- Throttled complete campaign snapshots with ACK and retry; atomic application removes stale extra dungeons.
- Extra dungeon replacement, pause guards, periodic UI refresh, warrior tavern timer request, legacy addon API fallback, basic save validation.
- Diagnostics panel with copyable report and event-handler error capture.
- Live client verification remains outstanding.

## 1.10.0
See docs/releases/RELEASE-1.10.0.md for BH-21–27, party chat, content changes and verification limits.

## v1.11.1 – Modular Architecture
- Split source into 18 ordered fragments; generated runtime unchanged except version.

## 1.12.0
See docs/releases/RELEASE-1.12.0.md for dialogue rewrite, dungeon confirmation, meal schedule, campaign days and tests.

## 1.12.1
- Host-only background dungeon popup, no LFG dependency; shared host run total. Identity unchanged. See docs/releases/RELEASE-1.12.1.md.

## 1.12.2
- Final encounter name matching; unknown encounters use manual registration. See docs/releases/RELEASE-1.12.2.md.
