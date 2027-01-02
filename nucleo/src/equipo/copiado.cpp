// SPDX-License-Identifier: GPL-3.0-only
// IDEA de Klipper (plasma-workspace/klipper, KDE) y de core/internal/clipboard/watch.go de Dux (MIT, Avenge Media).
// Se copia su regla de no guardar lo que un gestor de contraseñas marca como secreto.
// MEJORADO: Dux se despierta cada 100 ms para ver si hay algo; acá se duerme hasta que se copia. Nada se escribe en disco.
#include "equipo/copiado.hpp"
#include "base/liberar.hpp"
#include "ext-data-control.h"
#include <algorithm>
#include <cerrno>
#include <csignal>
#include <cstring>
#include <fcntl.h>
#include <map>
#include <unistd.h>
#include <wayland-client.h>

namespace horyzon {
namespace {
constexpr size_t deAPedazos = 16 * kibi; // bytes que se leen por vuelta
constexpr const char *marcaDeSecreto = "x-kde-passwordManagerHint"; // la de los gestores de contraseñas
constexpr unsigned esperaAlQuePega = 10; // segundos: si no termina de leer, el hijo que le escribe se va
}
bool Historial::agregar(std::string t, std::string tipo) {
    if (t.empty() || t.size() > (tipo.empty() ? largoMaximo : largoImagen) || (tipo.empty() && t.find_first_not_of(" \t\r\n") == std::string::npos)) return false;
    if (!copias_.empty() && copias_.front().texto == t) return false;
    bool fija = false;
    if (auto i = std::ranges::find(copias_, t, &Copia::texto); i != copias_.end()) { fija = i->fija; copias_.erase(i); }
    copias_.push_front({siguiente_++, std::move(t), fija, std::move(tipo)});
    recortar();
    return true;
}
void Historial::recortar() { // se van las más viejas que no estén fijas; la recién copiada, nunca
    const auto sacar = [this](size_t hay, size_t tope, bool soloImagenes) {
        for (size_t i = copias_.size(); hay > tope && i-- > 1;) if (!copias_[i].fija && (!soloImagenes || !copias_[i].tipo.empty())) { copias_.erase(copias_.begin() + i); --hay; }
    };
    sacar(std::ranges::count_if(copias_, [](const Copia &c) { return !c.tipo.empty(); }), maximoImagenes, true);
    sacar(copias_.size(), maximo, false);
}
bool Historial::fijar(unsigned long id) { auto i = std::ranges::find(copias_, id, &Copia::id); if (i == copias_.end()) return false; i->fija = !i->fija; return true; }
bool Historial::borrar(unsigned long id) { return std::erase_if(copias_, [&](const Copia &c) { return c.id == id; }) > 0; }
void Historial::vaciar() { std::erase_if(copias_, [](const Copia &c) { return !c.fija; }); }
const Copia *Historial::por(unsigned long id) const { auto i = std::ranges::find(copias_, id, &Copia::id); return i == copias_.end() ? nullptr : &*i; }

bool esSecreto(const std::vector<std::string> &t) { return std::ranges::find(t, marcaDeSecreto) != t.end(); }
std::string tipoDeTexto(const std::vector<std::string> &t) {
    for (const char *p : {"text/plain;charset=utf-8", "UTF8_STRING", "text/plain", "STRING", "TEXT"}) if (std::ranges::find(t, p) != t.end()) return p;
    return "";
}
std::string tipoDeImagen(const std::vector<std::string> &t) {
    for (const char *p : {"image/png", "image/webp", "image/jpeg"}) if (std::ranges::find(t, p) != t.end()) return p;
    return "";
}

struct Copiado::Dentro {
    std::function<void()> aviso;
    Historial *historial;
    wl_display *pantalla = nullptr;
    wl_registry *registro = nullptr;
    wl_seat *asiento = nullptr;
    ext_data_control_manager_v1 *gestor = nullptr;
    ext_data_control_device_v1 *aparato = nullptr;
    std::map<ext_data_control_offer_v1 *, std::vector<std::string>> ofertas;
    struct Lectura { std::string datos, tipo; };
    std::map<int, Lectura> tuberias;
    std::string propio;
    ext_data_control_source_v1 *fuente = nullptr;

