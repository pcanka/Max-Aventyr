# Max Äventyr v1.12.5 – Flaskan no-duplicate-name fix

## Issue
In v1.12.4, private local messages automatically prefixed `Drazzo, ` or `Roffel, `, even when the authored dialogue already started with that name. This rendered text such as `Drazzo, Drazzo, du behöver inte välsigna varje sten...`.

## Fix
- If an authored private Flaskan line already begins with the correct target's name followed by comma, space or colon, show the authored line unchanged.
- Otherwise, retain the previous addressee prefix behavior.
- Do **not** rewrite or edit any authored source dialogue. All six user-supplied lines remain exactly as provided.
- The same display formatter is used for Drazzo whispers, Roffel whispers and PARTY lines. Party messages do not receive an automatic character prefix, so their wording remains intact.
- Includes offline Lua tests. No SavedVariables, addon sender, protocol or identity changes.

## Install / verify
1. Save a backup of WoW's `WTF` folder, and close the game.
2. Replace the three installed files in `Interface/AddOns/Brotherhood` from the v1.12.5 artifact.
3. Restart game and run `/bh flaskan` multiple times, confirming no duplicate name when an authored line begins with Drazzo.
4. Both PCs must use the same release at LAN. Roffel and live duo sync remain unverified until the surprise.
