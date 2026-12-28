"""Package only the distributable addon, with native ZIP forward slashes."""
from pathlib import Path
import hashlib
import json
import struct
import zipfile

root = Path(__file__).resolve().parents[1]
addon = root / 'addon' / 'SalonAddon'
version = json.loads((root / 'package.json').read_text(encoding='utf-8'))['version']
toc = (addon / 'SalonAddon.toc').read_text(encoding='utf-8')
assert f'## Version: {version}' in toc
assert f'S.version="{version}"' in (addon/'Owners.lua').read_text(encoding='utf-8')
files = ['SalonAddon.toc', 'Media/GuildLogo.tga', 'LIESMICH.txt', 'LICENSE.txt']
files += [line.strip() for line in toc.splitlines() if line.strip().endswith('.lua')]
assert len(files) == len(set(files))
texture = (addon / 'Media/GuildLogo.tga').read_bytes()
assert texture[2] == 2 and struct.unpack_from('<HH', texture, 12) == (1024, 1024)
assert texture[16:18] == bytes([32, 40]) and len(texture) == 18 + 1024*1024*4
artifacts = root / 'artifacts'
artifacts.mkdir(exist_ok=True)
output = artifacts / f'SalonAddon-Forever-{version}.zip'
with zipfile.ZipFile(output, 'w', compression=zipfile.ZIP_DEFLATED) as archive:
    for name in files:
        archive.write(root/'LICENSE' if name == 'LICENSE.txt' else addon/name, 'SalonAddon/' + name)
with zipfile.ZipFile(output) as archive:
    assert archive.testzip() is None
    assert archive.namelist() == ['SalonAddon/' + name for name in files]
manifest = {'version': version, 'interface': 16001, 'gameTested': False,
            'zip': output.name, 'sha256': hashlib.sha256(output.read_bytes()).hexdigest(),
            'files': [{'name': name, 'sha256': hashlib.sha256((root/'LICENSE' if name=='LICENSE.txt' else addon/name).read_bytes()).hexdigest()} for name in files]}
(artifacts / 'manifest.json').write_text(json.dumps(manifest, indent=2), encoding='utf-8')
print(f'{output.name}: {len(files)} Dateien, ZIP geprüft, {output.stat().st_size:,} Bytes')
