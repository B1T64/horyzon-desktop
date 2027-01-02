# instalado
. pruebas/encerrado.sh || exit 1
sleep 1; foto 1-inicio; horyzon mostrar control; sleep .8; foto 2-control; wtype -k Escape
niri msg -j outputs | head -c 200; echo; ls ~/.config/horyzon
