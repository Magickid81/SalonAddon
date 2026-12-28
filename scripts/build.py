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
files = ['SalonAddon.toc', 'Media/GuildLogo.tga', 'Media/RoseHeader.blp', 'Media/RoseMinimap.blp', 'LIESMICH.txt', 'LICENSE.txt']
files += [line.strip() for line in toc.splitlines() if line.strip().endswith('.lua')]
assert len(files) == len(set(files))
texture = (addon / 'Media/GuildLogo.tga').read_bytes()
assert texture[2] == 2 and struct.unpack_from('<HH', texture, 12) == (1024, 1024)
assert texture[16:18] == bytes([32, 40]) and len(texture) == 18 + 1024*1024*4
assert texture[21::4].count(255) > 400000, 'Guild logo interior must be opaque'
icon = (addon / 'Media/RoseIcon.tga').read_bytes()
assert icon[2] == 2 and struct.unpack_from('<HH', icon, 12) == (128, 128)
assert icon[16:18] == bytes([32, 40]) and len(icon) == 18 + 128*128*4
assert all(alpha == 255 for alpha in icon[21::4]), 'Minimap icon must be opaque'
for name, dimension in [('RoseHeader.blp',128),('RoseMinimap.blp',32)]:
    data=(addon/'Media'/name).read_bytes()
    header=struct.unpack_from('<4sIBBBBII16I16I',data)
    assert header[:8]==(b'BLP2',1,3,8,2,1,dimension,dimension)
    offsets, lengths=header[8:24],header[24:40]
    position=1172
    for offset,length in zip(offsets,lengths):
        if offset==0:
            assert length==0
            continue
        assert offset==position and length==dimension*dimension*4
        assert all(alpha==255 for alpha in data[offset+3:offset+length:4])
        position+=length;dimension=max(1,dimension//2)
    assert position==len(data)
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
