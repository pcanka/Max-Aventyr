# Max Äventyr v1.12.8 – Flaskan Smart Variation

## Goal
Fewer repetitive topics even when individual phrases differ. The exact same line was already avoided within each category bag, but it was still possible to hear several almost identical *themes* across Drazzo, Roffel and Party.

## Changes
- All **142 dialogue strings remain byte-for-byte unchanged**, including all six user-provided lines.
- Lightweight keyword-based theme recognition groups subjects such as maps/navigation, shields, bubbles, light/blessings, pulls, bosses, graveyards, level-ups, quests and repairs.
- A recent-history window (maximum **8 messages**) is shared by the host's selections across all categories. Topic repetition receives a weighted penalty, strongest for the last two lines; exact duplicate text is strongly penalized.
- Existing **per-category shuffle bags** continue until depleted, so every line still receives a turn before repeats in that category. If alternatives are scarce, the selector gracefully chooses the least repetitive available line; no stuck or empty messages.
- Random tiebreakers avoid deterministic cycles, without changing regular automatic timing or 90-second cooldown.
- The history is **session-only** (cleared at /reload). SavedVariables, addon-message prefix, wire payloads, dialogue indices, host identity and privacy restrictions unchanged.
- No extra partychat messages are sent. The host chooses each line; the same pool index is still transmitted to Roffel. **Both players must use v1.12.8**, particularly at LAN.

## Quick Forever test
1. Backup `WTF` and close WoW.
2. Install the `Brotherhood-v1.12.8` Action artifact as `Interface/AddOns/Brotherhood`.
3. Run `/console scriptErrors 1`, `/reload`, then `Settings → Diagnostics → Solo tests` and check for zero failures.
4. Trigger `/bh flaskan` repeatedly. Observe whether successive lines vary topics more naturally and no exact duplicates occur immediately after bag resets.
5. Check Campaign, Tavern and Drazzo `Host: true` still work. Do not involve Max before the surprise.

**Limitations:** Offline simulation cannot certify Forever’s actual UI, party sender format or real-game syncing. No expensive language model or network API is used: topic matching is deliberately deterministic, cheap and explainable.
