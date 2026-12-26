#!/bin/bash
# Exporta o jogo para navegador e monta builds/web/faroleiro-web.zip, pronto para o Dokploy.
set -e
cd "$(dirname "$0")/.."
G=${GODOT:-"$HOME/.steam/debian-installation/steamapps/common/Godot Engine/godot.x11.opt.tools.64"}
D=builds/web
mkdir -p $D/site
"$G" --headless --path . --export-release Web "$D/site/index.html"
[ -s $D/site/index.wasm ] && [ -s $D/site/index.pck ]
gzip -9kf $D/site/index.wasm $D/site/index.pck $D/site/index.js
cp web/Dockerfile web/nginx.conf $D/
python3 - $D <<'P'
import sys, zipfile, pathlib
d = pathlib.Path(sys.argv[1])
with zipfile.ZipFile(d / "faroleiro-web.zip", "w", zipfile.ZIP_DEFLATED) as z:
    for f in [d / "Dockerfile", d / "nginx.conf", *sorted((d / "site").iterdir())]:
        z.write(f, f.relative_to(d))
P
ls -la $D/faroleiro-web.zip
