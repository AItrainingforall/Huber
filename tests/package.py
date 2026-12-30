"""Build the single-folder WoW ZIP and check every member, without installing."""
from pathlib import Path
from tempfile import TemporaryDirectory
import hashlib
import os
import re
import sys
import xml.etree.ElementTree as ET
from zipfile import ZipFile, ZIP_DEFLATED
sys.path.insert(0, '.tools')
from lupa.lua51 import LuaRuntime

source = Path('Huber')
toc = (source / 'Huber.toc').read_text(encoding='utf-8')
version = re.search(r"(?m)^## Version: ([0-9.]+)$", toc)[1]
assert '## Interface: 16001' in toc and '## SavedVariablesPerCharacter: HuberDB' in toc
assert 'WuberDB' not in toc and 'X-Curse-Project-ID' not in toc
entries = [s for s in toc.splitlines() if s.endswith('.lua')]
assert sorted(entries)==sorted(f.name for f in source.glob('*.lua'))
binding=ET.parse(source/'Bindings.xml').find('Binding')
assert binding.attrib['name']=='HUBER_TOGGLE'
assert 'HUBER' in binding.text
files=[p for p in sorted(source.rglob('*')) if p.is_file()]
for p in files:
    assert p.suffix.lower() in {'.xml','.lua','.toc','.txt','.tga','.ttf'} or p.name=='LICENSE'
    assert not p.is_symlink()
    if p.suffix=='.lua':
        text=p.read_text(encoding='utf-8')
        assert not re.search(r'WuberDB|WuberNet|\bWuberAPI\b|SendChatMessage|AcceptTrade\(|CastSpellByName\(',text)
    if p.suffix=='.tga':
        hdr=p.read_bytes()[:18]
        assert hdr[2] in (2,10) and hdr[16]==32
        for pos in (12,14):
            n=int.from_bytes(hdr[pos:pos+2], 'little')
            assert n and n & (n-1)==0
for path in ('LICENSE','NOTICE.txt','Media/fonts/OFL.txt','Media/Hunter.tga','First Run.txt'):
    assert (source/path).is_file()
dist=Path('dist')
dist.mkdir(exist_ok=True)
target=dist/f'Huber-{version}.zip'
with ZipFile(target, 'w', compression=ZIP_DEFLATED, compresslevel=9) as z:
    for f in files: z.write(f, f.as_posix())
with ZipFile(target) as z, TemporaryDirectory() as temp:
    assert z.testzip() is None
    assert z.namelist()==[f.as_posix() for f in files]
    for f in files: assert z.read(f.as_posix())==f.read_bytes()
    z.extractall(temp)
    original=Path.cwd()
    try:
        os.chdir(temp)
        lua=LuaRuntime()
        lua.execute("H={}; CreateFrame=function() return {RegisterEvent=function() end,SetScript=function() end} end; SlashCmdList={}")
        for name in entries:
            lua.execute("assert(loadfile(...))('Huber', H)",'Huber/'+name)
        lua.execute("assert(SlashCmdList.HUBER and H.UI and H.UI.Screens and #H.PLACES>120)")
        print("Archive load passed,",len(entries),"Lua files,",lua.eval('#H.PLACES'),"places.")
    finally:
        os.chdir(original)
digest=hashlib.sha256(target.read_bytes()).hexdigest()
print(target, len(files), 'files,', target.stat().st_size, 'bytes')
print('SHA-256',digest)
