. pruebas/encerrado.sh || exit 1
clic 700 1035; sleep 1; mover 960 1079; sleep .8; clic 700 1035 der; sleep .8; foto m1-menu
clic 700 878; sleep .8; echo "tras elegir en el menú: $(niri msg windows | grep -c 'brave') ventanas de brave"
mover 960 500; sleep 1; foto m2-sin-menu
kill -9 $(pgrep -P $QS -x horyzon); sleep 2.5; horyzon mostrar buscador rob; sleep .7; foto m3-revive
