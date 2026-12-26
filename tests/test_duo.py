"""Two-client simulation for Max Äventyr. Python 3, no dependencies.

Each client is its own Lua process (WoW API mock + Core.lua + tests/duo_driver.lua).
This script plays the server: it relays every addon message to both clients (WoW echoes
your own PARTY addon messages back to you) and checks what each player sees.

Regression for the v1.12.10 bug where Flaskan lines reached only Drazzo because delivery
depended on strict sender/name matching: every combination of Forever name format and
sender format must pair the two clients and show Flaskan remarks on both.

Usage: python tests/test_duo.py [--core PATH]      (LUA=/path/to/lua5.1)
"""
from __future__ import annotations

import subprocess
import sys
import tempfile
from pathlib import Path

from lua_runner import TESTS, core_path, find_lua, text

DRAZZO = ('Drazzo', 'Oathkeeper', 'PALADIN')
ROFFEL = ('Roffel', 'Toffel', 'WARRIOR')
NAME_FORMATS = {  # how UnitName / UnitFullName report a character
    'A': lambda f, l: dict(name=f'{f} {l}', first=f, last=l),
    'B': lambda f, l: dict(name=f'{f} {l}', first=f'{f} {l}', last=None),
    'C': lambda f, l: dict(name=f, first=f, last=l),
}
SENDERS = {  # how CHAT_MSG_ADDON writes the sender
    'plain': lambda f, l: f, 'realm': lambda f, l: f'{f}-Forever', 'full': lambda f, l: f'{f} {l}',
    'dash': lambda f, l: f'{f}-{l}', 'fullrealm': lambda f, l: f'{f} {l}-Forever',
}


def unit_lua(char, fmt, level=32):
    f, l, cls = char
    u = NAME_FORMATS[fmt](f, l)
    last = 'nil' if u['last'] is None else f'"{u["last"]}"'
    return f'{{name="{u["name"]}",first="{u["first"]}",last={last},class="{cls}",level={level}}}'


class Client:
    def __init__(self, lua, core, me, me_fmt, other=None, other_fmt='A', sender=None, extra_party=False):
        self.me, self.sender = me, sender
        units = f'player={unit_lua(me, me_fmt)}'
        if other:
            units += f',party1={unit_lua(other, other_fmt)}'
        if extra_party:
            units += ',party2={name="Stranger",first="Stranger",last="Danger",class="MAGE",level=30}'
        chunk = ((TESTS / 'wow_stubs.lua').read_text(encoding='utf-8') + f'\nSTUB.units={{{units}}}\n'
                 + core + '\n' + (TESTS / 'duo_driver.lua').read_text(encoding='utf-8'))
        self.dir = tempfile.TemporaryDirectory()
        path = Path(self.dir.name) / 'client.lua'
        path.write_text(chunk, encoding='utf-8')
        self.p = subprocess.Popen([lua, str(path)], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                  stderr=subprocess.STDOUT, text=True, encoding='utf-8', cwd=self.dir.name)
        self.msgs = []
        if extra_party:
            self.cmd('setgroup', '3')
        elif other:
            self.cmd('setgroup', '2')
        self.cmd('fire', 'ADDON_LOADED', 'Brotherhood'); self.cmd('fire', 'PLAYER_LOGIN')

    def cmd(self, *args):
        self.p.stdin.write('\t'.join(args) + '\n'); self.p.stdin.flush()
        out = []
        while True:
            line = self.p.stdout.readline()
            if line == '':
                raise RuntimeError('client died: ' + ' | '.join(out[-5:]))
            line = line.rstrip('\n')
            if line == 'OK':
                break
            if line.startswith('ERR\t'):
                raise RuntimeError(line)
            out.append(line)
        return out

    def drain(self):
        return [l.split('\t', 1)[1] for l in self.cmd('drain') if l.startswith('MSG\t')]

    def state(self):
        row = self.cmd('state')[0]
        return dict(kv.split('=', 1) for kv in row.split('\t'))

    def lines(self):
        return int(self.cmd('lines')[0].split('\t')[1])

    def close(self):
        try:
            self.p.stdin.close(); self.p.wait(timeout=5)
        except Exception:
            self.p.kill()
        self.dir.cleanup()


def route(a, b, sender_fmt, seconds, step=1):
    """Advance both clients and relay messages (each sees its own too, as in WoW)."""
    for _ in range(int(seconds / step)):
        a.cmd('run', str(step)); b.cmd('run', str(step))
        moved = True
        while moved:
            moved = False
            for src in (a, b):
                for m in src.drain():
                    moved = True
                    f, l, _ = src.me
                    for dst in (src, b if src is a else a):
                        dst.cmd('fire', 'CHAT_MSG_ADDON', 'Brotherhood111', m, 'PARTY', SENDERS[sender_fmt](f, l))


