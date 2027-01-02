// SPDX-License-Identifier: GPL-3.0-only
#include "motor.hpp"
#include "base/resorte.hpp"
#include "base/archivos.hpp"
#include "base/texto.hpp"
#include <csignal>
#include <cstdio>
#include <fcntl.h>
#include <fstream>
#include <poll.h>
#include <set>
#include <sys/stat.h>

namespace horyzon {
using namespace std::chrono_literals;
// Solo en la carpeta de sesión, que es privada (0700). En /tmp cualquier usuario podría adelantarse con el mismo nombre.
std::string rutaPropia() { return entorno("XDG_RUNTIME_DIR") + "/horyzon-" + entorno("WAYLAND_DISPLAY", "0") + ".sock"; }

namespace {
// La carpeta y el permiso del socket ya dejan afuera a los demás; esto lo asegura aunque alguien los cambie.
bool esPropio(int c) {
    ucred u{};
    socklen_t n = sizeof u;
    return getsockopt(c, SOL_SOCKET, SO_PEERCRED, &u, &n) == 0 && u.uid == getuid();
}
fs::path deEstado() { return fs::path(entorno("XDG_STATE_HOME", entorno("HOME") + "/.local/state")) / "horyzon"; } // lo que se recuerda entre sesiones
fs::path deDatos() { return fs::path(entorno("XDG_DATA_HOME", entorno("HOME") + "/.local/share")) / "horyzon"; } // lo que instala la persona
constexpr int decimal = 10; // en qué base se leen los números
// Cuánto puede estar callada la interfaz antes de darla por congelada. Motor.qml usa el mismo número para vigilar al motor.
std::chrono::milliseconds paciencia() { return std::chrono::seconds(std::max(1L, std::strtol(entorno("HORYZON_PACIENCIA", "30").c_str(), nullptr, decimal))); }
int falta(std::chrono::steady_clock::time_point t) { return std::max(0, int(std::chrono::ceil<std::chrono::milliseconds>(t - std::chrono::steady_clock::now()).count())); }
}

Motor::Motor(json fabrica, std::unique_ptr<Compositor> ventanas)
    : config_(entorno("XDG_CONFIG_HOME", entorno("HOME") + "/.config") + "/horyzon"), ajustes_(std::move(fabrica), config_ / "ajustes.json"),
      ventanas_(std::move(ventanas)),
      prueba_(fs::path(entorno("XDG_RUNTIME_DIR")) / ("horyzon-pantalla-" + entorno("WAYLAND_DISPLAY", "0")), [this](const json &o) { return ordenar(o); }),
      archivos_(entorno("HOME")),
      apps_(Aplicaciones::carpetasDelSistema(), deEstado() / "uso", entorno("LANG", "es").substr(0, 2)),
      cajon_(estado_, [this](const json &o) { ordenar(o); }), pegadas_(estado_, [this](const json &o) { ordenar(o); }),
      cuadros_(estado_, [this](const json &o) { ordenar(o); }), cierre_(estado_, [this](int p, const std::string &t, const std::string &a) { noContesta(p, t, a); }),
      grupos_(estado_, [this](const json &o) { return ordenar(o); }),
      lienzo_(estado_, [this](const json &o) { return ordenar(o); }, fs::path(entorno("XDG_RUNTIME_DIR")) / ("horyzon-islas-" + entorno("WAYLAND_DISPLAY", "0")), entorno("NIRI_SOCKET")),
      reabrir_(deEstado() / "sesion.json"), copiado_([this] { cambioCopiado_ = true; }),
      complementos_({{deDatos() / "complementos", fs::path(entorno("HORYZON_CARPETA")) / "bin/complementos"}, deEstado() / "complementos"}, [this](const json &j) { decir(j); }) {
    std::error_code e;
    // La primera vez: ni ajustes propios ni programas abiertos desde acá. Se mira antes de traer lo de GNOME, que crea ese archivo, y queda anotado hasta que cierre la tarjeta.
    if (!fs::exists(config_ / "ajustes.json", e) && !fs::exists(deEstado() / "uso", e) && ajustes_.todos().value("bienvenida", true))
        ajustes_.cambiar({{"bienvenida", true}});
    apps_.importarGnome(fs::path(entorno("HOME")) / ".local/share/gnome-shell/application_state");
    aplicarAjustes();
    copias_ = fs::path(entorno("XDG_RUNTIME_DIR")) / ("horyzon-copias-" + entorno("WAYLAND_DISPLAY", "0"));
    fs::remove_all(copias_, e);
    fs::create_directory(copias_, e);
    fs::permissions(copias_, fs::perms::owner_all, e);
}

Motor::~Motor() { std::error_code e; fs::remove_all(copias_, e); }

namespace {
constexpr int enEspera = 8; // cuántos "horyzon <orden>" pueden hacer cola en la puerta
int abrirPuerta(const std::string &ruta) { // por donde habla "horyzon <orden>"; -1 si no se puede
    unlink(ruta.c_str());
    sockaddr_un d{};
    d.sun_family = AF_UNIX;
    std::strncpy(d.sun_path, ruta.c_str(), sizeof d.sun_path - 1);
    const int puerta = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC | SOCK_NONBLOCK, 0);
    umask(S_IRWXG | S_IRWXO); // lo que se cree de acá en más es solo del usuario
    return puerta < 0 || bind(puerta, reinterpret_cast<sockaddr *>(&d), sizeof d) || listen(puerta, enEspera) ? -1 : puerta;
}
// Si la interfaz deja de leer, escribirle no puede trabar al motor.
void salidaSinTrabar() {
    if (struct stat s{}; fstat(STDOUT_FILENO, &s) == 0 && (S_ISFIFO(s.st_mode) || S_ISSOCK(s.st_mode))) fcntl(STDOUT_FILENO, F_SETFL, fcntl(STDOUT_FILENO, F_GETFL) | O_NONBLOCK);
}
// Un dato raro puede hacer fallar una vuelta, pero no tirar el motor.
template <class F> void sinCaerse(F &&f) { try { f(); } catch (const std::exception &x) { std::fprintf(stderr, "horyzon: una vuelta falló y sigo: %s\n", x.what()); } }
constexpr auto olvidarArchivos = 5min; // sin buscar: se suelta la lista de archivos
constexpr size_t cerradasQueRecuerda = 10; // para reabrirlas de a una
constexpr size_t muestra = 300; // bytes de cada texto copiado que van a la lista; entero se pega igual

// Cuántos bytes mostrar de un texto, sin cortar una letra al medio.
size_t hastaDonde(const std::string &t) {
    size_t fin = std::min(t.size(), muestra);
    while (fin && fin < t.size() && sigueLetra(t[fin])) --fin;
    return fin;
}
}

