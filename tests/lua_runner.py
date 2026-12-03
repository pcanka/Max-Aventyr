"""Shared helpers for the offline Lua test scripts in this folder. Python 3, no dependencies."""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TESTS = Path(__file__).resolve().parent


def find_lua() -> str:
    """Lua executable: $LUA, else lua5.1 / lua51 / lua on PATH."""
    env = os.environ.get('LUA')
    if env:
        return env
    for name in ('lua5.1', 'lua51', 'lua'):
        found = shutil.which(name)
        if found:
            return found
    sys.exit('No Lua interpreter found. Install Lua 5.1 (the WoW client runtime) '
             'and put it on PATH, or set LUA=/path/to/lua5.1')


def find_luac(lua: str) -> str | None:
    """Lua compiler: $LUAC, else a luac next to the interpreter or on PATH."""
    env = os.environ.get('LUAC')
    if env:
        return env
    folder = Path(lua).parent
    for name in ('luac5.1', 'luac51', 'luac'):
        for candidate in (folder / name, folder / (name + '.exe')):
            if candidate.is_file():
                return str(candidate)
        found = shutil.which(name)
        if found:
            return found
    return None


def run_lua(lua: str, chunk: bytes, timeout: int = 120,
            files: dict[str, bytes] | None = None) -> subprocess.CompletedProcess:
    """Run one Lua chunk in a fresh interpreter process (fresh Lua state).

    `files` are written next to the chunk; the working directory is that folder.
    """
    with tempfile.TemporaryDirectory() as tmp:
        for name, data in (files or {}).items():
            (Path(tmp) / name).write_bytes(data)
        script = Path(tmp) / 'chunk.lua'
        script.write_bytes(chunk)
        return subprocess.run([lua, str(script)], capture_output=True, cwd=tmp, timeout=timeout)


def text(data: bytes) -> str:
    return data.decode('utf-8', errors='replace')


def core_path(argv: list[str]) -> Path:
    """--core PATH selects another Core.lua (e.g. an older build); default is the repo's."""
    if '--core' in argv:
        return Path(argv[argv.index('--core') + 1]).resolve()
    return ROOT / 'Core.lua'
