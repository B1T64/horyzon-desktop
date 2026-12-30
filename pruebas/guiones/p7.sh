ventana brave-browser B; sleep .8; mover 960 1079; sleep .6; clic 700 1035 der; sleep .5; clic 700 846; sleep 1; echo "ventanas de brave (espero 2): $(niri msg windows | grep -c 'App ID.*brave')"
mover 960 500; sleep .7; tero guardar; sleep .8; echo "a la vista tras guardar (espero 1): $(niri msg -j windows | python3 -c "import json,sys;print(sum(w['workspace_id']!=1 for w in json.load(sys.stdin)))")"
tero guardar; sleep .8; echo "tras devolver (espero 2): $(niri msg -j windows | python3 -c "import json,sys;print(sum(w['workspace_id']!=1 for w in json.load(sys.stdin)))")"
niri msg action focus-workspace 1; sleep .5; echo "nunca queda en el cajón: $(niri msg -j workspaces | python3 -c "import json,sys;print([w['name'] for w in json.load(sys.stdin) if w['is_focused']])")"
