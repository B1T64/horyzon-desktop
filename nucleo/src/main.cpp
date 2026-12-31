// SPDX-License-Identifier: GPL-3.0-only
// Horyzon: motor de datos del escritorio. Duerme en poll() hasta que pasa algo; no tiene relojes propios.
// Entrada y salida: una línea JSON por mensaje. "horyzon <orden> [dato]" le habla al que ya está corriendo.
#include "acompanar.hpp"
#include "ajustes.hpp"
#include "aplicaciones.hpp"
#include "archivos.hpp"
#include "cajon.hpp"
#include "calculo.hpp"
#include "compositor.hpp"
#include "copiado.hpp"
#include "grupos.hpp"
#include "herramientas.hpp"
#include "luz.hpp"
#include "miniaturas.hpp"
#include "resorte.hpp"
#include "sistema.hpp"
#include "sonido.hpp"
#include "texto.hpp"
#include <csignal>
#include <cstdio>
#include <fstream>
#include <poll.h>
#include <set>
#include <sys/stat.h>

using namespace horyzon;
namespace fs = std::filesystem;

namespace {
// Solo en la carpeta de sesión, que es privada (0700). En /tmp cualquier usuario podría adelantarse con el mismo nombre.
std::string rutaPropia() { return entorno("XDG_RUNTIME_DIR") + "/horyzon-" + entorno("WAYLAND_DISPLAY", "0") + ".sock"; }
// La carpeta y el permiso del socket ya dejan afuera a los demás; esto lo asegura aunque alguien los cambie.
bool esPropio(int c) {
    ucred u{};
    socklen_t n = sizeof u;
    return getsockopt(c, SOL_SOCKET, SO_PEERCRED, &u, &n) == 0 && u.uid == getuid();
}

class Motor {
public:
    Motor(json fabrica, std::unique_ptr<Compositor> ventanas)
        : config_(entorno("XDG_CONFIG_HOME", entorno("HOME") + "/.config") + "/horyzon"), ajustes_(std::move(fabrica), config_ / "ajustes.json"), ventanas_(std::move(ventanas)), archivos_(entorno("HOME")),
          apps_(Aplicaciones::carpetasDelSistema(), fs::path(entorno("XDG_STATE_HOME", entorno("HOME") + "/.local/state")) / "horyzon/uso", entorno("LANG", "es").substr(0, 2)),
          cajon_(estado_, [this](const json &o) { ordenar(o); }), pegadas_(estado_, [this](const json &o) { ordenar(o); }), cuadros_(estado_, [this](const json &o) { ordenar(o); }), grupos_(estado_, [this](const json &o) { return ordenar(o); }), reabrir_(fs::path(entorno("XDG_STATE_HOME", entorno("HOME") + "/.local/state")) / "horyzon/sesion.json"), copiado_([this] { cambioCopiado_ = true; }) {
        apps_.importarGnome(fs::path(entorno("HOME")) / ".local/share/gnome-shell/application_state");
        aplicarAjustes();
        copias_ = fs::path(entorno("XDG_RUNTIME_DIR")) / ("horyzon-copias-" + entorno("WAYLAND_DISPLAY", "0"));
        std::error_code e;
        fs::remove_all(copias_, e);
        fs::create_directory(copias_, e);
        fs::permissions(copias_, fs::perms::owner_all, e);
    }
    ~Motor() { std::error_code e; fs::remove_all(copias_, e); }

