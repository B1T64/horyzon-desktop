// SPDX-License-Identifier: GPL-3.0-only
// Mouse y portapapeles de mentira para las pruebas en la pantalla invisible.
//   simulador mouse X Y [izq|der|med]     simulador copiar TEXTO [secreto]
#include "ext-data-control.h"
#include "virtual-pointer.h"
#include <chrono>
#include <cstdio>
#include <cstring>
#include <string>
#include <thread>
#include <unistd.h>
#include <wayland-client.h>
using namespace std::chrono_literals;
static wl_seat *asiento; static zwlr_virtual_pointer_manager_v1 *punteros; static ext_data_control_manager_v1 *copias; static std::string texto; static bool fin;
int main(int n, char **v) {
    if (n < 3) return 2;
    wl_display *d = wl_display_connect(nullptr);
    if (!d) return 1;
    static const wl_registry_listener reg{[](void *, wl_registry *r, uint32_t id, const char *i, uint32_t) {
        if (!std::strcmp(i, "wl_seat")) asiento = static_cast<wl_seat *>(wl_registry_bind(r, id, &wl_seat_interface, 1));
        if (!std::strcmp(i, "zwlr_virtual_pointer_manager_v1")) punteros = static_cast<zwlr_virtual_pointer_manager_v1 *>(wl_registry_bind(r, id, &zwlr_virtual_pointer_manager_v1_interface, 1));
        if (!std::strcmp(i, "ext_data_control_manager_v1")) copias = static_cast<ext_data_control_manager_v1 *>(wl_registry_bind(r, id, &ext_data_control_manager_v1_interface, 1));
    }, [](void *, wl_registry *, uint32_t) {}};
    wl_registry_add_listener(wl_display_get_registry(d), &reg, nullptr);
    wl_display_roundtrip(d);
    if (std::string(v[1]) == "mouse" && n >= 4 && punteros) {
        auto *p = zwlr_virtual_pointer_manager_v1_create_virtual_pointer(punteros, asiento);
        const int x = std::atoi(v[2]), y = std::atoi(v[3]);
        for (int k = 1; k >= 0; --k) { zwlr_virtual_pointer_v1_motion_absolute(p, 1, x - k, y - k * 2 < 0 ? 0 : y - k * 2, 1920, 1080); zwlr_virtual_pointer_v1_frame(p); wl_display_roundtrip(d); std::this_thread::sleep_for(40ms); }
        if (n >= 5) for (int e = 1; e >= 0; --e) { zwlr_virtual_pointer_v1_button(p, 2, v[4][0] == 'd' ? 0x111 : v[4][0] == 'm' ? 0x112 : 0x110, e); zwlr_virtual_pointer_v1_frame(p); wl_display_roundtrip(d); std::this_thread::sleep_for(40ms); }
        return 0;
    }
    if (std::string(v[1]) == "copiar" && copias) {
        texto = v[2];
        auto *s = ext_data_control_manager_v1_create_data_source(copias);
        static const ext_data_control_source_v1_listener l{[](void *, ext_data_control_source_v1 *, const char *, int32_t fd) { if (write(fd, texto.data(), texto.size()) < 0) std::perror("write"); close(fd); }, [](void *, ext_data_control_source_v1 *) { fin = true; }};
        ext_data_control_source_v1_add_listener(s, &l, nullptr);
        ext_data_control_source_v1_offer(s, "text/plain;charset=utf-8");
        if (n >= 4) ext_data_control_source_v1_offer(s, "x-kde-passwordManagerHint");
        ext_data_control_device_v1_set_selection(ext_data_control_manager_v1_get_data_device(copias, asiento), s);
        while (!fin && wl_display_dispatch(d) >= 0) {}
        return 0;
    }
    return 1;
}
