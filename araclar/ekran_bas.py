"""Deneme ekranlarını küçültüp iş kaydına yazar; böylece indirmeden bakılır."""

import base64
import io
from pathlib import Path

from PIL import Image

for f in sorted(Path("cikti").rglob("*.png")):
    try:
        i = Image.open(f).convert("RGB")
    except OSError as e:
        # Görüntüsü gizlenen ekranda (kilit) dosya boş kalır.
        print(f"{f.stem} okunamadı: {e}")
        continue
    i.thumbnail((900, 900))
    b = io.BytesIO()
    i.save(b, "JPEG", quality=62)
    print(f"@@EKRAN {f.parent.name}_{f.stem} {base64.b64encode(b.getvalue()).decode()}")
