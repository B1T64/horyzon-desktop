// SPDX-License-Identifier: GPL-3.0-only
// IDEA de la luz nocturna de GNOME, wlsunset y Dux. Protocolo: wlr-gamma-control (licencia tipo MIT, Giulio Camuffo y Simon Ser).
// La curva es la aproximación de Tanner Helland a la luz de un cuerpo negro, escalada para que 6500 K sea blanco puro.
#include "equipo/luz.hpp"
#include "base/liberar.hpp"
#include "wlr-gamma-control.h"
#include <algorithm>
#include <cmath>
#include <cstring>
#include <limits>
#include <sys/mman.h>
#include <unistd.h>
#include <vector>
#include <wayland-client.h>

namespace horyzon {
namespace {
constexpr int masCalido = 1000; // kelvin: la aproximación vale desde ahí
Colores cuerpoNegro(double k) { // los números son los de Helland: sus curvas ajustadas a las medidas
    const double t = k / 100;
    const double r = t <= 66 ? 255 : 329.698727446 * std::pow(t - 60, -0.1332047592);
    const double g = t <= 66 ? 99.4708025861 * std::log(t) - 161.1195681661 : 288.1221695283 * std::pow(t - 60, -0.0755148492);
    const double b = t >= 66 ? 255 : t <= 19 ? 0 : 138.5177312231 * std::log(t - 10) - 305.0447927307;
    return {r, g, b};
}
}
Colores blanco(int kelvin) {
    if (kelvin >= Luz::normal) return {1, 1, 1};
    const auto c = cuerpoNegro(std::max(kelvin, masCalido)), n = cuerpoNegro(Luz::normal);
    Colores r;
    for (size_t i = 0; i < r.size(); ++i) r[i] = std::clamp(c[i] / n[i], 0., 1.);
    return r;
}

struct Luz::Dentro {
    struct Pantalla { wl_output *salida; zwlr_gamma_control_v1 *control = nullptr; uint32_t tamano = 0; };
    wl_display *pantalla = nullptr;
    wl_registry *registro = nullptr;
    zwlr_gamma_control_manager_v1 *gestor = nullptr;
    std::vector<std::unique_ptr<Pantalla>> todas;
    void soltar() { for (auto &p : todas) if (p->control) { zwlr_gamma_control_v1_destroy(p->control); p->control = nullptr; p->tamano = 0; } }
};

Luz::Luz() : d_(std::make_unique<Dentro>()) {
    if (!(d_->pantalla = wl_display_connect(nullptr))) return;
    static const wl_registry_listener reg{
        [](void *u, wl_registry *r, uint32_t n, const char *i, uint32_t) {
            auto &d = *static_cast<Dentro *>(u);
            if (!std::strcmp(i, wl_output_interface.name)) d.todas.push_back(std::make_unique<Dentro::Pantalla>(static_cast<wl_output *>(wl_registry_bind(r, n, &wl_output_interface, 1))));
            if (!std::strcmp(i, zwlr_gamma_control_manager_v1_interface.name)) d.gestor = static_cast<zwlr_gamma_control_manager_v1 *>(wl_registry_bind(r, n, &zwlr_gamma_control_manager_v1_interface, 1));
        },
        [](void *, wl_registry *, uint32_t) {}};
    d_->registro = wl_display_get_registry(d_->pantalla);
    wl_registry_add_listener(d_->registro, &reg, d_.get());
    wl_display_roundtrip(d_->pantalla);
}
Luz::~Luz() {
    if (!d_->pantalla) return;
    for (auto &p : d_->todas) liberar(p->control, p->salida);
    liberar(d_->gestor, d_->registro);
    wl_display_disconnect(d_->pantalla);
}

bool Luz::poner(int kelvin) {
    if (!d_->gestor) return false;
    if (kelvin >= normal) { d_->soltar(); return wl_display_roundtrip(d_->pantalla) >= 0; }
    static const zwlr_gamma_control_v1_listener l{
        [](void *u, zwlr_gamma_control_v1 *, uint32_t t) { static_cast<Dentro::Pantalla *>(u)->tamano = t; },
        [](void *u, zwlr_gamma_control_v1 *c) { auto &p = *static_cast<Dentro::Pantalla *>(u); zwlr_gamma_control_v1_destroy(c); p.control = nullptr; p.tamano = 0; }};
    bool falta = false;
    for (auto &p : d_->todas) if (!p->control) { p->control = zwlr_gamma_control_manager_v1_get_gamma_control(d_->gestor, p->salida); zwlr_gamma_control_v1_add_listener(p->control, &l, p.get()); falta = true; }
    if (falta) wl_display_roundtrip(d_->pantalla);
    const auto c = blanco(kelvin);
    bool bien = false;
    for (auto &p : d_->todas) {
        if (!p->control || p->tamano < 2) continue;
        constexpr double maximo = std::numeric_limits<uint16_t>::max();
        std::vector<uint16_t> tabla(size_t(p->tamano) * c.size());
        for (size_t k = 0; k < c.size(); ++k) for (uint32_t i = 0; i < p->tamano; ++i) tabla[k * p->tamano + i] = std::lround(maximo * i / (p->tamano - 1) * c[k]);
        const int fd = memfd_create("horyzon-luz", MFD_CLOEXEC);
        const ssize_t largo = tabla.size() * sizeof tabla[0];
        if (fd >= 0 && write(fd, tabla.data(), largo) == largo) { lseek(fd, 0, SEEK_SET); zwlr_gamma_control_v1_set_gamma(p->control, fd); bien = true; }
        if (fd >= 0) { wl_display_flush(d_->pantalla); close(fd); }
    }
    wl_display_roundtrip(d_->pantalla);
    return bien;
}
}