bool Motor::callada() const { return latido_ && !falta(*latido_ + paciencia()); }

int Motor::espera() const { // hasta lo próximo que hay que hacer a una hora; -1: nada
    int ms = -1;
    const auto hasta = [&](std::optional<Reloj::time_point> t) { if (t) ms = ms < 0 ? falta(*t) : std::min(ms, falta(*t)); };
    hasta(cajon_.pendiente());
    hasta(reabrir_.pendiente());
    hasta(complementos_.pendiente());
    hasta(cierre_.pendiente());
    if (buscando_) hasta(buscado_ + olvidarArchivos);
    hasta(prueba_.pendiente());
    if (latido_) hasta(*latido_ + paciencia());
    return ms;
}

void Motor::entrar(int puerta) { // alguien de afuera quiere hablar
    const int c = accept4(puerta, nullptr, nullptr, SOCK_CLOEXEC | SOCK_NONBLOCK);
    if (c < 0) return;
    if (esPropio(c)) clientes_[c]; else close(c);
}
void Motor::leerCliente(int c) {
    if (clientes_[c].leer(c, [this](std::string_view l) { pedido(l); })) return;
    close(c);
    clientes_.erase(c);
}
void Motor::llegaronArchivos() { // se repite lo último buscado
    for (char b; read(archivos_.aviso(), &b, 1) > 0;) {} // un byte por aviso, y casi siempre hay uno solo
    if (const json p = busqueda_; !p.is_null()) hacer(p);
}
void Motor::contarSonido(const std::array<int, Rayas::cuantas> &r) {
    decir({{"tipo", "rayas"}, {"v", r}});
    std::vector<int> cien(r.begin(), r.end());
    for (int &x : cien) x = x * 100 / Rayas::alturas;
    complementos_.sonar(cien, Reloj::now());
}
void Motor::dejarDeOir() {
    if (!std::exchange(oido_, nullptr)) return;
    contarSonido({}); // silencio: si no, quedaría dibujado lo último
}
void Motor::llegaronRayas() {
    if (!oido_) return;
    std::array<int, Rayas::cuantas> r;
    bool cambio = false;
    const bool vive = oido_->leer(r, cambio);
    if (cambio) contarSonido(r);
    if (!vive) dejarDeOir();
}
void Motor::llegaronMiniaturas() {
    const auto l = retratista_ ? retratista_->buscar() : std::nullopt;
    if (!l) return;
    json r = json::array();
    for (const auto &m : *l) r.push_back({{"id", m.id}, {"ruta", m.ruta}, {"ancho", m.ancho}, {"alto", m.alto}});
    decir({{"tipo", "miniaturas"}, {"lista", r}});
}

