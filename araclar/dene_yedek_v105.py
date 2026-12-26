"""v1.0.5'ten geçiş: içi dolu eski sürümün üstüne kurulur, yedeği geri yüklenir."""

import os

os.environ["ESKI_SURUM"] = "v1.0.5"

import dene_yedek  # noqa: E402, F401
