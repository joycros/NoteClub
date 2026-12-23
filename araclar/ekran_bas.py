"""Deneme ekranlarını küçültüp iş kaydına yazar; böylece indirmeden bakılır."""

import base64
import io
from pathlib import Path

from PIL import Image

for f in sorted(Path("cikti").glob("*.png")):
    i = Image.open(f).convert("RGB")
    i.thumbnail((900, 900))
    b = io.BytesIO()
    i.save(b, "JPEG", quality=62)
    print(f"@@EKRAN {f.stem} {base64.b64encode(b.getvalue()).decode()}")