void Motor::faltaMemoria() {
    if (!apuro_->atender()) { apuro_.reset(); return; }
    if (juego()) return; // jugando no se interrumpe; si sigue faltando al salir, el núcleo vuelve a avisar
    const auto quedan = apuro_->poca(Reloj::now());
    if (!quedan) return;
    json p = Sistema::masPesado();
    if (p.is_object()) {
        const auto *a = apps_.porProceso(p["nombre"]);
        p["titulo"] = a ? a->nombre : p["nombre"].get<std::string>();
        p["icono"] = a ? a->icono : "";
    }
    decir({{"tipo", "memoria"}, {"quedan", *quedan}, {"programa", p}});
}

void Motor::noContesta(int proceso, const std::string &titulo, const std::string &app) {
    const auto *a = apps_.porVentana(app);
    decir({{"tipo", "noContesta"}, {"proceso", proceso}, {"titulo", titulo.empty() ? (a ? a->nombre : app) : titulo}, {"icono", a ? a->icono : ""}});
}

// Todo lo que puede despertar al motor y qué se hace. La interfaz va primera: correr() la mira aparte.
std::vector<Motor::Aviso> Motor::avisos(int puerta) {
    std::vector<Aviso> r{
        {STDIN_FILENO, [this] { if (!interfaz_.leer(STDIN_FILENO, [this](std::string_view l) { pedido(l); })) cerrada_ = true; }},
        {ventanas_->fd(), [this] { if (!ventanas_->atender([this](const json &e) { evento(e); })) cerrada_ = true; }},
        {puerta, [this, puerta] { entrar(puerta); }},
        // Si se corta, se arma otro en el mismo lugar: no se puede mover, porque lo de adentro apunta a su propio historial.
        {copiado_.activo() ? copiado_.fd() : -1, [this] { if (!copiado_.atender()) copiado_.~Copiado(), new (&copiado_) Copiado([this] { cambioCopiado_ = true; }); }},
        {archivos_.aviso(), [this] { llegaronArchivos(); }},
        {salto_.fd(), [this] { if (salto_.atender()) decir({{"tipo", "saltoHora"}}); }},
        {oido_ ? oido_->fd() : -1, [this] { llegaronRayas(); }},
        {retratista_ ? retratista_->fd() : -1, [this] { llegaronMiniaturas(); }},
        {apuro_ ? apuro_->fd() : -1, [this] { faltaMemoria(); }, POLLPRI}};
    for (const auto &[c, l] : clientes_) r.push_back({c, [this, c] { leerCliente(c); }});
    for (const int t : copiado_.lecturas()) r.push_back({t, [this, t] { copiado_.leer(t); }});
    for (auto &[f, atender] : complementos_.avisos()) r.push_back({f, std::move(atender)});
    return r;
}

