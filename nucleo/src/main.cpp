// SPDX-License-Identifier: GPL-3.0-only
// tero: motor de datos del escritorio. Duerme en poll() hasta que pasa algo; no tiene relojes propios.
// Entrada y salida: una línea JSON por mensaje. "tero <orden> [dato]" le habla al que ya está corriendo.
#include "aplicaciones.hpp"
#include "cajon.hpp"
#include "calculo.hpp"
#include "copiado.hpp"
#include "estado.hpp"
#include "resorte.hpp"
#include "sistema.hpp"
#include <cerrno>
#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <deque>
#include <fcntl.h>
#include <fstream>
#include <map>
#include <poll.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <unistd.h>

using namespace tero;
namespace fs = std::filesystem;

namespace {
int conectar(const std::string &ruta) {
    sockaddr_un d{};
    d.sun_family = AF_UNIX;
    if (ruta.empty() || ruta.size() >= sizeof d.sun_path) return -1;
    std::memcpy(d.sun_path, ruta.c_str(), ruta.size() + 1);
    const int s = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (s >= 0 && connect(s, reinterpret_cast<sockaddr *>(&d), sizeof d) == 0) return s;
    if (s >= 0) close(s);
    return -1;
}
std::string entorno(const char *n, std::string si = "") { const char *v = std::getenv(n); return v && *v ? v : std::move(si); }
bool escribir(int fd, std::string_view t) {
    while (!t.empty()) {
        const ssize_t n = write(fd, t.data(), t.size());
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) return false;
        t.remove_prefix(n);
    }
    return true;
}
struct Lineas { // junta pedazos y entrega líneas enteras; false = se cerró
    std::string resto;
    template <class F> bool leer(int fd, F &&f) {
        char b[65536];
        const ssize_t n = read(fd, b, sizeof b);
        if (n <= 0) return n < 0 && (errno == EINTR || errno == EAGAIN);
        resto.append(b, n);
        size_t i = 0;
        for (size_t p; (p = resto.find('\n', i)) != std::string::npos; i = p + 1) f(std::string_view(resto).substr(i, p - i));
        resto.erase(0, i);
        return resto.size() < (16u << 20);
    }
};
std::string rutaPropia() { return entorno("XDG_RUNTIME_DIR", "/tmp") + "/tero-" + entorno("WAYLAND_DISPLAY", "0") + ".sock"; }

class Motor {
public:
    Motor(json ajustes, std::string niri)
        : ajustes_(std::move(ajustes)), niri_(std::move(niri)),
          apps_(Aplicaciones::carpetasDelSistema(), fs::path(entorno("XDG_STATE_HOME", entorno("HOME") + "/.local/state")) / "tero/uso", entorno("LANG", "es").substr(0, 2)),
          cajon_(estado_, [this](const json &o) { ordenar(o); }), copiado_([this] { cambioCopiado_ = true; }) {
        apps_.importarGnome(fs::path(entorno("HOME")) / ".local/share/gnome-shell/application_state");
        for (const auto &g : ajustes_.value("cajon", json::array())) {
            Gaveta n{g.at("nombre"), g.at("titulo"), "", g.at("apps"), {}, g.value("ancho", .62), g.value("alto", .7), g.value("propia", false), {}};
            if (g.contains("comando")) n.comando = g["comando"];
            for (const auto &a : n.apps)
                if (const auto *x = apps_.porId(a)) { if (n.icono.empty()) n.icono = x->icono; if (n.comando.empty()) n.comando = x->comando; }
            if (!n.comando.empty()) cajon_.gavetas.push_back(std::move(n)); // si no está instalado, no aparece
        }
        ordenes_ = conectar(niri_);
        eventos_ = conectar(niri_);
        if (eventos_ >= 0) escribir(eventos_, "\"EventStream\"\n");
        pantalla();
    }

