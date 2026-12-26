# Max Äventyr v1.12.4 – Display name

A presentation-only rename of The Brotherhood addon to **Max Äventyr**.

### Changes
- WoW AddOns list: Max Äventyr.
- Main window heading: MAX ÄVENTYR.
- Minimap launcher hover tooltip: Max Äventyr.
- Tavern heading: Bromli Hearthbrew - Max Äventyr Tavern.
- Version number: 1.12.4.

### Compatibility
- **Keep the addon folder named `Brotherhood`** and the files `Brotherhood.toc`, `Brotherhood_Camelot.toc`, `Core.lua`.
- SavedVariables: `BrotherhoodDB` unchanged.
- `/bh` and `/brotherhood` still work.
- Addon sync prefix and character identity rules unchanged. No live Roffel test until LAN.
- Existing `WTF` data should continue working; take a backup before updating.

### Installation
Download the latest successful GitHub Actions artifact, unpack so that `Interface/AddOns/Brotherhood/Core.lua` and both `.toc` files are directly inside `Brotherhood`. Verify AddOns lists **Max Äventyr** and the opened window displays **MAX ÄVENTYR**. Run `/bh` and review Lua errors.

### Verification status
Automated build and Lua regression tests required. Actual Forever UI confirmation pending.
