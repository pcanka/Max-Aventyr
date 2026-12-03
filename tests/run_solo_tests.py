"""Run the addon's built-in solo tests (soloTests in src/16_Diagnostics.lua)
with a standalone Lua interpreter.

This is the same harness as ../test_logic.py: the identical WoW stub prelude,
the shipped Core.lua and the same FAIL assertion. test_logic.py loads the Linux
liblua5.4 shared library through ctypes; this runner uses a Lua executable
instead, so the suite also runs on Windows and under Lua 5.1, the version the
WoW client embeds. test_logic.py stays the CI entry point and is not modified.

Usage: python tests/run_solo_tests.py [--core PATH]      (LUA=/path/to/lua5.1)
"""
import sys

from lua_runner import core_path, find_lua, run_lua, text

# Copied verbatim from test_logic.py.
PRELUDE = 'SlashCmdList={}; function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end\n'
TAIL = '\nlocal report=soloTests(); print(report); assert(not report:find("FAIL"))'


def main() -> int:
    lua = find_lua()
    core = core_path(sys.argv)
    chunk = PRELUDE.encode() + core.read_bytes() + TAIL.encode()
    result = run_lua(lua, chunk)
    version = text(run_lua(lua, b'print(_VERSION)').stdout).strip()
    print(f'Interpreter: {lua} ({version})')
    print(f'Core.lua:    {core}')
    print(text(result.stdout).rstrip())
    if result.returncode != 0:
        print(text(result.stderr).rstrip())
        print('FAIL: built-in solo tests did not pass')
        return 1
    print('PASS: built-in solo tests')
    return 0


if __name__ == '__main__':
    sys.exit(main())