void Motor::atenderVencidos() {
    cajon_.tic(Cajon::Reloj::now());
    reabrir_.tic(Cajon::Reloj::now());
    if (cierre_.seVencio(Reloj::now())) noSePuedeForzar();
    if (prueba_.tic(Reloj::now())) decirPantallas();
}

int Motor::correr() {
    const std::string ruta = rutaPropia();
    const int puerta = abrirPuerta(ruta);
    if (puerta < 0) return 1;
    const pid_t interfaz = getppid();
    salidaSinTrabar();
    apuro_ = std::make_unique<Apuro>(entorno("HORYZON_PRESION", "/proc/pressure/memory"), entorno("HORYZON_MEMINFO", "/proc/meminfo")); // las pruebas ponen los suyos
    decirAjustes();
    decirProblemas();
    sinCaerse([&] { ventanas_->empezar([this](const json &e) { evento(e); }); avisar(); });
    sinCaerse([&] { prueba_.volver(); }); // la que quedó a medias si el motor anterior se cayó
    while (!cerrada_) {
        const auto quienes = avisos(puerta);
        std::vector<pollfd> p;
        p.reserve(quienes.size());
        for (const auto &a : quienes) p.push_back({a.fd, a.que, 0});
        if (poll(p.data(), p.size(), espera()) < 0 && errno != EINTR) break;
        if (buscando_ && Reloj::now() >= buscado_ + olvidarArchivos) { archivos_.soltar(); buscando_ = false; }
        if (callada() && !p[0].revents) break;
        sinCaerse([&] {
            atenderVencidos();
            for (size_t i = 0; i < p.size(); ++i) if (p[i].revents) quienes[i].atender();
            complementos_.tic(Reloj::now()); // después de leer: la que contestó justo no cuenta como colgada
            avisar();
        });
    }
    sinCaerse([&] { prueba_.volver(); }); // sin interfaz no hay quien diga que se ve bien
    unlink(ruta.c_str());
    // Congelada: se la cierra e "iniciar" levanta otra. Las ventanas no se enteran. Si ya se fue, el padre es otro y no se toca.
    if (callada() && getppid() == interfaz) kill(interfaz, SIGKILL);
    return 0;
}

void Motor::decir(const json &j) { if (!escribir(STDOUT_FILENO, j.dump(-1, ' ', false, json::error_handler_t::replace) + "\n")) cerrada_ = true; } // se fue la interfaz: correr() termina ordenado
json Motor::ordenar(const json &o) {
    if (!o.is_array()) return ventanas_->ordenar(o);
    if (o.size() < 2 || !ventanas_->juntas(o)) for (const auto &una : o) ventanas_->ordenar(una);
    return {};
}
void Motor::decirProblemas() {
    const auto mal = [this](const char *titulo, const std::string &texto) { decir({{"tipo", "nota"}, {"titulo", titulo}, {"texto", texto}, {"icono", "dialog-warning"}}); };
    if (!ajustes_.mal().empty()) mal("Hay un problema con tus ajustes", ajustes_.mal());
    const fs::path pc = fs::path(entorno("XDG_RUNTIME_DIR")) / "horyzon-pc-mal"; // lo deja niri/configuracion
    if (const auto t = leerArchivo(pc)) {
        mal("Hay un error en pc.kdl", *t);
        std::error_code e;
        fs::remove(pc, e);
    }
}
void Motor::decirAjustes() {
    json a = ajustes_.todos();
    a["motor"] = ventanas_->nombre();
    decir({{"tipo", "inicio"}, {"ajustes", a}, {"curvas", curvas()}});
}

