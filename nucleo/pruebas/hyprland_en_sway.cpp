// SPDX-License-Identifier: GPL-3.0-only
// Solo para las pruebas: deja correr a Hyprland como ventana de sway. Le faltan dos cosas: aceptar la versión 5 de xdg_wm_base,
// que es la que tiene sway (Hyprland pide la 6), y mandar el primer commit sin esperar a que llegue algo antes.
#include <cstdarg>
#include <cstring>
#include <wayland-client-core.h>
extern "C" wl_proxy *wl_proxy_marshal_flags(wl_proxy *p, uint32_t op, const wl_interface *i, uint32_t version, uint32_t flags, ...) {
    wl_argument a[20];
    int n = 0;
    va_list v;
    va_start(v, flags);
    for (const char *s = wl_proxy_get_interface(p)->methods[op].signature; *s && n < 20; ++s) {
        if (std::strchr("iufh", *s)) a[n++].u = va_arg(v, uint32_t);
        else if (std::strchr("sona", *s)) a[n++].s = va_arg(v, const char *);
    }
    va_end(v);
    if (!op && i && !std::strcmp(wl_proxy_get_class(p), "wl_registry") && !std::strcmp(i->name, "xdg_wm_base") && version > 5) a[2].u = version = 5;
    wl_proxy *r = wl_proxy_marshal_array_flags(p, op, i, version, flags, a);
    if (op == 6 && !std::strcmp(wl_proxy_get_class(p), "wl_surface")) wl_display_flush(wl_proxy_get_display(p)); // 6: commit
    return r;
}
