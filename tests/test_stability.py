"""Offline stability checks for Max Äventyr. Python 3, no dependencies.

1. Lua 5.1 compatibility. The WoW client embeds Lua 5.1 while CI runs the
   solo tests on Lua 5.4, so code that only works on 5.4 (syntax, newer
   library functions, or exceeding 5.1's compiler limits of 60 upvalues /
   200 active locals per function) would pass CI and stop the whole addon
   from loading in game. Checks: Core.lua compiles under 5.1, every global it
   touches is on an allowlist (catches a misspelled local that silently
   becomes a nil global), no 5.2+ library calls, and limit headroom.
2. Scenarios (tests/stability_scenarios.lua) driven through a WoW API mock
   (tests/wow_stubs.lua): faults inside the per-frame update handler, a UI
   that fails half-way through construction, and addon messages under a mock
   server that enforces the per-prefix throttle.

Usage: python tests/test_stability.py [--core PATH]
       LUA=/path/to/lua5.1 (and optionally LUAC=/path/to/luac5.1)
"""
from __future__ import annotations

import re
import subprocess
import sys

from lua_runner import TESTS, core_path, find_lua, find_luac, run_lua, text

# Globals Core.lua may read or write. A new WoW API is fine: add it here
# deliberately. Anything else showing up is usually a typo of a local name.
ALLOWED_READS = {
    'BrotherhoodDB', 'BrotherhoodLauncher', 'C_ChatInfo', 'CreateFrame', 'DEFAULT_CHAT_FRAME',
    'Enum', 'GameTooltip', 'GetBuildInfo', 'GetInstanceInfo', 'GetNumGroupMembers', 'GetRealmName',
    'InCombatLockdown', 'IsInGroup', 'IsInRaid', 'Minimap', 'RegisterAddonMessagePrefix',
    'SendAddonMessage', 'SendChatMessage', 'SetPortraitTexture', 'SlashCmdList',
    'StaticPopupDialogs', 'StaticPopup_Hide', 'StaticPopup_Show', 'StaticPopup_Visible',
    'UIErrorsFrame', 'UIParent', 'UISpecialFrames', 'UnitAffectingCombat', 'UnitClass',
    'UnitFullName', 'UnitLevel', 'UnitName', '_G', 'assert', 'date', 'error', 'geterrorhandler',
    'ipairs', 'issecretvalue', 'math', 'pairs', 'pcall', 'print', 'select', 'table', 'tonumber',
    'tostring', 'type', 'xpcall',
}
ALLOWED_WRITES = {'BrotherhoodDB', 'SLASH_BROTHERHOOD1', 'SLASH_BROTHERHOOD2'}

# Library functions that exist in Lua 5.2+ but not in the client's Lua 5.1.
NEWER_THAN_51 = [
    r'\btable\.(?:unpack|pack|move)\b', r'\bmath\.(?:type|tointeger|ult)\b', r'\butf8\.',
    r'\bstring\.(?:pack|unpack|packsize)\b', r'\bcoroutine\.(?:isyieldable|close)\b',
    r'\brawlen\b', r'\b_ENV\b',
]
# Lua 5.1 compiler limits (luaconf.h / lparser.c) and the margin that triggers a warning.
LIMITS = {'upvalues': (60, 55), 'locals': (200, 180), 'slots': (250, 230)}

SCENARIOS = ['forever_full_names', 'version_and_dialogue', 'normal_session', 'heartbeat_fault', 'corrupt_saved_value', 'flaskan_timer_fault', 'fault_rate_limit',
             'partial_ui_build', 'small_campaign_timing', 'throttle_budget', 'throttle_retry', 'throttle_jitter',
             'send_results', 'send_queue_edges']

results: list[tuple[str, str, str]] = []


def record(status: str, name: str, detail: str = '') -> None:
    results.append((status, name, detail))


def check_compile(lua: str, core: bytes, version: str) -> None:
    chunk = (b'local fn,err=loadfile("Core.lua")\n'
             b'if not fn then print("COMPILE ERROR: "..tostring(err)) os.exit(1) end print("compiled")')
    result = run_lua(lua, chunk, files={'Core.lua': core})
    out = text(result.stdout).strip()
    if version != 'Lua 5.1':
        record('SKIP', 'Core.lua compiles under Lua 5.1', f'interpreter is {version}; install Lua 5.1 for this check')
    elif result.returncode == 0 and out == 'compiled':
        record('PASS', 'Core.lua compiles under Lua 5.1')
    else:
        record('FAIL', 'Core.lua compiles under Lua 5.1', out or text(result.stderr).strip())


def luac_listing(luac: str, core_file: str, full: bool) -> str | None:
    args = [luac, '-p', '-l'] + (['-l'] if full else []) + [core_file]
    result = subprocess.run(args, capture_output=True)
    if result.returncode != 0:
        return None
    # Normalise Windows line endings and show "Core.lua:LINE" instead of the full path.
    return text(result.stdout).replace('\r\n', '\n').replace(core_file, 'Core.lua')


