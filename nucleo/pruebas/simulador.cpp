// SPDX-License-Identifier: GPL-3.0-only
// Mouse y portapapeles de mentira para las pruebas en la pantalla invisible.
//   simulador mouse X Y [izq|der|med [veces]]     simulador copiar TEXTO [secreto]     simulador arrastrar X1 Y1 X2 Y2 [der|izq [MS]] (MS: cuánto espera antes de soltar)     simulador imagen ARCHIVO.png     simulador tipos | pegar (qué ofrece lo copiado, o el texto)
#include "ext-data-control.h"
#include "virtual-pointer.h"
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <iterator>
#include <string>
#include <thread>
#include <unistd.h>
#include <wayland-client.h>
using namespace std::chrono_literals;
static wl_seat *asiento; static zwlr_virtual_pointer_manager_v1 *punteros; static ext_data_control_manager_v1 *copias; static std::string texto; static bool fin;
static unsigned ancho = 1920, alto = 1080; // lo que miden todas las pantallas juntas; HORYZON_EXTENSION=3200x1080 para otra cosa
int main(int n, char **v) {
    if (n < 2) return 2;
    if (const char *e = std::getenv("HORYZON_EXTENSION")) std::sscanf(e, "%ux%u", &ancho, &alto);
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
        for (int k = 1; k >= 0; --k) { zwlr_virtual_pointer_v1_motion_absolute(p, 1, x - k, y - k * 2 < 0 ? 0 : y - k * 2, ancho, alto); zwlr_virtual_pointer_v1_frame(p); wl_display_roundtrip(d); std::this_thread::sleep_for(40ms); }
        for (int veces = n >= 6 ? std::atoi(v[5]) : n >= 5; veces--;) for (int e = 1; e >= 0; --e) { zwlr_virtual_pointer_v1_button(p, 2, v[4][0] == 'd' ? 0x111 : v[4][0] == 'm' ? 0x112 : 0x110, e); zwlr_virtual_pointer_v1_frame(p); wl_display_roundtrip(d); std::this_thread::sleep_for(40ms); }
        return 0;
    }
    // Un puntero conectado y quieto: sin él, con el compositor lento, el mouse "aparece" en cada orden y los movimientos se pierden.
    if (std::string(v[1]) == "quieto" && punteros) {
        zwlr_virtual_pointer_manager_v1_create_virtual_pointer(punteros, asiento);
        while (wl_display_dispatch(d) != -1) {}
        return 0;
    }
    if ((std::string(v[1]) == "tipos" || std::string(v[1]) == "pegar") && copias) {
        static ext_data_control_offer_v1 *actual = nullptr;
        static const ext_data_control_offer_v1_listener o{[](void *, ext_data_control_offer_v1 *, const char *t) { texto += std::string(t) + " "; }};
        static const ext_data_control_device_v1_listener l{[](void *, ext_data_control_device_v1 *, ext_data_control_offer_v1 *x) { texto.clear(); ext_data_control_offer_v1_add_listener(x, &o, nullptr); },
            [](void *, ext_data_control_device_v1 *, ext_data_control_offer_v1 *x) { actual = x; }, [](void *, ext_data_control_device_v1 *) {}, [](void *, ext_data_control_device_v1 *, ext_data_control_offer_v1 *) {}};
        ext_data_control_device_v1_add_listener(ext_data_control_manager_v1_get_data_device(copias, asiento), &l, nullptr);
        wl_display_roundtrip(d); wl_display_roundtrip(d);
        if (v[1][0] == 'p' && actual) {
            int p[2];
            if (pipe(p)) return 1;
            ext_data_control_offer_v1_receive(actual, "text/plain;charset=utf-8", p[1]);
            wl_display_flush(d);
            close(p[1]);
            texto.clear();
            char b[4096];
            for (ssize_t k; (k = read(p[0], b, sizeof b)) > 0;) texto.append(b, k);
        }
        std::puts(texto.c_str());
        return 0;
    }
    if (std::string(v[1]) == "rueda" && n >= 3 && punteros) { // pasos: positivos hacia abajo
        auto *p = zwlr_virtual_pointer_manager_v1_create_virtual_pointer(punteros, asiento);
        const int pasos = std::atoi(v[2]);
        for (int k = 0; k < std::abs(pasos); ++k) {
            zwlr_virtual_pointer_v1_axis_source(p, WL_POINTER_AXIS_SOURCE_WHEEL);
            zwlr_virtual_pointer_v1_axis_discrete(p, uint32_t(k + 1), WL_POINTER_AXIS_VERTICAL_SCROLL, wl_fixed_from_int(pasos > 0 ? 15 : -15), pasos > 0 ? 1 : -1);
            zwlr_virtual_pointer_v1_frame(p); wl_display_roundtrip(d); std::this_thread::sleep_for(40ms);
        }
        return 0;
    }
    if (std::string(v[1]) == "arrastrar" && n >= 6 && punteros) {
        auto *p = zwlr_virtual_pointer_manager_v1_create_virtual_pointer(punteros, asiento);
        const double a[4] = {std::atof(v[2]), std::atof(v[3]), std::atof(v[4]), std::atof(v[5])};
        const auto listo = [&] { zwlr_virtual_pointer_v1_frame(p); wl_display_roundtrip(d); std::this_thread::sleep_for(30ms); };
        for (int k = 0; k <= 10; ++k) {
            zwlr_virtual_pointer_v1_motion_absolute(p, k, uint32_t(a[0] + (a[2] - a[0]) * k / 10), uint32_t(a[1] + (a[3] - a[1]) * k / 10), ancho, alto); listo();
            if (!k) { zwlr_virtual_pointer_v1_button(p, 1, (n >= 7 && v[6][0] == 'd' ? 0x111 : 0x110), 1); listo(); }
        }
        if (n >= 8) std::this_thread::sleep_for(std::chrono::milliseconds(std::atoi(v[7])));
        zwlr_virtual_pointer_v1_button(p, 12, (n >= 7 && v[6][0] == 'd' ? 0x111 : 0x110), 0); listo();
        return 0;
    }
    const bool imagen = std::string(v[1]) == "imagen";
    if (n >= 3 && (imagen || std::string(v[1]) == "copiar") && copias) {
        texto = v[2];
        if (imagen) { std::ifstream f(v[2], std::ios::binary); texto.assign(std::istreambuf_iterator<char>(f), {}); }
        auto *s = ext_data_control_manager_v1_create_data_source(copias);
        static const ext_data_control_source_v1_listener l{[](void *, ext_data_control_source_v1 *, const char *, int32_t fd) { for (size_t k = 0; k < texto.size();) { const ssize_t w = write(fd, texto.data() + k, texto.size() - k); if (w <= 0) break; k += w; } close(fd); }, [](void *, ext_data_control_source_v1 *) { fin = true; }};
        ext_data_control_source_v1_add_listener(s, &l, nullptr);
        ext_data_control_source_v1_offer(s, imagen ? "image/png" : "text/plain;charset=utf-8");
        if (n >= 4) ext_data_control_source_v1_offer(s, "x-kde-passwordManagerHint");
        ext_data_control_device_v1_set_selection(ext_data_control_manager_v1_get_data_device(copias, asiento), s);
        while (!fin && wl_display_dispatch(d) >= 0) {}
        return 0;
    }
    return 1;
}
