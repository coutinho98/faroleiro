#!/bin/bash
# Abre o jogo direto, sem o editor (e sem o mudo do editor).
cd "$(dirname "$0")"
exec "${GODOT:-$HOME/.steam/debian-installation/steamapps/common/Godot Engine/godot.x11.opt.tools.64}" --path . -- "$@"
