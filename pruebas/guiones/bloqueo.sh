. pruebas/encerrado.sh || exit 1
ventana secreta "documento privado"; sleep .8
horyzon mostrar bloqueo; sleep 1.5; foto 1-bloqueado
wtype "EQUIVOCADA"; sleep .3; foto 2-escribiendo; wtype -k Return; sleep 1; foto 3-mal; echo "tras contraseña mala: $([ -e $R/horyzon-bloqueado-$N ] && echo sigue bloqueado || echo ABIERTO)"
horyzon mostrar buscador; sleep .4
kill -9 $(interfaz); sleep .15; foto 4-interfaz-muerta; sleep 3; foto 5-revivida; echo "tras matar la interfaz: $([ -e $R/horyzon-bloqueado-$N ] && echo sigue bloqueado || echo ABIERTO)"
wtype "prueba"; wtype -k Return; sleep 1.5; foto 6-abierto; echo "tras la buena: $([ -e $R/horyzon-bloqueado-$N ] && echo SIGUE BLOQUEADO || echo abierto)"
