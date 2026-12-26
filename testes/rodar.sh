#!/bin/bash
# Roda as partes dos testes em paralelo. GODOT=caminho para usar outra Godot.
cd "$(dirname "$0")/.."; G=${GODOT:-"$HOME/.steam/debian-installation/steamapps/common/Godot Engine/godot.x11.opt.tools.64"}; p=(); f=0
for x in regras noite1 noite3 noite5; do (o=$(timeout 100 "$G" --headless --audio-driver Dummy --path . -s testes/regras.gd -- $x 2>&1); r=$?; echo "== $x"; grep -E '^  |FALHAS|SCRIPT|Parse' <<<"$o" | grep -v ' at:'; exit $r) & p+=($!); done
for x in "${p[@]}"; do wait $x || f=1; done; [ $f = 0 ] && echo "TUDO CERTO" || echo "TEM FALHA"; exit $f
