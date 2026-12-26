# Max Äventyr v1.12.6 – Interface polish

## Changes
- Campaign rows use subtle blue cards, gold accents and 50px vertical spacing instead of 65px; existing three-mission pagination unchanged.
- A day caption separates the currently displayed day from whether it is included in campaign scoring. The selected day button remains grey; the day inclusion is still controlled in Settings.
- Side quest appears in its own dark panel. No scoring or mission logic changes.
- Tavern has a shorter brown hearth panel, a dedicated quote area and two manual buttons: Ask Bromli and Taunt me, Flaskan. These invoke existing commands and **respect** cooldown and current privacy/active rules.
- Current tab button is disabled for a visible selection indicator.
- Visible diagnostics heading and addon chat print prefix show Max Äventyr; internal addon prefix, folder, SavedVariables, slash commands, networking and gameplay behavior stay unchanged.

## Before LAN
1. Backup `WTF`; close WoW.
2. Install a consistent v1.12.6 Core.lua and both Brotherhood TOCs from the GitHub Actions artifact.
3. Verify Max Äventyr title, tabs and Campaign cards at your actual UI scale, including skipped and empty rows and page navigation.
4. Verify Tavern cards, last dialogue line, actions and Lua error reporting.
5. Verify /bh, host true and Solo tests. Roffel live sync still only after the surprise.

**Status:** Live Forever client UI not verified by automated tests; check on real client before relying on the release.
