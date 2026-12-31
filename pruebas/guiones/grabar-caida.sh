# Si la interfaz muere grabando, la grabación se corta y el archivo queda sano.
horyzon mostrar grabar; for i in 1 2 3 4 5 6; do mover $((i*200)) 600; sleep .5; done
echo "grabando: $(ls "$R" | grep -c horyzon-grabando)"; kill -9 $(interfaz); sleep 3
echo "tras la caída sigue grabando: $(pgrep -fc "wf-recorder.*$T")"; ffprobe -v error -show_entries format=duration -of csv=p=0 "$T"/videos/*.mp4
