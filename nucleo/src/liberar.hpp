// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <wayland-client.h>

namespace horyzon {
// wl_display_disconnect no libera los objetos que se crearon: va esto justo antes. Al motor de ventanas no hace falta avisarle, porque se corta la conexión.
void liberar(auto *...objetos) { ((objetos ? wl_proxy_destroy(reinterpret_cast<wl_proxy *>(objetos)) : void()), ...); }
}