    int correr() {
        if (eventos_ < 0 || ordenes_ < 0) { std::fputs("tero: no encuentro a niri (NIRI_SOCKET)\n", stderr); return 1; }
        const std::string ruta = rutaPropia();
        unlink(ruta.c_str());
        sockaddr_un d{};
        d.sun_family = AF_UNIX;
        std::strncpy(d.sun_path, ruta.c_str(), sizeof d.sun_path - 1);
        const int puerta = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC | SOCK_NONBLOCK, 0);
        umask(077);
        if (bind(puerta, reinterpret_cast<sockaddr *>(&d), sizeof d) || listen(puerta, 8)) return 1;
        decir({{"tipo", "inicio"}, {"ajustes", ajustes_}, {"curvas", curvas()}});
        Lineas ui, niri;
        std::map<int, Lineas> clientes;
        bool sigue = true;
        while (sigue) {
            std::vector<pollfd> p{{STDIN_FILENO, POLLIN, 0}, {eventos_, POLLIN, 0}, {puerta, POLLIN, 0}, {copiado_.activo() ? copiado_.fd() : -1, POLLIN, 0}};
            for (const auto &[c, l] : clientes) p.push_back({c, POLLIN, 0});
            const size_t tuberias = p.size();
            for (int t : copiado_.lecturas()) p.push_back({t, POLLIN, 0});
            int espera = -1;
            if (const auto t = cajon_.pendiente()) espera = std::max(0, int(std::chrono::ceil<std::chrono::milliseconds>(*t - Cajon::Reloj::now()).count()));
            if (poll(p.data(), p.size(), espera) < 0 && errno != EINTR) break;
            cajon_.tic(Cajon::Reloj::now());
            if (p[0].revents) sigue = ui.leer(STDIN_FILENO, [&](std::string_view l) { pedido(l); });
            if (p[1].revents) sigue = niri.leer(eventos_, [&](std::string_view l) { evento(l); }) && sigue;
            if (p[2].revents) if (const int c = accept4(puerta, nullptr, nullptr, SOCK_CLOEXEC | SOCK_NONBLOCK); c >= 0) clientes[c];
            if (p[3].revents && !copiado_.atender()) copiado_.~Copiado(), new (&copiado_) Copiado([this] { cambioCopiado_ = true; });
            for (size_t i = 4; i < p.size(); ++i) {
                if (!p[i].revents) continue;
                if (i >= tuberias) copiado_.leer(p[i].fd);
                else if (!clientes[p[i].fd].leer(p[i].fd, [&](std::string_view l) { pedido(l); })) { close(p[i].fd); clientes.erase(p[i].fd); }
            }
            avisar();
        }
        unlink(ruta.c_str());
        return 0;
    }

