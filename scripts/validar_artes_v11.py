from pathlib import Path
import hashlib
import json
import sys
from PIL import Image

root = Path(__file__).resolve().parents[1]
art = root / 'assets/art'
manifest = json.loads((root / 'referencias/catalogo_v11.json').read_text(encoding='utf-8'))
assert len(manifest) == 150
ids = [f'{category}_{i:02d}' for category in ('cinema', 'animals', 'jobs', 'actions') for i in range(1, 26)]
preview = '--preview' in sys.argv
if not preview:
    ids += [item['id'] for item in manifest]
    ranges = {
        'animals': range(26, 51),
        'actions': range(26, 51),
        'cinema': range(126, 151),
        'games': range(51, 101),
        'series': range(1, 26),
        'tv': range(1, 26),
        'legends': range(1, 26),
    }
    ids += [f'{category}_{i:02d}' for category, numbers in ranges.items() for i in numbers]
assert len(ids) == len(set(ids)) == (100 if preview else 450)
seen = {}
errors = []
for id in ids:
    path = art / f'{id}.png'
    try:
        with Image.open(path) as source:
            if source.format != 'PNG' or source.size != (256, 256):
                raise ValueError('PNG 256x256 obrigatório')
            rgba = source.convert('RGBA')
            lo, hi = rgba.getchannel('A').getextrema()
            if lo != 0 or hi == 0:
                raise ValueError('sem transparência real ou imagem vazia')
            if any(rgba.getchannel('A').getpixel(p) != 0 for p in ((0,0),(255,0),(0,255),(255,255))):
                raise ValueError('cantos devem ser transparentes')
            digest = hashlib.sha256(rgba.tobytes()).hexdigest()
            if digest in seen:
                raise ValueError(f'arte duplicada de {seen[digest]}')
            seen[digest] = id
    except Exception as exc:
        errors.append(f'{id}: {exc}')
if errors:
    raise SystemExit('\n'.join(errors))
print(f'{len(ids)} imagens PNG únicas verificadas. Revisão artística humana ainda necessária.')
