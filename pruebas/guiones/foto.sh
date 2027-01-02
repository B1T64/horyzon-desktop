# SPDX-License-Identifier: GPL-3.0-only
# a mano: es para mirar las imágenes
. pruebas/encerrado.sh || exit 1
ventana org.gnome.Nautilus "Carpeta personal"; sleep .8; horyzon mostrar buscador rob; sleep .8; foto buscador; wtype -k Escape; horyzon cajon discord; sleep 1.4; horyzon cajon discord; sleep .6; niri msg action close-window; sleep .8; foto escritorio
echo "Brave usa: $(grep -h ^Exec "$OLDPWD/datos/share/applications/brave-browser.desktop" datos/share/applications/brave-browser.desktop 2>/dev/null | head -1)"
