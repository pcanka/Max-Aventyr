# Max Äventyr 1.12.8: Flaskan Smart Variation

This release introduces topic-aware variation across Flaskan's Swedish dialogue. Rather than selecting solely by unused line, it also considers the last eight lines and discourages consecutive jokes about the same topic (navigation, shields, bubbles, tactics and more).

- **142 existing Flaskan lines remain unchanged**, including six original user-supplied lines.
- A per-category shuffle bag still ensures coverage of every available line before restarting.
- The topic history is bounded and exists only during the current session.
- The existing host, party privacy restrictions, communication format and persistent SavedVariables schema are unchanged.
- The innkeeper's lines and selection system are unchanged.

**Compatibility:** Both members of the intended group should install the same release. The addon sends Flaskan dialogue via category and numeric line index.

**Limitations:** Offline regression tests cannot confirm the behavior of WoW Forever's specific client, event system, or server rules. A live two-client test is still required.

**Installation:** Back up `WTF`, close WoW, download the build artifact under Actions and place the extracted `Brotherhood` folder into `Interface/AddOns/`. Keep the original internal folder name.
