# Max Äventyr v1.12.7 – More personality, clearer achievements

## Achievements
- All nine tier categories receive five unique fantasy/adventure-style titles each.
- Local notices clarify attribution: a **personal** milestone displays the character name (`Drazzo` or `Roffel`), while cooperative milestones display `Drazzo & Roffel`.
- Titles preserve the milestone threshold, e.g. `Achievement unlocked [Drazzo]: One More Quest (1)` for the first play-hours milestone.
- **No new party broadcasts**. Achievements continue to be recorded locally in per-character SavedVariables. Only campaign completion, both-level milestone and campaign-percent tiers are labelled cooperative.
- All existing SavedVariables achievement keys, conditions and numerical thresholds are unchanged. Already-unlocked achievements do not trigger duplicate notices simply because their display title changed.

## Flaskan
- Remove six repetitive banks generated from swapping nouns (e.g. `Din mana är inte en ersättning för kartan` and `Din hammare är inte en ersättning för kartan`).
- Add 55 individually written Swedish taunts across Paladin, Warrior, general, death, dungeon and level-up categories.
- **Do not edit any of the six user-authored lines** (five only for Roffel, `Ge upp` for both). No extra quote characters.
- Keep existing per-category no-exact-repeat shuffle bags, 90-second automatic Flaskan cooldown and verified-duo party privacy.
- Both clients must install matching versions because the addon syncs dialogue by category/index.

## Installation & testing
1. Backup `WTF`; close WoW.
2. Install **v1.12.7** addon ZIP so `Interface/AddOns/Brotherhood` contains `Core.lua` and both `.toc` files.
3. Run `/console scriptErrors 1`, `/reload`, then `/bh flaskan` several times and check variety.
4. Inspect Settings > Diagnostics > Solo tests; verify no failures.
5. On LAN, verify Roffel/Max duo chat only after the surprise.

**Limitations:** Offline Lua tests cannot prove actual WoW Forever visuals, sender format, saving or in-game events. Related QA: actual duo sync and achievement UI when partner joins.
