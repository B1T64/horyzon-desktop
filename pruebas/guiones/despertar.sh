# SPDX-License-Identifier: GPL-3.0-only
# zona propia
# antes: unset TZ
# antes: PUERTO=$((18000+$$%2000)); export HORYZON_RED=http://127.0.0.1:$PUERTO; echo $PUERTO > "$T/puerto"
# antes: python3 -c "import json; f='$T/ajustes.json'; a=json.load(open(f)); a['clima']={'nombre':'Ushuaia','lat':-54.8,'lon':-68.3}; json.dump(a,open(f,'w'))"
# antes: : > "$T/dicho"; printf '#!/bin/sh\ntail -n0 -f "%s/dicho" & exec %s "$@"\n' "$T" "$HORYZON_MOTOR" > "$T/motor"; chmod +x "$T/motor"; export HORYZON_MOTOR=$T/motor
# Recién prendida o recién despierta: el clima llega aunque al entrar todavía no haya red, y la hora no se queda en la de antes de dormir.
# Para no dormir la PC de verdad: se cambia la zona horaria por debajo (el reloj queda viejo, igual que al despertar) y se le dice a la interfaz lo
# mismo que le dice el motor cuando la hora salta.
. pruebas/encerrado.sh || exit 1
. pruebas/comun.sh
es() { if [[ $2 == $3 ]]; then echo "bien  $1: $2"; else echo "MAL   $1: $2 (esperaba $3)"; FALLAS=$((FALLAS+1)); fi; }
iguales() { python3 -c "
from PIL import Image, ImageChops
a,b=(Image.open('$T/'+n+'.png').convert('L').crop((860,8,1060,46)) for n in ('$1','$2')); d=ImageChops.difference(a,b).point(lambda v: 255*(v>60)).getbbox(); print('no' if d else 'si')"; }
mkdir -p "$T/web/v1"; echo '{"current":{"temperature_2m":7.2,"weather_code":0},"daily":{"time":["2027-01-02"],"weather_code":[0],"temperature_2m_max":[9],"temperature_2m_min":[2]}}' > "$T/web/v1/forecast"
foto sinred; python3 -m http.server "$(cat "$T/puerto")" --bind 127.0.0.1 -d "$T/web" > "$T/web.log" 2>&1 & W=$!
for i in $(seq 45); do grep -q 'forecast.* 200' "$T/web.log" && break; command sleep 1; done; es "con la red de vuelta, el clima llega solo" "$(grep -q 'forecast.* 200' "$T/web.log" && echo si || echo no)" si
sleep 1; foto conred
while [ "$(date +%-S)" -gt 45 ]; do command sleep 1; done # que no cambie el minuto en el medio
foto antes; cp /usr/share/zoneinfo/Asia/Tokyo "$T/../despertar.zona"; sleep 1; foto vieja; es "el reloj solo no se entera" "$(iguales antes vieja)" si
echo '{"tipo":"saltoHora"}' >> "$T/dicho"; sleep 1.5; foto nueva; es "al despertar la hora se corrige en el momento" "$(iguales antes nueva)" no
N1=$(grep -c forecast "$T/web.log"); for i in $(seq 25); do [ "$(grep -c forecast "$T/web.log")" -gt "$N1" ] && break; command sleep 1; done; es "y el clima se vuelve a pedir" "$([ "$(grep -c forecast "$T/web.log")" -gt "$N1" ] && echo si || echo no)" si
kill $W; pkill -P "$(pgrep -P "$(interfaz)" -x horyzon)" tail; echo "fallas: $FALLAS"
