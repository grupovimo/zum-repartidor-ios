#!/bin/zsh
# Saca capturas de cada pantalla en el simulador ya instalado (no crea ni borra simuladores).
# Uso: ./capturar.sh [pantalla ...]   (sin argumentos, todas las de pantallas.txt)
# Antes de usarlo, tomá el candado del simulador (ver README).
set -e
SIM=${SIM:-762618FE-D6AB-4A56-BC66-248224D158DC}
APP=${APP:-build/dd/Build/Products/Debug-iphonesimulator/ZumRepartidor.app}
ID=ar.com.zum.repartidor
cd "$(dirname "$0")"
mkdir -p capturas
xcrun simctl boot "$SIM" 2>/dev/null || true
xcrun simctl bootstatus "$SIM" -b >/dev/null
xcrun simctl install "$SIM" "$APP"
xcrun simctl status_bar "$SIM" override --time 21:14 --batteryState discharging --batteryLevel 100 --cellularBars 4 --wifiBars 3 --dataNetwork wifi >/dev/null
sacar() { # archivo pantalla
  xcrun simctl terminate "$SIM" $ID 2>/dev/null || true
  xcrun simctl launch "$SIM" $ID -pantalla "$2" >/dev/null
  local w=${ESPERA:-3}; [[ $2 == entregado || $2 == ir-al-* || $2 == chat || $2 == llamada ]] && w=5
  sleep $w
  xcrun simctl io "$SIM" screenshot "capturas/$1.png" >/dev/null 2>&1
  echo "capturas/$1.png"
}
if (( $# )); then lista=($@); else lista=(${(f)"$(grep -v '^#' pantallas.txt)"}); fi
for p in $lista; do sacar $p $p; done
xcrun simctl status_bar "$SIM" clear >/dev/null 2>&1 || true