def main():
    lua = find_lua()
    core = core_path(sys.argv).read_text(encoding='utf-8')
    results = []

    def check(name, fn):
        try:
            fn(); results.append((True, name))
        except Exception as e:  # noqa: BLE001
            results.append((False, f'{name}: {e}'))

    combos = [(d, r) for d, r in (('A', 'A'), ('B', 'B'), ('C', 'C'), ('A', 'B'), ('B', 'A'))]
    for fd, fr in combos:
        for sf in SENDERS:
            def case(fd=fd, fr=fr, sf=sf):
                d = Client(lua, core, DRAZZO, fd, ROFFEL, fr)
                r = Client(lua, core, ROFFEL, fr, DRAZZO, fd)
                try:
                    route(d, r, sf, 20)
                    sd, sr = d.state(), r.state()
                    assert sd['sync'] == 'true' and sr['sync'] == 'true', f'sync {sd["sync"]}/{sr["sync"]}'
                    assert sd['duo'] == 'true' and sr['duo'] == 'true', 'duo not recognised'
                    assert sd['lead'] != sr['lead'], 'exactly one client must lead'
                    b = (d.lines(), r.lines())
                    for c in (d, r):
                        c.cmd('flask', 'death', 'auto', 'Self')
                    route(d, r, sf, 2)
                    got = (d.lines() - b[0], r.lines() - b[1])
                    assert got[0] >= 1 and got[1] >= 1, f'Flaskan lines per client {got}'
                finally:
                    d.close(); r.close()
            check(f'duo names {fd}/{fr}, sender {sf}: paired, one lead, Flaskan on both', case)

    def solo_case():
        s = Client(lua, core, DRAZZO, 'A')
        try:
            s.cmd('slash', 'start'); s.cmd('run', '30')
            st = s.state()
            assert st['duo'] == 'false' and st['lead'] == 'true' and st['active'] == 'true', st
            b = s.lines(); s.cmd('flask', 'death', 'auto', 'Self')
            assert s.lines() > b, 'no local Flaskan line when alone'
            assert not any(m.startswith(('H16', 'F193', 'I16')) for m in s.drain()), 'duo traffic while alone'
        finally:
            s.close()
    check('solo: no partner needed, remarks are local, nothing duo-related is sent', solo_case)

    def third_case():
        d = Client(lua, core, DRAZZO, 'A', ROFFEL, 'A', extra_party=True)
        try:
            d.cmd('run', '20')
            st = d.state()
            assert st['duo'] == 'false', 'a third player must switch duo features off'
            assert not any(m.startswith(('H16', 'F193', 'I16')) for m in d.drain())
        finally:
            d.close()
    check('third player in the group switches duo features off', third_case)

    def partner_case():
        d = Client(lua, core, DRAZZO, 'A', ('Bob', 'Builder', 'MAGE'), 'A')
        try:
            assert d.state()['duo'] == 'false', 'Bob is not the default partner'
            d.cmd('slash', 'partner Bob'); st = d.state()
            assert st['duo'] == 'true' and st['partner'] == 'Bob', st
            d.cmd('slash', 'partner none'); assert d.state()['duo'] == 'false'
            d.cmd('slash', 'partner max'); assert d.state()['partner'] == 'Roffel'
        finally:
            d.close()
    check('/bh partner <name>, none and max change who counts as the duo', partner_case)

    def mismatch_case():
        d = Client(lua, core, DRAZZO, 'A', ROFFEL, 'A')
        try:
            d.cmd('fire', 'CHAT_MSG_ADDON', 'Brotherhood111', 'V119:1.12.10', 'PARTY', 'Roffel')
            assert d.state()['sync'] == 'false', 'old version must not enable duo sync'
        finally:
            d.close()
    check('a partner on another version does not enable duo sync', mismatch_case)

    def migrate_case():
        old = ("BrotherhoodDB={schema=1,version='1.12.10',day=2,active=true,deaths=7,quests=12,bosses=3,runs=4,playtime=5000,"
               "flaskan=true,partyHumor=true,done={['1']=true},extra={{name='Extra',day=1,level=30,kind='quest'}},"
               "ach={tier_quests1=true},hostMode=true,startLevel=30}\n")
        chunk = ((TESTS / 'wow_stubs.lua').read_text(encoding='utf-8') + '\n' + old + core
                 + '\nSTUB.fire("ADDON_LOADED","Brotherhood"); STUB.fire("PLAYER_LOGIN")\n'
                 + 'assert(db.active==true and db.v113 and db.deaths==7 and db.quests==12 and db.ach.tier_quests1)\n'
                 + 'assert(db.history and #db.history==1, "LAN campaign archived")\n'
                 + 'local ok,err=STUB.run(30,0.5); assert(ok==true,err); assert(STUB.count("error")==0)\nio.stdout:write("MIGRATED\\n")\n')
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'm.lua'; path.write_text(chunk, encoding='utf-8')
            p = subprocess.run([lua, str(path)], capture_output=True, cwd=tmp, timeout=120)
        assert b'MIGRATED' in p.stdout, text(p.stdout + p.stderr)[-400:]
    check('a saved v1.12.x database migrates: stats kept, LAN archived, no errors', migrate_case)

    failed = [r for ok, r in results if not ok]
    for ok, name in results:
        print(('PASS  ' if ok else 'FAIL  ') + name)
    print(f'\n{len(results)} checks: {len(failed)} failed')
    sys.exit(1 if failed else 0)


if __name__ == '__main__':
    main()