void Motor::aplicarAjustes() {
    cajon_.gavetas.clear();
    for (const auto &g : ajustes_.todos().value("cajon", json::array())) try {
        Gaveta n; // lo que no diga queda como viene de fábrica
        g.at("nombre").get_to(n.nombre);
        n.titulo = g.value("titulo", n.nombre);
        g.at("apps").get_to(n.apps);
        n.ancho = g.value("ancho", n.ancho); n.alto = g.value("alto", n.alto); n.propia = g.value("propia", n.propia);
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
    grupos_.verFormas(achicar_);
    ajustes_.escribirNiri(config_ / "niri.kdl", fs::path(entorno("HORYZON_CARPETA")) / "niri/efectos");
    ajustes_.escribirEntrada(config_ / "entrada.kdl");
    cambio_ = true;
}

void Motor::pantalla(bool cambiaron) {
    const auto *e = estado_.enfocado();
    const std::string cual = e ? e->salida : "";
    if (!cambiaron && cual == salida_) return; // al pasar de un monitor a otro niri solo avisa qué escritorio quedó activo
    salida_ = cual;
    const json s = ordenar("Outputs");
    try {
        for (const auto &[n, o] : s.at("Ok").at("Outputs").items())
            if (o.at("logical").is_object() && (!e || e->salida == n)) { estado_.anchoPantalla = o["logical"]["width"]; estado_.altoPantalla = o["logical"]["height"]; return; }
    } catch (const json::exception &) {}
}

// Los mismos resortes que window-movement y window-open en niri/horyzon.kdl (damping-ratio y stiffness): todo se mueve igual.
json Motor::curvas() {
    static const Resorte mover = Resorte::de(.8, 700), abrir = Resorte::de(.75, 600);
    const auto una = [](const Resorte &r) { return json{{"curva", r.curva()}, {"ms", std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::duration<double>(r.duracion())).count()}}; };
    return {{"mover", una(mover)}, {"abrir", una(abrir)}};
}

void Motor::capturada(const json &e) {
    // Las que van a la carpeta de la sesión son de uso propio y no se anuncian.
    const auto &r = e.at("path");
    if (const std::string ruta = r.is_string() ? r.get<std::string>() : ""; !ruta.starts_with(entorno("XDG_RUNTIME_DIR", "/run/"))) decir({{"tipo", "captura"}, {"ruta", ruta}});
}
void Motor::anotarCerrada(Id id) { // para poder reabrirla
    const auto i = estado_.ventanas.find(id);
    const auto *a = i == estado_.ventanas.end() ? nullptr : apps_.porVentana(i->second.app);
    if (!a) return;
    cerradas_.push_back(a->id);
    if (cerradas_.size() > cerradasQueRecuerda) cerradas_.erase(cerradas_.begin());
}
void Motor::abiertas(const std::set<Id> &antes) {
    for (const auto &[k, v] : estado_.ventanas) {
        if (antes.contains(k)) continue;
        cajon_.alAbrir(v);
        cuadros_.alAbrir(v);
        const auto *a = apps_.porVentana(v.app);
        if (const json donde = a ? reabrir_.alAbrir(a->id) : json(); !donde.is_null()) ordenar(ordenes::accion("MoveWindowToWorkspace", {{"window_id", k}, {"reference", donde}, {"focus", false}}));
    }
}
void Motor::conocerlas() { // la primera lista de ventanas: las que ya estaban antes que el motor
    conocidas_ = true;
    grupos_.yaEstaban();
    if (!estado_.ventanas.empty() || !ajustes_.todos().value("reabrir", false)) return;
    for (const auto &[id, n] : reabrir_.empezar(Reabrir::Reloj::now())) if (const auto *a = apps_.porId(id)) lanzar(*a);
}

