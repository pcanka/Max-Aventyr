# Brotherhood 1.10.0 – Tavern & Adventure Update

## Changes / BH-21–27
- BH-21: minimap launcher moved down 62 pixels; drag to reposition, offset saved on normal logout.
- BH-22: 241 Swedish Flaskan lines (includes 195 new combinations); targeted general taunts use class-specific pools. Shuffle bags reset once on upgrade to include new content. Existing progression preserved.
- BH-23/24: five separate tabs; Tavern contains visible break, reset timer, water, food, reminder and Ask innkeeper controls. Settings contains diagnostics and Flaskan. Start campaign before using break controls. Roffel's timer is a local approximation, not an authoritative synchronized countdown.
- BH-25: 50 tier achievements (10 categories, five tiers each), per-character counters including shared campaign percentage. Existing achievements remain. Play-hours achievements evaluated periodically and on other updates.
- BH-26: Rare+ manual counter (blue or better); legacy epics counter retained as an internal field to preserve previous counts. No automatic loot detection added.
- BH-27: Add Zone supports suggested zones or custom name and recommended level, selected day, 150 points; existing zone replacement stays zone type. Classic-derived approximate minimum levels and existing custom suggestions are not verified in Forever. Zone type transmitted in snapshot. Both clients must use 1.10.0 (new addon prefix).

## Innkeeper
173 English lines, including 105 new fantasy-themed combinations. Existing lines retained for continuity. Party chat is enabled once on upgrade by default; host can change to LOCAL in Settings. Real party send only if exactly Drazzo and Roffel, not raid, and APIs confirm roster. If API missing or errors, local synchronized display fallback; silent server filtering cannot be detected. Public sender is Drazzo with [Innkeeper] prefix. Automatic general lines every 15 active minutes when eligible (discarded in combat or larger group); death/run events and optional hourly break reminders continue. Ask innkeeper previews locally when solo. No queued blocked public messages. Shuffle bags persist after normal logout.

## Validation
See TEST-RESULTS.txt for actual isolated Lua run. Tests do not exercise real client UI, disk persistence or network. New UI is not screenshot-tested. Test both players on same version when LAN starts. Back up WTF first. Test tabs, minimap drag, Tavern timer and pause, rare counter, zone add/replace, Diagnostics > Solo tests; then copy report. Real party delivery requires both players in a group and cannot be verified solo. Original outstanding BH-16 duplicate encounters remains.
