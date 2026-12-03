# Max Äventyr v1.12.9 – Sync Stability Test Release

**Early-access prerelease for testing on WoW Forever. Both players must use v1.12.9.**

Includes safer per-frame Lua error containment, partial UI recovery, buffered addon-message transmission, explicit version checks, snapshot timeout and stale-snapshot defense, two-player privacy gating, extended diagnostics, and three exact Max-only Flaskan remarks (two on Roffel death and one general).

**Before testing:** back up WoW `WTF`/SavedVariables, close the game, replace the `Interface/AddOns/Brotherhood` folder and enable `/console scriptErrors 1`. Open `/bh` and run Settings → Diagnostics → Solo tests on both computers. Party sync and boss events still need verification on a live Forever server. Keep the v1.12.8 ZIP as rollback; never mix 1.12.8 and 1.12.9.