def is_luac51(luac: str | None) -> bool:
    if not luac:
        return False
    probe = subprocess.run([luac, '-v'], capture_output=True)
    return 'Lua 5.1' in text(probe.stdout + probe.stderr)


def check_globals(luac: str | None, core_file: str) -> None:
    name = 'Only allowlisted globals are read or written'
    if not is_luac51(luac):
        record('SKIP', name, 'needs luac from Lua 5.1 (set LUAC)')
        return
    listing = luac_listing(luac, core_file, full=False)
    if listing is None:
        record('FAIL', name, 'luac could not compile Core.lua')
        return
    reads, writes = set(), set()
    for op, glob in re.findall(r'\b(GETGLOBAL|SETGLOBAL)\b[^;\n]*;\s*(\S+)', listing):
        (reads if op == 'GETGLOBAL' else writes).add(glob)
    bad = sorted(reads - ALLOWED_READS) + sorted(f'{w} (write)' for w in writes - ALLOWED_WRITES)
    record('FAIL' if bad else 'PASS', name, ', '.join(bad))


def check_headroom(luac: str | None, core_file: str) -> None:
    name = 'Lua 5.1 compiler-limit headroom'
    listing = luac_listing(luac, core_file, full=True) if is_luac51(luac) else None
    if listing is None:
        record('SKIP', name, 'needs luac from Lua 5.1 (set LUAC)')
        return
    worst = {'upvalues': (0, ''), 'locals': (0, ''), 'slots': (0, '')}
    # One block per function: header, stats line, code, constants, locals, upvalues.
    for block in re.split(r'^(?=(?:main|function) <)', listing, flags=re.M):
        head = re.match(r'((?:main|function) <[^>]+>).*\n(.*params.*)', block)
        if not head:
            continue
        header, stats = head.groups()
        measured = {}
        for key in ('upvalues', 'slots'):
            m = re.search(r'(\d+) ' + key, stats)
            if m:
                measured[key] = int(m.group(1))
        # Most locals active at once. Rows are: index, name, startpc, endpc (exclusive);
        # names may contain spaces, e.g. the internal "(for generator)" slots.
        rows = re.search(r'^locals \(\d+\) for [^\n]*\n((?:\t\d+\t[^\t\n]+\t\d+\t\d+\n)*)', block, re.M)
        if rows:
            events = []
            for line in rows.group(1).splitlines():
                _, _, start, end = line.strip('\t').split('\t')
                events += [(int(start), 1), (int(end), -1)]
            active = peak = 0
            for _, step in sorted(events):  # at equal pc an end (-1) sorts before a start
                active += step
                peak = max(peak, active)
            measured['locals'] = peak
        for key, value in measured.items():
            if value > worst[key][0]:
                worst[key] = (value, header)
    notes, warn = [], False
    for key, (value, where) in worst.items():
        limit, margin = LIMITS[key]
        notes.append(f'{key} {value}/{limit} ({where})')
        if value >= margin:
            warn = True
    record('WARN' if warn else 'PASS', name, '; '.join(notes))


def check_newer_apis(core: bytes) -> None:
    source = text(core)
    hits = sorted({m.group(0) for pattern in NEWER_THAN_51 for m in re.finditer(pattern, source)})
    record('FAIL' if hits else 'PASS', 'No Lua 5.2+ library calls', ', '.join(hits))


def run_scenarios(lua: str, core: bytes) -> None:
    stubs = (TESTS / 'wow_stubs.lua').read_bytes()
    scenarios = (TESTS / 'stability_scenarios.lua').read_bytes()
    for scenario in SCENARIOS:
        chunk = stubs + b'\n' + core + b'\nSTUB.scenario="' + scenario.encode() + b'"\n' + scenarios
        result = run_lua(lua, chunk)
        lines = [l for l in text(result.stdout).splitlines() if l.startswith(('PASS ', 'FAIL '))]
        if result.returncode != 0 or not lines:
            record('FAIL', f'[{scenario}] scenario ran', text(result.stderr).strip() or 'no results')
            continue
        for line in lines:
            status, _, rest = line.partition(' ')
            name, _, detail = rest.partition(': ')
            record(status, f'[{scenario}] {name}', detail)


def main() -> int:
    lua = find_lua()
    luac = find_luac(lua)
    core_file = core_path(sys.argv)
    core = core_file.read_bytes()
    version = text(run_lua(lua, b'print(_VERSION)').stdout).strip()
    print(f'Interpreter: {lua} ({version})')
    print(f'Compiler:    {luac or "not found"}')
    print(f'Core.lua:    {core_file}\n')
    check_compile(lua, core, version)
    check_globals(luac, str(core_file))
    check_headroom(luac, str(core_file))
    check_newer_apis(core)
    run_scenarios(lua, core)
    width = max(len(name) for _, name, _ in results)
    for status, name, detail in results:
        print(f'{status:4}  {name:<{width}}  {detail}'.rstrip())
    failed = sum(1 for status, _, _ in results if status == 'FAIL')
    print(f'\n{len(results)} checks: {failed} failed, '
          f'{sum(1 for s, _, _ in results if s == "SKIP")} skipped, '
          f'{sum(1 for s, _, _ in results if s == "WARN")} warnings')
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
