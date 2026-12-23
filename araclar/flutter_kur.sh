#!/usr/bin/env bash
# Sabitlenmiş Flutter sürümünü resmî depodan kurar.
set -euo pipefail
if ! grep -qs "$FLUTTER_SURUMU" "$HOME/flutter/version" "$HOME/flutter/bin/cache/flutter.version.json"; then
  rm -rf "$HOME/flutter"
  curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_SURUMU}-stable.tar.xz" | tar xJ -C "$HOME"
fi
echo "$HOME/flutter/bin" >> "$GITHUB_PATH"
"$HOME/flutter/bin/flutter" --disable-analytics >/dev/null
"$HOME/flutter/bin/flutter" --version