void Motor::evento(const json &e) {
    try {
        const std::string &t = e.begin().key();
        if (t == "ScreenshotCaptured") return capturada(e.begin().value());
        if (t == "ConfigLoaded") { grupos_.verFormas(achicar_); return; } // al leer la configuración de nuevo se olvida
        std::set<Id> antes;
        for (const auto &[k, v] : estado_.ventanas) antes.insert(k);
        if (t == "WindowClosed") anotarCerrada(e.begin().value().at("id"));
        if (t == "CanvasViewChanged") decir({{"tipo", "camara"}, {"camara", e.begin().value()}});
        if (!estado_.leer(e)) return;
        cambio_ = true;
        pantalla(t == "WorkspacesChanged");
        // Hyprland manda siempre la lista entera; la primera vez no hay ventanas nuevas.
        if (t == "WindowOpenedOrChanged" || (t == "WindowsChanged" && conocidas_)) abiertas(antes);
        if (t == "WindowsChanged" && !conocidas_) conocerlas();
        pegadas_.revisar();
        cuadros_.revisar();
        cierre_.revisar();
        if (!conocidas_) return;
        lienzo_.revisar();
        if (ajustes_.todos().value("reabrir", false)) reabrir_.anotar(Reabrir::mirar(estado_, apps_, pegadas_), Reabrir::Reloj::now());
        cajon_.ordenar();
    } catch (const std::exception &x) { std::fprintf(stderr, "horyzon: evento que no entiendo: %s\n", x.what()); }
}

bool Motor::esJuego(const Ventana &v) const {
    const auto tiene = [&](const char *k) { for (const std::string x : ajustes_.todos().value(k, json::array())) if (v.app.starts_with(x)) return true; return false; };
    if (tiene("noSonJuegos")) return false;
    const auto *a = apps_.porVentana(v.app);
    return (a && a->juego) || tiene("juegos");
}

bool Motor::juego() const { const auto *v = estado_.ventanaEnfocada(); return v && estado_.pantallaCompleta() && esJuego(*v); }
std::string Motor::tipo(const Ventana &v) const {
    if (esJuego(v)) return "Juegos";
    const auto *a = apps_.porVentana(v.app);
    return !a ? "Varios" : a->juego ? "Programar" : a->tipo; // los que "no son juegos" son para hacerlos
}

json Motor::lasVentanas() const { // lo que dibujan la barra, el dock y la vista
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
        if (const auto &c = estado_.escritorios.at(x["id"]).lienzo) { x["lienzo"] = lienzo_.resumen(x["id"]); x["lienzo"]["camara"] = {{"x", c->x}, {"y", c->y}, {"zoom", c->zoom}}; }
    }
    const auto *cerrada = cerradas_.empty() ? nullptr : apps_.porId(cerradas_.back());
    e["cerrada"] = cerrada ? cerrada->nombre : "";
    e["cajon"] = cajon_.resumen();
    e["juego"] = juego();
    e["lienzos"] = estado_.lienzos;
    return e;
}
json Motor::loCopiado() const {
    json c = json::array();
    for (const auto &x : copiado_.historial.todas()) {
        if (!x.tipo.empty()) { c.push_back({{"id", x.id}, {"texto", ""}, {"fija", x.fija}, {"largo", x.texto.size()}, {"imagen", verImagen(x)}}); continue; }
        c.push_back({{"id", x.id}, {"texto", x.texto.substr(0, hastaDonde(x.texto))}, {"fija", x.fija}, {"largo", x.texto.size()}});
    }
    return c;
}
void Motor::avisar() {
    lienzo_.cumplir();
    if (cambio_) {
        // Acá ya llegaron todos los avisos de esta vuelta: recién ahora se sabe en qué columna quedó cada una.
        if (conocidas_ && achicar_) grupos_.revisar();
        cambio_ = false;
        if (json e = lasVentanas(); e != ultimo_) decir(ultimo_ = std::move(e));
    }
    if (cambioCopiado_) {
        cambioCopiado_ = false;
        const json c = loCopiado();
        std::error_code e; // las imágenes que ya no están en la lista se borran de la carpeta
        for (const auto &a : fs::directory_iterator(copias_, e)) if (!copiado_.historial.por(std::strtoul(a.path().stem().c_str(), nullptr, decimal))) fs::remove(a.path(), e);
        decir({{"tipo", "copiado"}, {"copias", c}});
    }
}

std::string Motor::verImagen(const Copia &c) const {
    const fs::path r = copias_ / std::to_string(c.id);
    if (std::error_code e; !fs::exists(r, e)) std::ofstream(r, std::ios::binary) << c.texto;
    return r.string();
}
}
