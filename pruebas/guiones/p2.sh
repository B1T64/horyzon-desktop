. pruebas/encerrado.sh || exit 1
clic 700 1035; sleep 1.2; echo "abrió con el dock: $(niri msg windows | grep 'App ID')"; foto b-tras-clic
mover 960 600; sleep .8; foto c-escondido
mover 960 1079; sleep .9; foto d-asoma; clic 700 1035 der; sleep .8; foto d2-menu; wtype -k Escape; sleep .2
mover 960 600; clic 1508 26; sleep 1.6; foto e-cajon-mouse; clic 1508 26; sleep 1
echo "discord guardado en espacio $(niri msg -j windows | python3 -c "import json,sys;print([w['workspace_id'] for w in json.load(sys.stdin) if 'iscord' in w['app_id']])"), cajón es $(niri msg -j workspaces | python3 -c "import json,sys;print([w['id'] for w in json.load(sys.stdin) if w['name']=='cajon'])")"
avisar Discord com.discordapp.Discord "Mensaje de prueba" "Hola, esto es un <b>aviso</b>" "['r','Responder']"; sleep 1.2; foto g-aviso