private:
    void decir(const json &j) { if (!escribir(STDOUT_FILENO, j.dump(-1, ' ', false, json::error_handler_t::replace) + "\n")) std::exit(0); }
    json ordenar(const json &o) {
        if (!escribir(ordenes_, o.dump() + "\n")) return {};
        std::string r;
        for (char c; read(ordenes_, &c, 1) == 1 && c != '\n';) r += c;
        json j = json::parse(r, nullptr, false);
        if (j.is_object() && j.contains("Err")) std::fprintf(stderr, "tero: niri rechazó %s: %s\n", o.dump().c_str(), j["Err"].dump().c_str());
        return j;
    }
    void pantalla() {
        if (ordenes_ < 0) return;
        const json s = ordenar("Outputs");
        const auto *e = estado_.enfocado();
        try {
            for (const auto &[n, o] : s.at("Ok").at("Outputs").items())
                if (o.at("logical").is_object() && (!e || e->salida == n)) { estado_.anchoPantalla = o["logical"]["width"]; estado_.altoPantalla = o["logical"]["height"]; return; }
        } catch (const json::exception &) {}
    }
    static json curvas() { return {{"mover", {{"curva", Resorte::de(.8, 700).curva()}, {"ms", int(Resorte::de(.8, 700).duracion() * 1000)}}},
                                   {"abrir", {{"curva", Resorte::de(.75, 600).curva()}, {"ms", int(Resorte::de(.75, 600).duracion() * 1000)}}}}; }

    void evento(std::string_view l) {
        const json e = json::parse(l, nullptr, false);
        try {
            if (e.is_discarded() || !e.is_object() || e.contains("Ok")) return;
            const std::string &t = e.begin().key();
            const bool nueva = t == "WindowOpenedOrChanged" && !estado_.ventanas.contains(e[t]["window"]["id"].get<Id>());
            if (!estado_.leer(e)) return;
            cambio_ = true;
            if (t == "WorkspacesChanged") pantalla();
            if (nueva) cajon_.alAbrir(estado_.ventanas.at(e[t]["window"]["id"].get<Id>()));
            if (const auto *f = estado_.enfocado(); f && f->nombre == Estado::cajon && !estado_.vista) cajon_.alActivarCajon();
        } catch (const json::exception &x) { std::fprintf(stderr, "tero: evento de niri que no entiendo: %s\n", x.what()); }
    }

    bool juego() const {
        const auto *v = estado_.ventanaEnfocada();
        if (!v || !estado_.pantallaCompleta()) return false;
        const auto tiene = [&](const char *k) { for (const std::string x : ajustes_.value(k, json::array())) if (v->app.starts_with(x)) return true; return false; };
        if (tiene("noSonJuegos")) return false;
        const auto *a = apps_.porVentana(v->app);
        return (a && a->juego) || tiene("juegos");
    }

    void avisar() {
        if (cambio_) {
            cambio_ = false;
            json e = estado_.resumen();
            for (auto &v : e["ventanas"]) {
                const auto *a = apps_.porVentana(v["app"].get<std::string>());
                v["icono"] = a ? a->icono : v["app"].get<std::string>();
                v["aplicacion"] = a ? a->id : "";
                if (v["titulo"] == "") v["titulo"] = a ? a->nombre : v["app"].get<std::string>();
            }
            e["cajon"] = cajon_.resumen();
            e["juego"] = juego();
            if (e != ultimo_) decir(ultimo_ = std::move(e));
        }
        if (cambioCopiado_) {
            cambioCopiado_ = false;
            json c = json::array();
            for (const auto &x : copiado_.historial.todas()) {
                size_t fin = std::min<size_t>(x.texto.size(), 300);
                while (fin && fin < x.texto.size() && (x.texto[fin] & 0xC0) == 0x80) --fin;
                c.push_back({{"id", x.id}, {"texto", x.texto.substr(0, fin)}, {"fija", x.fija}, {"largo", x.texto.size()}});
            }
            decir({{"tipo", "copiado"}, {"copias", c}});
        }
    }

    json ficha(const Aplicacion &a) const { return {{"id", a.id}, {"nombre", a.nombre}, {"detalle", a.detalle}, {"icono", a.icono}}; }
    void lanzar(const Aplicacion &a) {
        auto c = a.comando;
        if (a.terminal) c.insert(c.begin(), {"ptyxis", "--"});
        apps_.usar(a.id);
        ordenar(ordenes::lanzar(c));
    }

    void pedido(std::string_view l) {
        const json p = json::parse(l, nullptr, false);
        if (!p.is_object()) return;
        try {
            const std::string h = p.at("hace");
            if (h == "buscar") {
                const std::string t = p.at("texto");
                if (t.empty()) apps_.actualizar();
                json r = json::array();
                if (const auto c = calcular(t)) r.push_back({{"cuenta", c->resultado}, {"nombre", c->resultado}, {"detalle", c->detalle}, {"icono", "accessories-calculator"}});
                for (const auto *a : apps_.buscar(t, p.value("maximo", 8))) r.push_back(ficha(*a));
                decir({{"tipo", "resultados"}, {"texto", t}, {"lista", r}});
            } else if (h == "fichas") {
                json r = json::array();
                for (const std::string id : p.at("ids")) if (const auto *a = apps_.porId(id)) r.push_back(ficha(*a));
                decir({{"tipo", "fichas"}, {"lista", r}});
            } else if (h == "abrir") { if (const auto *a = apps_.porId(p.at("id"))) lanzar(*a); }
            else if (h == "enfocar") {
                const auto i = estado_.ventanas.find(p.at("id"));
                if (i == estado_.ventanas.end()) return;
                if (estado_.escondida(i->second)) cajon_.traer(i->first); else ordenar(ordenes::enfocar(i->first));
            } else if (h == "cerrar") ordenar(ordenes::cerrar(p.at("id")));
            else if (h == "escritorio") ordenar(ordenes::accion("FocusWorkspace", {{"reference", {{"Id", p.at("id")}}}}));
            else if (h == "vista") ordenar(ordenes::accion("ToggleOverview"));
            else if (h == "cajon") cajon_.alternar(p.at("dato"));
            else if (h == "guardar") cajon_.guardarEnfocada();
            else if (h == "captura") ordenar(ordenes::accion("Screenshot", {{"show_pointer", false}}));
            else if (h == "dock") { estado_.anchoDock = p.at("ancho"); estado_.altoDock = p.at("alto"); cambio_ = true; }
            else if (h == "medir") { if (!sistema_) sistema_ = std::make_unique<Sistema>(); decir(sistema_->medir()); }
            else if (h == "copiar") copiado_.poner(p.at("texto"));
            else if (h == "pegar") { if (const auto *c = copiado_.historial.por(p.at("id"))) copiado_.poner(std::string(c->texto)); }
            else if (h == "fijar") cambioCopiado_ |= copiado_.historial.fijar(p.at("id"));
            else if (h == "borrar") cambioCopiado_ |= copiado_.historial.borrar(p.at("id"));
            else if (h == "vaciar") { copiado_.historial.vaciar(); cambioCopiado_ = true; }
            else if (h == "mostrar") decir({{"tipo", "mostrar"}, {"que", p.at("dato")}}); // paneles: buscador, copiado, avisos
        } catch (const json::exception &x) { std::fprintf(stderr, "tero: pedido que no entiendo: %s\n", x.what()); }
    }

    json ajustes_, ultimo_;
    std::string niri_;
    Estado estado_;
    Aplicaciones apps_;
    Cajon cajon_;
    bool cambio_ = false, cambioCopiado_ = false;
    Copiado copiado_;
    std::unique_ptr<Sistema> sistema_;
    int ordenes_ = -1, eventos_ = -1;
};
}

int main(int n, char **v) {
    std::signal(SIGPIPE, SIG_IGN);
    std::signal(SIGCHLD, SIG_IGN);
    if (n >= 2 && std::string_view(v[1]) == "motor") {
        json a = json::object();
        if (n >= 3) { std::ifstream f(v[2]); a = json::parse(f, nullptr, false, true); if (a.is_discarded()) { std::fprintf(stderr, "tero: %s no es JSON válido\n", v[2]); return 1; } }
        return Motor(std::move(a), entorno("NIRI_SOCKET")).correr();
    }
    if (n < 2) { std::puts("tero motor <ajustes.json>\ntero cajon <nombre> | guardar | captura | mostrar <buscador|copiado|avisos|sesion> [texto]"); return 2; }
    const int s = conectar(rutaPropia());
    if (s < 0) { std::fputs("tero: el escritorio no está corriendo\n", stderr); return 1; }
    json p{{"hace", v[1]}};
    std::string dato;
    for (int i = 2; i < n; ++i) dato += (i > 2 ? " " : "") + std::string(v[i]);
    if (n >= 3) p["dato"] = dato;
    return escribir(s, p.dump() + "\n") ? 0 : 1;
}