    int correr() {
        const std::string ruta = rutaPropia();
        unlink(ruta.c_str());
        sockaddr_un d{};
        d.sun_family = AF_UNIX;
        std::strncpy(d.sun_path, ruta.c_str(), sizeof d.sun_path - 1);
        const int puerta = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC | SOCK_NONBLOCK, 0);
        umask(077);
        if (puerta < 0 || bind(puerta, reinterpret_cast<sockaddr *>(&d), sizeof d) || listen(puerta, 8)) return 1;
        decirAjustes();
        const auto llega = [this](const json &e) { evento(e); };
        ventanas_->empezar(llega);
        avisar();
        Lineas ui;
        std::map<int, Lineas> clientes;
        bool sigue = true;
        while (sigue && !cerrada_) {
            std::vector<pollfd> p{{STDIN_FILENO, POLLIN, 0}, {ventanas_->fd(), POLLIN, 0}, {puerta, POLLIN, 0}, {copiado_.activo() ? copiado_.fd() : -1, POLLIN, 0}, {archivos_.aviso(), POLLIN, 0}, {oido_ ? oido_->fd() : -1, POLLIN, 0}, {retratista_ ? retratista_->fd() : -1, POLLIN, 0}};
            for (const auto &[c, l] : clientes) p.push_back({c, POLLIN, 0});
            const size_t tuberias = p.size();
            for (int t : copiado_.lecturas()) p.push_back({t, POLLIN, 0});
            int espera = -1;
            if (const auto t = cajon_.pendiente()) espera = std::max(0, int(std::chrono::ceil<std::chrono::milliseconds>(*t - Cajon::Reloj::now()).count()));
            if (const auto t = reabrir_.pendiente()) { const int m = std::max(0, int(std::chrono::ceil<std::chrono::milliseconds>(*t - Cajon::Reloj::now()).count())); espera = espera < 0 ? m : std::min(espera, m); }
            if (buscando_ && espera < 0) espera = 300'000; // cinco minutos sin buscar: se suelta la lista de archivos
            const int hubo = poll(p.data(), p.size(), espera);
            if (hubo < 0 && errno != EINTR) break;
            if (hubo == 0 && !cajon_.pendiente() && !reabrir_.pendiente()) { archivos_.soltar(); buscando_ = false; }
            cajon_.tic(Cajon::Reloj::now());
            reabrir_.tic(Cajon::Reloj::now());
            if (p[0].revents) sigue = ui.leer(STDIN_FILENO, [&](std::string_view l) { pedido(l); });
            if (p[1].revents) sigue = ventanas_->atender(llega) && sigue;
            if (p[2].revents) if (const int c = accept4(puerta, nullptr, nullptr, SOCK_CLOEXEC | SOCK_NONBLOCK); c >= 0) { if (esPropio(c)) clientes[c]; else close(c); }
            if (p[3].revents && !copiado_.atender()) copiado_.~Copiado(), new (&copiado_) Copiado([this] { cambioCopiado_ = true; });
            if (p[4].revents) { char b[16]; while (read(archivos_.aviso(), b, sizeof b) > 0) {} if (const std::string b2 = busqueda_; !b2.empty()) pedido(b2); } // ya están los archivos: se repite lo último buscado
            if (p[5].revents && oido_) {
                std::array<int, Rayas::cuantas> r;
                bool cambio = false;
                const bool vive = oido_->leer(r, cambio);
                if (cambio) decir({{"tipo", "rayas"}, {"v", r}});
                if (!vive) oido_.reset();
            }
            if (p[6].revents && retratista_)
                if (const auto l = retratista_->buscar()) {
                    json r = json::array();
                    for (const auto &m : *l) r.push_back({{"id", m.id}, {"ruta", m.ruta}, {"ancho", m.ancho}, {"alto", m.alto}});
                    decir({{"tipo", "miniaturas"}, {"lista", r}});
                }
            for (size_t i = 7; i < p.size(); ++i) {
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
    void decir(const json &j) { if (!escribir(STDOUT_FILENO, j.dump(-1, ' ', false, json::error_handler_t::replace) + "\n")) cerrada_ = true; } // se fue la interfaz: correr() termina ordenado
    json ordenar(const json &o) { return ventanas_->ordenar(o); }
    void decirAjustes() {
        json a = ajustes_.todos();
        a["motor"] = ventanas_->nombre();
        decir({{"tipo", "inicio"}, {"ajustes", a}, {"curvas", curvas()}});
    }
    void aplicarAjustes() {
        cajon_.gavetas.clear();
        for (const auto &g : ajustes_.todos().value("cajon", json::array())) try {
            Gaveta n{g.at("nombre"), g.value("titulo", g.at("nombre").get<std::string>()), "", g.at("apps"), {}, g.value("ancho", .62), g.value("alto", .7), g.value("propia", false), {}};
            if (g.contains("comando")) n.comando = g["comando"];
            for (const auto &a : n.apps)
                if (const auto *x = apps_.porId(a)) { if (n.icono.empty()) n.icono = x->icono; if (n.comando.empty()) n.comando = x->comando; }
            if (!n.comando.empty()) cajon_.gavetas.push_back(std::move(n)); // si no está instalado, no aparece
        } catch (const json::exception &e) { std::fprintf(stderr, "horyzon: salteo una entrada del cajón mal escrita: %s\n", e.what()); }
        pegadas_.titulos.clear();
        for (const auto &t : ajustes_.todos().value("pegadas", json::array())) if (t.is_string()) pegadas_.titulos.push_back(normalizar(t.get<std::string>()));
        // Hyprland ya las reparte solo.
        const bool achicar = std::string_view(ventanas_->nombre()) == "niri" && ajustes_.todos().value("achicar", true);
        if (achicar && !achicar_ && conocidas_) grupos_.olvidar(); // recién prendido: se acomodan ya
        achicar_ = achicar;
        ajustes_.escribirNiri(config_ / "niri.kdl", fs::path(entorno("HORYZON_CARPETA")) / "niri/efectos");
        cambio_ = true;
    }
    void pantalla() {
        const json s = ordenar("Outputs");
        const auto *e = estado_.enfocado();
        try {
            for (const auto &[n, o] : s.at("Ok").at("Outputs").items())
                if (o.at("logical").is_object() && (!e || e->salida == n)) { estado_.anchoPantalla = o["logical"]["width"]; estado_.altoPantalla = o["logical"]["height"]; return; }
        } catch (const json::exception &) {}
    }
    static json curvas() { return {{"mover", {{"curva", Resorte::de(.8, 700).curva()}, {"ms", int(Resorte::de(.8, 700).duracion() * 1000)}}},
                                   {"abrir", {{"curva", Resorte::de(.75, 600).curva()}, {"ms", int(Resorte::de(.75, 600).duracion() * 1000)}}}}; }

    void evento(const json &e) {
        try {
            const std::string &t = e.begin().key();
            if (t == "ScreenshotCaptured") {
                // Las que van a la carpeta de la sesión son de uso propio y no se anuncian.
                const auto &r = e.begin().value().at("path");
                if (const std::string ruta = r.is_string() ? r.get<std::string>() : ""; !ruta.starts_with(entorno("XDG_RUNTIME_DIR", "/run/"))) decir({{"tipo", "captura"}, {"ruta", ruta}});
                return;
            }
            // Hyprland manda siempre la lista entera; la primera vez no hay ventanas nuevas.
            std::set<Id> antes;
            for (const auto &[k, v] : estado_.ventanas) antes.insert(k);
            if (t == "WindowClosed")
                if (const auto i = estado_.ventanas.find(e.begin().value().at("id")); i != estado_.ventanas.end())
                    if (const auto *a = apps_.porVentana(i->second.app)) { cerradas_.push_back(a->id); if (cerradas_.size() > 10) cerradas_.erase(cerradas_.begin()); }
            if (!estado_.leer(e)) return;
            cambio_ = true;
            if (t == "WorkspacesChanged") pantalla();
            if (t == "WindowOpenedOrChanged" || (t == "WindowsChanged" && conocidas_))
                for (const auto &[k, v] : estado_.ventanas) if (!antes.contains(k)) {
                    cajon_.alAbrir(v);
                    cuadros_.alAbrir(v);
                    const auto *a = apps_.porVentana(v.app);
                    if (const auto n = a ? reabrir_.alAbrir(a->id) : std::nullopt) ordenar(ordenes::accion("MoveWindowToWorkspace", {{"window_id", k}, {"reference", {{"Index", *n}}}, {"focus", false}}));
                }
            if (t == "WindowsChanged" && !conocidas_) {
                conocidas_ = true;
                grupos_.yaEstaban();
                if (estado_.ventanas.empty() && ajustes_.todos().value("reabrir", false))
                    for (const auto &[id, n] : reabrir_.empezar(Reabrir::Reloj::now())) if (const auto *a = apps_.porId(id)) lanzar(*a);
            }
            pegadas_.revisar();
            cuadros_.revisar();
            if (conocidas_ && ajustes_.todos().value("reabrir", false)) reabrir_.anotar(Reabrir::mirar(estado_, apps_, pegadas_), Reabrir::Reloj::now());
            if (conocidas_) cajon_.ordenar();
        } catch (const std::exception &x) { std::fprintf(stderr, "horyzon: evento que no entiendo: %s\n", x.what()); }
    }

    bool esJuego(const Ventana &v) const {
        const auto tiene = [&](const char *k) { for (const std::string x : ajustes_.todos().value(k, json::array())) if (v.app.starts_with(x)) return true; return false; };
        if (tiene("noSonJuegos")) return false;
        const auto *a = apps_.porVentana(v.app);
        return (a && a->juego) || tiene("juegos");
    }
    bool juego() const { const auto *v = estado_.ventanaEnfocada(); return v && estado_.pantallaCompleta() && esJuego(*v); }
    std::string tipo(const Ventana &v) const {
        if (esJuego(v)) return "Juegos";
        const auto *a = apps_.porVentana(v.app);
        return !a ? "Varios" : a->juego ? "Programar" : a->tipo; // los que "no son juegos" son para hacerlos
    }

    void avisar() {
        if (cambio_) {
            // Acá ya llegaron todos los avisos de esta vuelta: recién ahora se sabe en qué columna quedó cada una.
            if (conocidas_ && achicar_) grupos_.revisar();
            cambio_ = false;
            json e = estado_.resumen();
            for (auto &v : e["ventanas"]) {
                const auto *a = apps_.porVentana(v["app"].get<std::string>());
                v["icono"] = a ? a->icono : v["app"].get<std::string>();
                v["aplicacion"] = a ? a->id : "";
                v["pegada"] = pegadas_.tiene(v["id"]);
                if (v["escondida"]) v["deGaveta"] = cajon_.deGaveta(v["id"]);
                if (v["titulo"] == "") v["titulo"] = a ? a->nombre : v["app"].get<std::string>();
            }
            for (auto &x : e["escritorios"]) { // si todo lo del grupo es de un tipo, ese es su nombre
                std::set<std::string> ts;
                for (const auto &[k, v] : estado_.ventanas) if (v.escritorio == x["id"].get<Id>() && !pegadas_.tiene(k)) ts.insert(tipo(v));
                x["tipo"] = ts.size() == 1 ? *ts.begin() : "";
            }
            const auto *cerrada = cerradas_.empty() ? nullptr : apps_.porId(cerradas_.back());
            e["cerrada"] = cerrada ? cerrada->nombre : "";
            e["cajon"] = cajon_.resumen();
            e["juego"] = juego();
            if (e != ultimo_) decir(ultimo_ = std::move(e));
        }
        if (cambioCopiado_) {
            cambioCopiado_ = false;
            json c = json::array();
            for (const auto &x : copiado_.historial.todas()) {
                if (!x.tipo.empty()) { c.push_back({{"id", x.id}, {"texto", ""}, {"fija", x.fija}, {"largo", x.texto.size()}, {"imagen", verImagen(x)}}); continue; }
                size_t fin = std::min<size_t>(x.texto.size(), 300);
                while (fin && fin < x.texto.size() && (x.texto[fin] & 0xC0) == 0x80) --fin;
                c.push_back({{"id", x.id}, {"texto", x.texto.substr(0, fin)}, {"fija", x.fija}, {"largo", x.texto.size()}});
            }
            std::error_code e;
            for (const auto &a : fs::directory_iterator(copias_, e)) if (!copiado_.historial.por(std::strtoul(a.path().stem().c_str(), nullptr, 10))) fs::remove(a.path(), e);
            decir({{"tipo", "copiado"}, {"copias", c}});
        }
    }

    // La interfaz necesita un archivo para dibujarla. Va en la carpeta de la sesión: está en memoria, no en el disco.
    std::string verImagen(const Copia &c) const {
        const fs::path r = copias_ / std::to_string(c.id);
        if (std::error_code e; !fs::exists(r, e)) std::ofstream(r, std::ios::binary) << c.texto;
        return r.string();
    }

    json ficha(const Aplicacion &a) const { return {{"id", a.id}, {"nombre", a.nombre}, {"detalle", a.detalle}, {"icono", a.icono}}; }
    void lanzar(const Aplicacion &a) {
        auto c = a.comando;
        if (a.terminal) c.insert(c.begin(), {"ptyxis", "--"});
        apps_.usar(a.id);
        ordenar(ordenes::lanzar(c));
    }

    void masResultados(const std::string &t, json &r) {
        const Consulta c(t);
        const size_t apps = r.size();
        const auto casa = entorno("HOME");
        const auto corta = [&](const std::string &x) { return x.starts_with(casa) ? "~" + x.substr(casa.size()) : x; };
        std::set<std::string> vistos;
        for (const auto &x : archivos_.proyectos(c, 2)) { vistos.insert(x.ruta); r.push_back({{"nombre", x.nombre}, {"detalle", "Proyecto en VS Code · " + corta(x.ruta)}, {"icono", "vscode"}, {"comando", {"code", x.ruta}}}); }
        for (const auto &x : archivos_.buscar(c, apps > 4 ? 2 : 5))
            if (!vistos.contains(x.ruta())) r.push_back({{"nombre", x.nombre}, {"detalle", corta(x.carpeta)}, {"icono", x.esCarpeta ? "folder" : "text-x-generic"}, {"archivo", x.ruta()}, {"comando", {"xdg-open", x.ruta()}}});
        std::string q;
        for (const unsigned char x : t) { if (std::isalnum(x)) q += char(x); else { char b[4]; std::snprintf(b, sizeof b, "%%%02X", x); q += b; } }
        r.push_back({{"nombre", "Buscar “" + t + "” en la web"}, {"detalle", ""}, {"icono", "web-browser"}, {"comando", {"xdg-open", ajustes_.todos().value("buscadorWeb", "https://duckduckgo.com/?q=") + q}}});
    }

    void pedido(std::string_view l) {
        const json p = json::parse(l, nullptr, false);
        if (!p.is_object()) return;
        try {
            const std::string h = p.at("hace");
            if (h == "buscar") {
                const std::string t = p.at("texto");
                busqueda_ = t.empty() ? "" : std::string(l);
                if (t.empty()) apps_.actualizar();
                if (ajustes_.todos().value("buscarArchivos", true)) { archivos_.refrescar(); buscando_ = true; }
                json r = json::array();
                if (const auto c = calcular(t)) r.push_back({{"cuenta", c->resultado}, {"nombre", c->resultado}, {"detalle", c->detalle}, {"icono", "accessories-calculator"}});
                for (const auto *a : apps_.buscar(t, p.value("maximo", 8))) r.push_back(ficha(*a));
                if (normalizar(t).size() >= 3) masResultados(t, r);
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
            else if (h == "forzar") { if (const auto i = estado_.ventanas.find(p.at("id")); i != estado_.ventanas.end() && i->second.proceso > 1) kill(i->second.proceso, SIGKILL); }
            else if (h == "escritorio") ordenar(ordenes::accion("FocusWorkspace", {{"reference", {{"Id", p.at("id")}}}}));
            else if (h == "vista") ordenar(ordenes::accion("ToggleOverview"));
            else if (h == "cajon") cajon_.alternar(p.at("dato"));
            else if (h == "guardar") cajon_.guardarEnfocada();
            else if (h == "acomodar") { const auto *f = estado_.enfocado(); grupos_.acomodar(p.at("dato"), p.value("id", f ? f->ventana.value_or(0) : Id{})); }
            else if (h == "ancho") { ordenar(ordenes::accion("UnsetWindowMaximizedToEdges", {{"id", p.at("id")}})); ordenar(ordenes::accion("SetWindowWidth", {{"id", p.at("id")}, {"change", {{"SetProportion", p.at("dato").get<double>()}}}})); }
            else if (h == "agrandar") ordenar(ordenes::accion("MaximizeWindowToEdges", {{"id", p.at("id")}}));
            else if (h == "flotar") ordenar(ordenes::accion("ToggleWindowFloating", {{"id", p.at("id")}}));
            else if (h == "completa") ordenar(ordenes::accion("FullscreenWindow", {{"id", p.at("id")}}));
            else if (h == "llevar") grupos_.llevar(p.at("id"), p.contains("escritorio") ? std::optional(p["escritorio"].get<Id>()) : std::nullopt);
            else if (h == "ordenar") {
                auto quietas = pegadas_.todas();
                for (const auto &[k, v] : estado_.ventanas) if (cajon_.deGaveta(k)) quietas.insert(k);
                decir({{"tipo", "ordenado"}, {"movidas", grupos_.porTipo(tipos, [this](const Ventana &v) { return tipo(v); }, quietas)}});
            }
            else if (h == "deshacer") grupos_.deshacer();
            else if (h == "reabrir") {
                if (cerradas_.empty()) return;
                const auto *a = apps_.porId(cerradas_.back());
                cerradas_.pop_back(); cambio_ = true;
                if (a) lanzar(*a);
            }
            else if (h == "minimizar") cajon_.minimizar(p.value("id", Id{})); // lo pide parches/satelite cuando un programa aprieta su botón
            else if (h == "captura") { // de una ventana, aunque esté tapada; lo demás lo saca Captura.qml
                if (p.contains("id")) ordenar(ordenes::accion("ScreenshotWindow", {{"id", p["id"]}, {"write_to_disk", true}, {"show_pointer", false}, {"send_notification", false}, {"path", p.at("ruta")}}));
                else decir({{"tipo", "mostrar"}, {"que", "captura " + p.value("dato", "")}});
            }
            else if (h == "dock") { estado_.anchoDock = p.at("ancho"); estado_.altoDock = p.at("alto"); cambio_ = true; }
            else if (h == "medir") { if (!sistema_) sistema_ = std::make_unique<Sistema>(); json r = sistema_->medir();
                if (p.value("detalle", false)) {
                    r.update(sistema_->detalle());
                    for (auto &x : r["programas"]) if (const auto *a = apps_.porProceso(x["nombre"])) { x["icono"] = a->icono; x["titulo"] = a->nombre; }
                }
                decir(r); }
            else if (h == "terminar") decir({{"tipo", "terminado"}, {"nombre", p.at("nombre")}, {"cuantos", Sistema::cerrar(p.at("nombre"), p.at("procesos"), p.value("fuerza", false))}});
            else if (h == "oir") { if (p.at("dato") != "si") oido_.reset(); else if (!oido_) oido_ = std::make_unique<Oido>(); }
            else if (h == "miniaturas") { if (!retratista_) retratista_ = std::make_unique<Retratista>(copias_); retratista_->pedir(p.at("ids"), p.value("ancho", 240), p.value("alto", 150)); }
            else if (h == "seguir") {
                const auto *f = estado_.ventanaEnfocada();
                const Id id = p.contains("id") ? p["id"].get<Id>() : f && !estado_.escondida(*f) ? f->id : 0;
                if (!estado_.ventanas.contains(id)) return;
                const bool si = pegadas_.alternar(id);
                cambio_ = true;
                decir({{"tipo", "nota"}, {"titulo", si ? "Te va a seguir" : "Ya no te sigue"}, {"texto", si ? "Esta ventana queda a la vista en todos los espacios" : ""}, {"icono", "view-pin-symbolic"}});
            }
            else if (h == "copiarImagen") {
                std::ifstream f(p.at("ruta").get<std::string>(), std::ios::binary);
                std::string b((std::istreambuf_iterator<char>(f)), {});
                if (b.starts_with("\x89PNG")) copiado_.poner(b, "image/png");
            }
            else if (h == "andar") {
                static const std::map<std::string, const char *> cual{{"izquierda", "FocusColumnLeft"}, {"derecha", "FocusColumnRight"}, {"arriba", "FocusWindowOrWorkspaceUp"}, {"abajo", "FocusWindowOrWorkspaceDown"}, {"grupoAnterior", "FocusWorkspaceUp"}, {"grupoSiguiente", "FocusWorkspaceDown"}};
                if (const auto i = cual.find(p.at("dato")); i != cual.end()) ordenar(ordenes::accion(i->second));
            }
            else if (h == "copiar") copiado_.poner(p.at("texto"));
            else if (h == "pegar") { if (const auto *c = copiado_.historial.por(p.at("id"))) copiado_.poner(std::string(c->texto), std::string(c->tipo)); }
            else if (h == "ajustar") { if (!ajustes_.cambiar(p.at("parche"))) decir({{"tipo", "nota"}, {"titulo", "No pude guardar los ajustes"}, {"texto", (config_ / "ajustes.json").string()}, {"icono", "dialog-error"}}); aplicarAjustes(); decirAjustes(); }
            else if (h == "luz") { if (!luz_) luz_ = std::make_unique<Luz>(); const int k = p.at("kelvin"); if (!luz_->poner(k) && k < 6500) decir({{"tipo", "sinLuz"}}); if (k >= 6500) luz_.reset(); }
            else if (h == "lanzar") ordenar(ordenes::lanzar(p.at("comando")));
            else if (h == "apagarPantallas") ordenar(ordenes::accion("PowerOffMonitors"));
            else if (h == "salir") ordenar(ordenes::accion("Quit", {{"skip_confirmation", true}}));
            else if (h == "nota") decir({{"tipo", "nota"}, {"titulo", p.at("titulo")}, {"texto", p.at("texto")}, {"icono", p.at("icono")}});
            else if (h == "fijar") cambioCopiado_ |= copiado_.historial.fijar(p.at("id"));
            else if (h == "borrar") cambioCopiado_ |= copiado_.historial.borrar(p.at("id"));
            else if (h == "vaciar") { copiado_.historial.vaciar(); cambioCopiado_ = true; }
            else if (h == "mostrar") decir({{"tipo", "mostrar"}, {"que", p.at("dato")}}); // paneles: buscador, copiado, avisos
        } catch (const std::exception &x) { std::fprintf(stderr, "horyzon: pedido que no entiendo: %s\n", x.what()); }
    }

    fs::path config_, copias_;
    bool cerrada_ = false;
    Ajustes ajustes_;
    std::unique_ptr<Compositor> ventanas_;
    json ultimo_;
    std::string busqueda_;
    bool conocidas_ = false, buscando_ = false;
    std::unique_ptr<Luz> luz_;
    Archivos archivos_;
    Estado estado_;
    Aplicaciones apps_;
    Cajon cajon_;
    Pegadas pegadas_;
    Cuadros cuadros_;
    Grupos grupos_;
    bool achicar_ = false; // que las ventanas se achiquen para entrar todas
    std::vector<std::string> cerradas_; // programas que cerraste, el último al final
    Reabrir reabrir_;
    std::unique_ptr<Oido> oido_;
    std::unique_ptr<Retratista> retratista_;
    bool cambio_ = false, cambioCopiado_ = false;
    Copiado copiado_;
    std::unique_ptr<Sistema> sistema_;
};
}

int main(int n, char **v) {
    std::signal(SIGPIPE, SIG_IGN);
    std::signal(SIGCHLD, SIG_IGN);
    if (entorno("XDG_RUNTIME_DIR").empty()) { std::fputs("horyzon: falta XDG_RUNTIME_DIR, la carpeta privada de la sesión\n", stderr); return 1; }
    if (n >= 2 && std::string_view(v[1]) == "motor") {
        json a = json::object();
        if (n >= 3) { std::ifstream f(v[2]); a = json::parse(f, nullptr, false, true); if (a.is_discarded()) { std::fprintf(stderr, "horyzon: %s no es JSON válido\n", v[2]); return 1; } }
        auto c = Compositor::elegir();
        if (!c) { std::fputs("horyzon: no encuentro a niri ni a Hyprland\n", stderr); return 1; }
        return Motor(std::move(a), std::move(c)).correr();
    }
    if (n == 3 && std::string_view(v[1]) == "leer") { // texto de una imagen cualquiera
        std::string error;
        std::string t = leerQr(v[2]);
        if (t.empty()) t = leerTexto(v[2], error);
        std::fprintf(t.empty() ? stderr : stdout, "%s\n", t.empty() ? error.c_str() : t.c_str());
        return t.empty();
    }
    if (n < 2) { std::puts("horyzon motor <ajustes.json> | leer <imagen>\nhoryzon texto | color\nhoryzon cajon <nombre> | guardar | minimizar | seguir | captura | acomodar <lado|grilla|principal|pestanas> | ordenar | deshacer | reabrir | mostrar <editar|buscador|copiado|avisos|control|sonido|tiempo|musica|sistema|notas|ajustes|sesion|bloqueo|grabar> [texto]"); return 2; }
    const int s = conectar(rutaPropia());
    if (s < 0) { std::fputs("horyzon: el escritorio no está corriendo\n", stderr); return 1; }
    const Mandar mandar = [s](const json &j) { return escribir(s, j.dump(-1, ' ', false, json::error_handler_t::replace) + "\n"); };
    const std::string_view que = v[1];
    if (que == "texto" && n == 3) return copiarTexto(mandar, v[2]);
    if (que == "texto" || que == "color") return mandar({{"hace", "mostrar"}, {"dato", "captura " + std::string(que)}}) ? 0 : 1;
    json p{{"hace", v[1]}};
    std::string dato;
    for (int i = 2; i < n; ++i) dato += (i > 2 ? " " : "") + std::string(v[i]);
    if (n >= 3) p["dato"] = dato;
    return mandar(p) ? 0 : 1;
}
