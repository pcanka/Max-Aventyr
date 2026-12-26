# v1.12.1 – Dungeon Confirmation
- Removed LFG completion event registration and handling.
- Drazzo alone can register a run, via a native static popup after a successful ENCOUNTER_END in a party instance, or /bh complete / Statistics + runs. Popup is checked by the independent event frame every 0.5 seconds and deferred in combat.
- Confirmation is bound to the observed visit; repeated confirmation is blocked. Declining allows another boss to trigger the question. Leaving invalidates the question. A re-entry counts as a new observed visit, not necessarily a reset instance.
- Host run total is authoritative and transmitted via the existing periodic statistics message, including immediately after completion; Roffel accepts only trusted paladin sender. Existing independent totals may be replaced by the host total on sync. No identity changes.
- Existing saved data is retained. Both players should upgrade. No automatic final-boss identification. NPC reactions still respect their existing cooldown/privacy settings.
- Requires live verification of ENCOUNTER_END, GetInstanceInfo, StaticPopup APIs and network delivery. If boss events are missing, use /bh complete inside the instance. Lua 5.4 simulated tests do not verify actual client UI or events.
