# 1.12.2 Smart Dungeon Tracking
Only successful ENCOUNTER_END events matching an English instance and terminal encounter name schedule a host-only popup. Unknown encounters never prompt; Drazzo can use /bh complete. No LFG dependency. Existing visit-based deduplication remains; leaving and reentering can count as a new visit. The database is a separate build fragment loaded before runtime. No character identity changes. No new network format.

Forever guide references (boss names, not verified client event payloads):
- https://www.wow-pro.com/city-of-dalaran-guide-wow-forever/
- https://www.wowhead.com/forever/guide/kroldok-stronghold-dungeon-overview-location-rewards
- https://www.warcrafttavern.com/forever/guides/the-drowned-city
- https://forevermastery.com/en/guides/wow-forever-dungeons
Classic entries are provisional; Scarlet Monastery wings share a map in some clients. Cathedral recognizes Whitemane or the combined encounter, not Mograine alone. Other alternative route endpoints are not implemented. Localized or secret event names fall back to manual. No client tests performed. A declined prompt can be offered again on another matching event; pending duplicate events cannot create multiple prompts. For a real client test, kill a nonfinal boss, then the final boss with Brotherhood closed; verify Drazzo-only prompt, shared count and manual deduplication.
