"""Build the runtime Lua chunk from ordered source fragments; Python 3, no dependencies."""
from pathlib import Path
import argparse
ROOT = Path(__file__).resolve().parent
MODULES = ['01_Version.lua', '02_CampaignData.lua', '03_CampaignState.lua', '04_TavernDialogue.lua', '05_Common.lua', '06_FlaskanDialogue.lua', '07_PartyPrivacy.lua', '08_Chat.lua', '09_Tavern.lua', '10_Flaskan.lua', '11_Persistence.lua', '12_StatisticsAchievements.lua', '13_Sync.lua', '14_UIRefresh.lua', '19_DungeonData.lua', '15_RuntimeState.lua', '16_Diagnostics.lua', '17_UI.lua', '18_Events.lua']

def build():
    return b"".join((ROOT / "src" / name).read_bytes() for name in MODULES)

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    target = ROOT / "Core.lua"
    data = build()
    if args.check:
        if target.read_bytes() != data:
            raise SystemExit("FAIL: Core.lua differs from sources; run python build.py")
        print("PASS: Core.lua matches sources byte-for-byte")
    else:
        target.write_bytes(data)
        print("Built Core.lua")