    void recibir(ext_data_control_offer_v1 *o) {
        const auto tipos = ofertas[o];
        std::string tipo = tipoDeTexto(tipos);
        const std::string imagen = tipo.empty() ? tipoDeImagen(tipos) : "";
        if (tipo.empty()) tipo = imagen;
        if (tipo.empty() || esSecreto(tipos)) return;
        int p[2];
        if (pipe2(p, O_CLOEXEC | O_NONBLOCK) < 0) return;
        fcntl(p[1], F_SETFL, 0);
        ext_data_control_offer_v1_receive(o, tipo.c_str(), p[1]);
        wl_display_flush(pantalla);
        close(p[1]);
        for (auto &[fd, t] : tuberias) close(fd); // solo importa la última copia
        tuberias.clear();
        tuberias[p[0]].tipo = imagen;
    }
};

Copiado::Copiado(std::function<void()> alCambiar) : d_(std::make_unique<Dentro>()) {
    d_->aviso = std::move(alCambiar);
    d_->historial = &historial;
    d_->pantalla = wl_display_connect(nullptr);
    if (!d_->pantalla) return;
    static const wl_registry_listener reg{
        [](void *u, wl_registry *r, uint32_t n, const char *i, uint32_t) {
            auto &d = *static_cast<Dentro *>(u);
            if (!std::strcmp(i, wl_seat_interface.name) && !d.asiento) d.asiento = static_cast<wl_seat *>(wl_registry_bind(r, n, &wl_seat_interface, 1));
            if (!std::strcmp(i, ext_data_control_manager_v1_interface.name)) d.gestor = static_cast<ext_data_control_manager_v1 *>(wl_registry_bind(r, n, &ext_data_control_manager_v1_interface, 1));
        },
        [](void *, wl_registry *, uint32_t) {}};
    d_->registro = wl_display_get_registry(d_->pantalla);
    wl_registry_add_listener(d_->registro, &reg, d_.get());
    wl_display_roundtrip(d_->pantalla);
    if (!d_->gestor || !d_->asiento) return;
    static const ext_data_control_offer_v1_listener oferta{[](void *u, ext_data_control_offer_v1 *o, const char *t) { static_cast<Dentro *>(u)->ofertas[o].emplace_back(t); }};
    static const ext_data_control_device_v1_listener ap{
        [](void *u, ext_data_control_device_v1 *, ext_data_control_offer_v1 *o) { static_cast<Dentro *>(u)->ofertas[o]; ext_data_control_offer_v1_add_listener(o, &oferta, u); },
        [](void *u, ext_data_control_device_v1 *, ext_data_control_offer_v1 *o) {
            auto &d = *static_cast<Dentro *>(u);
            if (o && !d.fuente) d.recibir(o);
            std::erase_if(d.ofertas, [&](auto &x) { if (x.first == o) return false; ext_data_control_offer_v1_destroy(x.first); return true; });
        },
        [](void *u, ext_data_control_device_v1 *a) { ext_data_control_device_v1_destroy(a); static_cast<Dentro *>(u)->aparato = nullptr; },
        [](void *, ext_data_control_device_v1 *, ext_data_control_offer_v1 *) {}};
    d_->aparato = ext_data_control_manager_v1_get_data_device(d_->gestor, d_->asiento);
    ext_data_control_device_v1_add_listener(d_->aparato, &ap, d_.get());
    wl_display_roundtrip(d_->pantalla);
}
Copiado::~Copiado() {
    for (auto &[fd, t] : d_->tuberias) close(fd);
    if (!d_->pantalla) return;
    for (auto &[o, t] : d_->ofertas) liberar(o);
    liberar(d_->fuente, d_->aparato, d_->gestor, d_->asiento, d_->registro);
    wl_display_disconnect(d_->pantalla);
}
bool Copiado::activo() const { return d_->aparato; }
int Copiado::fd() const { return d_->pantalla ? wl_display_get_fd(d_->pantalla) : -1; }
bool Copiado::atender() { return wl_display_dispatch(d_->pantalla) >= 0 && (wl_display_flush(d_->pantalla) >= 0 || errno == EAGAIN); }
std::vector<int> Copiado::lecturas() const { std::vector<int> r; for (auto &[fd, t] : d_->tuberias) r.push_back(fd); return r; }

void Copiado::leer(int fd) {
    const auto i = d_->tuberias.find(fd);
    if (i == d_->tuberias.end()) return;
    char b[deAPedazos];
    for (;;) {
        const ssize_t n = read(fd, b, sizeof b);
        auto &l = i->second;
        if (n > 0) { l.datos.append(b, n); if (l.datos.size() <= (l.tipo.empty() ? historial.largoMaximo : historial.largoImagen)) continue; l.datos.clear(); }
        else if (n < 0 && (errno == EAGAIN || errno == EINTR)) return;
        auto t = std::move(l);
        d_->tuberias.erase(i);
        close(fd);
        if (historial.agregar(std::move(t.datos), std::move(t.tipo))) d_->aviso();
        return;
    }
}

void Copiado::poner(const std::string &t, const std::string &tipo) {
    if (!activo()) return;
    ofrecer(t, tipo, false);
    if (historial.agregar(t, tipo)) d_->aviso();
}
void Copiado::ponerSecreto(const std::string &t) { if (activo()) ofrecer(t, "", true); }
void Copiado::ofrecer(const std::string &t, const std::string &tipo, bool secreto) {
    static const ext_data_control_source_v1_listener f{
        [](void *u, ext_data_control_source_v1 *, const char *, int32_t fd) {
            // Un hijo escribe: si el que pega es lento, el escritorio no espera.
            const std::string &s = static_cast<Dentro *>(u)->propio;
            if (fork() == 0) {
                std::signal(SIGPIPE, SIG_DFL); alarm(esperaAlQuePega);
                for (size_t k = 0; k < s.size();) { const ssize_t n = write(fd, s.data() + k, s.size() - k); if (n <= 0) break; k += n; }
                _exit(0);
            }
            close(fd);
        },
        [](void *u, ext_data_control_source_v1 *s) { auto &d = *static_cast<Dentro *>(u); ext_data_control_source_v1_destroy(s); if (d.fuente == s) d.fuente = nullptr; }};
    auto *nueva = ext_data_control_manager_v1_create_data_source(d_->gestor);
    ext_data_control_source_v1_add_listener(nueva, &f, d_.get());
    if (!tipo.empty()) ext_data_control_source_v1_offer(nueva, tipo.c_str());
    else for (const char *m : {"text/plain;charset=utf-8", "text/plain", "UTF8_STRING", "STRING", "TEXT"}) ext_data_control_source_v1_offer(nueva, m);
    if (secreto) ext_data_control_source_v1_offer(nueva, marcaDeSecreto);
    d_->propio = t;
    d_->fuente = nueva;
    ext_data_control_device_v1_set_selection(d_->aparato, nueva);
    wl_display_flush(d_->pantalla);
}
}
