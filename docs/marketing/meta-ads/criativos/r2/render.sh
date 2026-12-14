#!/bin/sh
# Renderiza src/completo.html nos dois formatos com o Chrome headless. Uso: sh render.sh
cd "$(dirname "$0")"
CH="/c/Program Files/Google/Chrome/Application/chrome.exe"
SRC="file:///$(cd src && pwd -W)/completo.html"
"$CH" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 --virtual-time-budget=3000 \
  --window-size=1080,1350 --screenshot="$(pwd -W)/aprovaura_completo_1080x1350.png" "$SRC#feed"
"$CH" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 --virtual-time-budget=3000 \
  --window-size=1080,1920 --screenshot="$(pwd -W)/aprovaura_completo_1080x1920.png" "$SRC#reels"
for n in enem vestibular; do
SRCN="file:///$(cd src && pwd -W)/$n.html"
"$CH" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 --virtual-time-budget=3000 --window-size=1080,1350 --screenshot="$(pwd -W)/aprovaura_${n}_1080x1350.png" "$SRCN#feed"
"$CH" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 --virtual-time-budget=3000 --window-size=1080,1920 --screenshot="$(pwd -W)/aprovaura_${n}_1080x1920.png" "$SRCN#reels"
done
