// SPDX-License-Identifier: GPL-3.0-only
// IDEA de las vistas previas de Dash to Panel y de la barra de Windows. Protocolos: ext-image-copy-capture y ext-foreign-toplevel-list.
// Quickshell solo sabe pedirlas a Hyprland; esto funciona en niri. La copia se achica en memoria y la grande se descarta.
#include "ventanas/miniaturas.hpp"
#include "base/liberar.hpp"
#include "ext-foreign-toplevel-list.h"
#include "ext-image-capture-source.h"
#include "ext-image-copy-capture.h"
#include <chrono>
#include <cstring>
#include <fcntl.h>
#include <fstream>
#include <poll.h>
#include <sys/eventfd.h>
#include <sys/mman.h>
#include <unistd.h>
#include <wayland-client.h>

namespace horyzon {
namespace {
using namespace std::chrono_literals;
constexpr auto plazo = 400ms;         // para toda la tanda: si el motor de ventanas no contesta, se sigue sin fotos
constexpr uint32_t ladoMaximo = 8192; // en puntos: más que eso no es una ventana, es un dato roto
constexpr int bytesPorPunto = 4;      // los cuatro formatos que se aceptan: 8 bits por color y uno de relleno
constexpr int colores = 3;            // rojo, verde y azul: el relleno no se guarda

struct Todo {
    wl_shm *shm = nullptr;
    ext_foreign_toplevel_list_v1 *lista = nullptr;
    ext_foreign_toplevel_image_capture_source_manager_v1 *fuentes = nullptr;
    ext_image_copy_capture_manager_v1 *copias = nullptr;
    std::map<ext_foreign_toplevel_handle_v1 *, std::string> ventanas;
};
struct Sesion { uint32_t ancho = 0, alto = 0, formato = 0; bool hayFormato = false, lista = false, cerrada = false, copiada = false, fallo = false; };

// Espera a que pase algo sin colgarse nunca: el motor de ventanas puede tardar o no contestar.
template <class F> bool esperar(wl_display *d, std::chrono::steady_clock::time_point fin, F ya) {
    while (!ya()) {
        while (wl_display_prepare_read(d)) if (wl_display_dispatch_pending(d) < 0) return false;
        if (ya()) { wl_display_cancel_read(d); return true; }
        wl_display_flush(d);
        const auto queda = std::chrono::duration_cast<std::chrono::milliseconds>(fin - std::chrono::steady_clock::now()).count();
        pollfd p{wl_display_get_fd(d), POLLIN, 0};
        if (queda <= 0 || poll(&p, 1, int(queda)) <= 0) { wl_display_cancel_read(d); return false; }
        if (wl_display_read_events(d) < 0 || wl_display_dispatch_pending(d) < 0) return false;
    }
    return true;
}
bool vuelta(wl_display *d, std::chrono::steady_clock::time_point fin) {
    bool ya = false;
    static const wl_callback_listener l{[](void *u, wl_callback *c, uint32_t) { *static_cast<bool *>(u) = true; wl_callback_destroy(c); }};
    wl_callback *c = wl_display_sync(d);
    wl_callback_add_listener(c, &l, &ya);
    esperar(d, fin, [&] { return ya; });
    if (!ya) wl_callback_destroy(c);
    return ya;
}

// Promedia cada bloque de puntos: se ve mucho mejor que saltear.
void guardar(const std::string &ruta, const uint8_t *p, uint32_t an, uint32_t al, int w, int h, bool rgb) {
    std::string s = "P6\n" + std::to_string(w) + " " + std::to_string(h) + "\n255\n";
    for (int y = 0; y < h; ++y)
        for (int x = 0; x < w; ++x) {
            const uint32_t x0 = uint64_t(x) * an / w, x1 = std::max<uint32_t>(x0 + 1, uint64_t(x + 1) * an / w), y0 = uint64_t(y) * al / h, y1 = std::max<uint32_t>(y0 + 1, uint64_t(y + 1) * al / h);
            uint32_t c[colores]{};
            for (uint32_t j = y0; j < y1; ++j) for (uint32_t i = x0; i < x1; ++i) for (int k = 0; k < colores; ++k) c[k] += p[(size_t(j) * an + i) * bytesPorPunto + (rgb ? k : colores - 1 - k)];
            for (const uint32_t v : c) s += char(v / ((x1 - x0) * (y1 - y0)));
        }
    std::ofstream(ruta, std::ios::binary) << s;
}

const ext_foreign_toplevel_handle_v1_listener alNombrar{
    [](void *, ext_foreign_toplevel_handle_v1 *) {}, [](void *, ext_foreign_toplevel_handle_v1 *) {},
    [](void *, ext_foreign_toplevel_handle_v1 *, const char *) {}, [](void *, ext_foreign_toplevel_handle_v1 *, const char *) {},
    [](void *u, ext_foreign_toplevel_handle_v1 *h, const char *i) { static_cast<Todo *>(u)->ventanas[h] = i; }};
const ext_foreign_toplevel_list_v1_listener alListar{
    [](void *u, ext_foreign_toplevel_list_v1 *, ext_foreign_toplevel_handle_v1 *h) { ext_foreign_toplevel_handle_v1_add_listener(h, &alNombrar, u); },
    [](void *, ext_foreign_toplevel_list_v1 *) {}};
const wl_registry_listener alRegistrar{
    [](void *u, wl_registry *g, uint32_t n, const char *i, uint32_t) {
        auto &t = *static_cast<Todo *>(u);
        const auto tomar = [&]<class T>(T *&x, const wl_interface &q) { if (!std::strcmp(i, q.name)) x = static_cast<T *>(wl_registry_bind(g, n, &q, 1)); };
        tomar(t.shm, wl_shm_interface);
        tomar(t.lista, ext_foreign_toplevel_list_v1_interface);
        tomar(t.fuentes, ext_foreign_toplevel_image_capture_source_manager_v1_interface);
        tomar(t.copias, ext_image_copy_capture_manager_v1_interface);
        if (t.lista && !std::strcmp(i, ext_foreign_toplevel_list_v1_interface.name)) ext_foreign_toplevel_list_v1_add_listener(t.lista, &alListar, u);
    },
    [](void *, wl_registry *, uint32_t) {}};
const ext_image_copy_capture_session_v1_listener alAbrir{
    [](void *u, ext_image_copy_capture_session_v1 *, uint32_t a, uint32_t b) { auto &s = *static_cast<Sesion *>(u); s.ancho = a; s.alto = b; },
    [](void *u, ext_image_copy_capture_session_v1 *, uint32_t f) {
        auto &s = *static_cast<Sesion *>(u);
        if (!s.hayFormato && (f == WL_SHM_FORMAT_XRGB8888 || f == WL_SHM_FORMAT_ARGB8888 || f == WL_SHM_FORMAT_XBGR8888 || f == WL_SHM_FORMAT_ABGR8888)) { s.formato = f; s.hayFormato = true; }
    },
    [](void *, ext_image_copy_capture_session_v1 *, wl_array *) {}, [](void *, ext_image_copy_capture_session_v1 *, uint32_t, wl_array *) {},
    [](void *u, ext_image_copy_capture_session_v1 *) { static_cast<Sesion *>(u)->lista = true; },
    [](void *u, ext_image_copy_capture_session_v1 *) { static_cast<Sesion *>(u)->cerrada = true; }};
const ext_image_copy_capture_frame_v1_listener alCopiar{
    [](void *, ext_image_copy_capture_frame_v1 *, uint32_t) {}, [](void *, ext_image_copy_capture_frame_v1 *, int32_t, int32_t, int32_t, int32_t) {},
    [](void *, ext_image_copy_capture_frame_v1 *, uint32_t, uint32_t, uint32_t) {},
    [](void *u, ext_image_copy_capture_frame_v1 *) { static_cast<Sesion *>(u)->copiada = true; },
    [](void *u, ext_image_copy_capture_frame_v1 *, uint32_t) { static_cast<Sesion *>(u)->fallo = true; }};

// Una conexión propia con el motor de ventanas, que dura una tanda y se corta sola.
struct Conexion {
    wl_display *d = wl_display_connect(nullptr);
    wl_registry *registro = nullptr;
    std::chrono::steady_clock::time_point fin = std::chrono::steady_clock::now() + plazo;
    Todo t;
    bool sirve = false; // contestó y sabe copiar ventanas
    Conexion() {
        if (!d) return;
        registro = wl_display_get_registry(d);
        wl_registry_add_listener(registro, &alRegistrar, &t);
        sirve = vuelta(d, fin) && t.shm && t.lista && t.fuentes && t.copias && vuelta(d, fin);
    }
    ~Conexion() {
        if (!d) return;
        for (const auto &[h, i] : t.ventanas) liberar(h);
        liberar(t.shm, t.lista, t.fuentes, t.copias, registro);
        wl_display_disconnect(d);
    }
    Conexion(const Conexion &) = delete;
    Conexion &operator=(const Conexion &) = delete;
    ext_foreign_toplevel_handle_v1 *ventana(Id id) const {
        ext_foreign_toplevel_handle_v1 *cual = nullptr;
        for (const auto &[h, i] : t.ventanas) if (i == std::to_string(id)) cual = h;
        return cual;
    }
};

struct Memoria { // donde el motor de ventanas deja la copia
    size_t largo;
    int fd = memfd_create("horyzon-miniatura", MFD_CLOEXEC);
    void *m = MAP_FAILED;
    explicit Memoria(size_t n) : largo(n) { if (fd >= 0 && !ftruncate(fd, off_t(n))) m = mmap(nullptr, n, PROT_READ, MAP_SHARED, fd, 0); }
    ~Memoria() { if (m != MAP_FAILED) munmap(m, largo); if (fd >= 0) close(fd); }
    Memoria(const Memoria &) = delete;
    Memoria &operator=(const Memoria &) = delete;
};

bool abrir(const Conexion &c, ext_image_copy_capture_session_v1 *ses, Sesion &s) {
    ext_image_copy_capture_session_v1_add_listener(ses, &alAbrir, &s);
    return esperar(c.d, c.fin, [&] { return s.lista || s.cerrada; }) && !s.cerrada && s.hayFormato && s.ancho && s.alto && s.ancho <= ladoMaximo && s.alto <= ladoMaximo;
}

bool copiar(const Conexion &c, ext_image_copy_capture_session_v1 *ses, Sesion &s, const Memoria &m) {
    if (m.m == MAP_FAILED) return false;
    auto *fondo = wl_shm_create_pool(c.t.shm, m.fd, int(m.largo));
    auto *b = wl_shm_pool_create_buffer(fondo, 0, int(s.ancho), int(s.alto), int(s.ancho) * bytesPorPunto, s.formato);
    auto *f = ext_image_copy_capture_session_v1_create_frame(ses);
    ext_image_copy_capture_frame_v1_add_listener(f, &alCopiar, &s);
    ext_image_copy_capture_frame_v1_attach_buffer(f, b);
    ext_image_copy_capture_frame_v1_damage_buffer(f, 0, 0, int(s.ancho), int(s.alto));
    ext_image_copy_capture_frame_v1_capture(f);
    const bool bien = esperar(c.d, c.fin, [&] { return s.copiada || s.fallo; }) && s.copiada;
    ext_image_copy_capture_frame_v1_destroy(f);
    wl_buffer_destroy(b);
    wl_shm_pool_destroy(fondo);
    return bien;
}

Miniatura achicar(const Sesion &s, const Memoria &m, Id id, const std::filesystem::path &carpeta, int maxAncho, int maxAlto) {
    static unsigned vez = 0;
    const double k = std::min({double(maxAncho) / s.ancho, double(maxAlto) / s.alto, 1.});
    const int w = std::max(1, int(s.ancho * k)), h = std::max(1, int(s.alto * k));
    const auto ruta = (carpeta / ("ventana-" + std::to_string(id) + "-" + std::to_string(++vez) + ".ppm")).string();
    guardar(ruta, static_cast<const uint8_t *>(m.m), s.ancho, s.alto, w, h, s.formato == WL_SHM_FORMAT_XBGR8888 || s.formato == WL_SHM_FORMAT_ABGR8888);
    return {id, ruta, w, h};
}
}

std::vector<Miniatura> miniaturas(const std::vector<Id> &ids, const std::filesystem::path &carpeta, int maxAncho, int maxAlto) {
    std::vector<Miniatura> r;
    Conexion c;
    if (!c.sirve) return r;
    for (const Id id : ids) {
        auto *cual = c.ventana(id);
        if (!cual) continue;
        Sesion s;
        auto *fuente = ext_foreign_toplevel_image_capture_source_manager_v1_create_source(c.t.fuentes, cual);
        auto *ses = ext_image_copy_capture_manager_v1_create_session(c.t.copias, fuente, 0);
        if (abrir(c, ses, s))
            if (const Memoria m(size_t(s.ancho) * s.alto * bytesPorPunto); copiar(c, ses, s, m)) r.push_back(achicar(s, m, id, carpeta, maxAncho, maxAlto));
        ext_image_copy_capture_session_v1_destroy(ses);
        ext_image_capture_source_v1_destroy(fuente);
        // Los oyentes apuntan a la sesión de esta vuelta: que no quede ningún mensaje viejo en camino.
        if (!vuelta(c.d, c.fin)) break;
    }
    return r;
}

Retratista::Retratista(std::filesystem::path carpeta) : carpeta_(std::move(carpeta)), fd_(eventfd(0, EFD_CLOEXEC | EFD_NONBLOCK)) {}
Retratista::~Retratista() {
    if (hilo_.joinable()) hilo_.join();
    borrar();
    close(fd_);
}
void Retratista::borrar() const {
    std::error_code e;
    for (const auto &a : std::filesystem::directory_iterator(carpeta_, e)) if (a.path().extension() == ".ppm") std::filesystem::remove(a.path(), e);
}
void Retratista::pedir(std::vector<Id> ids, int maxAncho, int maxAlto) {
    ancho_ = maxAncho; alto_ = maxAlto;
    ids_ = std::move(ids);
    if (hilo_.joinable()) otra_ = true; else empezar();
}
void Retratista::empezar() {
    otra_ = false;
    borrar();
    if (!ids_.empty()) hilo_ = std::thread([this, ids = ids_, w = ancho_, h = alto_] { hechas_ = miniaturas(ids, carpeta_, w, h); eventfd_write(fd_, 1); });
}
std::optional<std::vector<Miniatura>> Retratista::buscar() {
    eventfd_t n;
    if (eventfd_read(fd_, &n) || !hilo_.joinable()) return std::nullopt;
    hilo_.join();
    if (otra_) { empezar(); return std::nullopt; } // ya no sirven
    return std::move(hechas_);
}
}
