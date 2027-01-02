// SPDX-License-Identifier: GPL-3.0-only
// Todo lo que se le puede pedir al motor: una línea JSON con "hace" y sus datos. La lista completa es Motor::pedidos().
#include "buscar/calculo.hpp"
#include "motor.hpp"
#include "base/texto.hpp"
#include "equipo/entrada.hpp"
#include <algorithm>
#include <csignal>
#include <cstdio>
#include <fcntl.h>
#include <format>
#include <fstream>
#include <set>
#include <sys/stat.h>

namespace horyzon {
namespace {
// Cuántas filas da cada parte del buscador: todas entran sin tener que bajar mucho.
constexpr int programas = 8, proyectos = 2, archivos = 5, archivosConMuchosProgramas = 2;
constexpr size_t muchosProgramas = 4; // más que estos, ya encontraste lo que buscabas: los archivos van de a pocos
constexpr size_t letrasParaMas = 3;   // con menos letras, los archivos y la web serían cualquier cosa
constexpr int todoElAncho = 100;      // por ciento
constexpr int letrasDeGrupo = 24;     // el nombre tiene que entrar en la barra

// Un pedazo de lo que contestó niri. Si no contestó no hay nada, y ahí json::value() cortaría el pedido entero.
json parte(const json &r, const char *donde, const json &siNo) {
    const json::json_pointer p(donde);
    return r.contains(p) ? r[p] : siNo;
}

std::string paraWeb(std::string_view t) { // lo que no es letra ni número, como %XX
    std::string r;
    for (const unsigned char x : t) if (std::isalnum(x)) r += char(x); else r += std::format("%{:02X}", x);
    return r;
}
}

json Motor::ficha(const Aplicacion &a) const { return {{"id", a.id}, {"nombre", a.nombre}, {"detalle", a.detalle}, {"icono", a.icono}}; }
void Motor::lanzar(const Aplicacion &a) {
    auto c = a.comando;
    if (a.terminal) c.insert(c.begin(), {"ptyxis", "--"});
    apps_.usar(a.id);
    ordenar(ordenes::lanzar(c));
}

void Motor::masResultados(const std::string &t, json &r) {
    const Consulta c(t);
    const size_t apps = r.size();
    const auto casa = entorno("HOME");
    const auto corta = [&](const std::string &x) { return x.starts_with(casa) ? "~" + x.substr(casa.size()) : x; };
    std::set<std::string> vistos;
    for (const auto &x : archivos_.proyectos(c, proyectos)) {
        vistos.insert(x.ruta);
        r.push_back({{"nombre", x.nombre}, {"detalle", "Proyecto en VS Code · " + corta(x.ruta)}, {"icono", "vscode"}, {"comando", {"code", x.ruta}}});
    }
    for (const auto &x : archivos_.buscar(c, apps > muchosProgramas ? archivosConMuchosProgramas : archivos))
        if (!vistos.contains(x.ruta())) r.push_back({{"nombre", x.nombre}, {"detalle", corta(x.carpeta)}, {"icono", x.esCarpeta ? "folder" : "text-x-generic"}, {"archivo", x.ruta()}, {"comando", {"xdg-open", x.ruta()}}});
    r.push_back({{"nombre", "Buscar “" + t + "” en la web"}, {"detalle", ""}, {"icono", "web-browser"}, {"comando", {"xdg-open", ajustes_.todos().value("buscadorWeb", "https://duckduckgo.com/?q=") + paraWeb(t)}}});
}

// Los que llevan más de un paso. Los demás están enteros en la tabla de abajo.
void Motor::buscar(const json &p) {
    const std::string t = p.at("texto");
    busqueda_ = t.empty() ? json() : p;
    if (t.empty()) apps_.actualizar();
    if (ajustes_.todos().value("buscarArchivos", true)) { archivos_.refrescar(); buscando_ = true; buscado_ = Reloj::now(); }
    json r = json::array();
    if (const auto c = calcular(t)) r.push_back({{"cuenta", c->resultado}, {"nombre", c->resultado}, {"detalle", c->detalle}, {"icono", "accessories-calculator"}});
    const bool todos = t.empty() && p.value("todos", false);
    for (const auto *a : todos ? apps_.porNombre() : apps_.buscar(t, p.value("maximo", programas))) r.push_back(ficha(*a));
    if (normalizar(t).size() >= letrasParaMas) masResultados(t, r);
    decir({{"tipo", "resultados"}, {"texto", t}, {"lista", r}});
}
void Motor::fichas(const json &p) {
    json r = json::array();
    for (const std::string id : p.at("ids")) if (const auto *a = apps_.porId(id)) r.push_back(ficha(*a));
    decir({{"tipo", "fichas"}, {"lista", r}});
}
void Motor::enfocar(const json &p) {
    const auto i = estado_.ventanas.find(p.at("id"));
    if (i == estado_.ventanas.end()) return;
    if (estado_.escondida(i->second)) cajon_.traer(i->first); else ordenar(ordenes::enfocar(i->first));
}
void Motor::ancho(const json &p) {
    const double parte = p.at("dato");
    ordenar(ordenes::accion("UnsetWindowMaximizedToEdges", {{"id", p.at("id")}}));
    if (parte < todoElAncho) ordenar(ordenes::accion("SetWindowWidth", {{"id", p.at("id")}, {"change", {{"SetProportion", parte}}}}));
    else ordenar(ordenes::accion("MaximizeWindowToEdges", {{"id", p.at("id")}})); // en los cuadros, el ancho entero aplastaría a las demás
}
void Motor::andar(const json &p) {
    static const std::map<std::string, const char *> cual{{"izquierda", "FocusColumnLeft"}, {"derecha", "FocusColumnRight"}, {"arriba", "FocusWindowOrWorkspaceUp"}, {"abajo", "FocusWindowOrWorkspaceDown"}, {"grupoAnterior", "FocusWorkspaceUp"}, {"grupoSiguiente", "FocusWorkspaceDown"}};
    if (const auto i = cual.find(p.at("dato")); i != cual.end()) ordenar(ordenes::accion(i->second));
}
void Motor::porGrupos(const json &) {
    auto quietas = pegadas_.todas();
    for (const auto &[k, v] : estado_.ventanas) if (cajon_.deGaveta(k)) quietas.insert(k);
    decir({{"tipo", "ordenado"}, {"movidas", grupos_.porTipo(tipos, [this](const Ventana &v) { return tipo(v); }, quietas)}});
}
void Motor::reabrir(const json &) {
    if (cerradas_.empty()) return;
    const auto *a = apps_.porId(cerradas_.back());
    cerradas_.pop_back(); cambio_ = true;
    if (a) lanzar(*a);
}
void Motor::seguir(const json &p) {
    const auto *f = estado_.ventanaEnfocada();
    const Id id = p.contains("id") ? p["id"].get<Id>() : f && !estado_.escondida(*f) ? f->id : 0;
    if (!estado_.ventanas.contains(id)) return;
    const bool si = pegadas_.alternar(id);
    cambio_ = true;
    decir({{"tipo", "nota"}, {"titulo", si ? "Te va a seguir" : "Ya no te sigue"}, {"texto", si ? "Esta ventana queda a la vista en todos los espacios" : ""}, {"icono", "view-pin-symbolic"}});
}
void Motor::captura(const json &p) { // de una ventana, aunque esté tapada; lo demás lo saca Captura.qml
    if (p.contains("id")) ordenar(ordenes::accion("ScreenshotWindow", {{"id", p["id"]}, {"write_to_disk", true}, {"show_pointer", false}, {"send_notification", false}, {"path", p.at("ruta")}}));
    else decir({{"tipo", "mostrar"}, {"que", "captura " + p.value("dato", "")}});
}
void Motor::copiarImagen(const json &p) {
    const fs::path r = p.at("ruta").get<std::string>();
    if (std::error_code e; !fs::is_regular_file(r, e) || fs::file_size(r, e) > copiado_.historial.largoImagen) return; // una tubería lo dejaría esperando
    std::ifstream f(r, std::ios::binary);
    std::string b((std::istreambuf_iterator<char>(f)), {});
    if (b.starts_with("\x89PNG")) copiado_.poner(b, "image/png");
}
void Motor::medir(const json &p) {
    if (!sistema_) sistema_ = std::make_unique<Sistema>();
    json r = sistema_->medir();
    if (p.value("detalle", false)) {
        r.update(sistema_->detalle());
        for (auto &x : r["programas"]) if (const auto *a = apps_.porProceso(x["nombre"])) { x["icono"] = a->icono; x["titulo"] = a->nombre; }
    }
    decir(r);
}
void Motor::luz(const json &p) {
    if (!luz_) luz_ = std::make_unique<Luz>();
    const int k = p.at("kelvin");
    if (!luz_->poner(k) && k < Luz::normal) decir({{"tipo", "sinLuz"}});
    if (k >= Luz::normal) luz_.reset();
}
void Motor::ajustar(const json &p) {
    if (!ajustes_.cambiar(p.at("parche"))) decir({{"tipo", "nota"}, {"titulo", "No pude guardar los ajustes"}, {"texto", (config_ / "ajustes.json").string()}, {"icono", "dialog-error"}});
    aplicarAjustes();
    decirAjustes();
}
void Motor::decirPantallas() {
    json r{{"tipo", "pantallas"}, {"lista", pantallas(parte(ordenar("Outputs"), "/Ok/Outputs", nullptr))}};
    if (const auto t = prueba_.pendiente()) r["quedan"] = std::max(0., std::chrono::duration<double>(*t - Reloj::now()).count()); // segundos para decir que se ve bien
    decir(r);
}
void Motor::decirTeclados(const json &p) { // el que está puesto lo dice niri, venga de Ajustes o de pc.kdl
    const json r = ordenar("KeyboardLayouts"), nombres = parte(r, "/Ok/KeyboardLayouts/names", json::array());
    const size_t i = parte(r, "/Ok/KeyboardLayouts/current_idx", 0);
    decir({{"tipo", "teclados"}, {"puesto", i < nombres.size() ? nombreTeclado(nombres[i]) : ""}, {"lista", teclados(p.value("dato", ""))}, {"tactil", hayTactil(entorno("HORYZON_APARATOS", "/run/udev/data"))}});
}
void Motor::probarPantalla(const json &p) {
    if (!prueba_.empezar(p, Reloj::now())) decir({{"tipo", "nota"}, {"titulo", "No pude cambiar la pantalla"}, {"texto", "Quedó como estaba"}, {"icono", "dialog-warning"}});
    decirPantallas();
}
void Motor::dejarPantalla(const json &) {
    if (const json elegido = prueba_.dejar(); !elegido.is_null()) ajustar({{"parche", elegido}});
    decirPantallas();
}
void Motor::forzar(const json &p) { // por ventana, o por el proceso que se avisó que no contesta
    if (p.contains("proceso")) {
        if (!cierre_.forzar(p["proceso"])) decir({{"tipo", "nota"}, {"titulo", "No hizo falta forzarlo"}, {"texto", "Volvió a contestar o ya se cerró"}, {"icono", "dialog-information"}});
        return;
    }
    const auto i = estado_.ventanas.find(p.at("id"));
    if (i == estado_.ventanas.end()) return;
    if (!esTraductor(i->second.proceso)) { if (!cierre_.forzarVentana(i->first)) noSePuedeForzar(); return; }
    // Las ventanas X11 figuran todas con el proceso del traductor. El verdadero lo dice él cuando se le pide cerrar esa.
    cierre_.esperarX11(i->second, Reloj::now());
    ordenar(ordenes::cerrar(i->first));
}
void Motor::noSePuedeForzar() { decir({{"tipo", "nota"}, {"titulo", "No se puede forzar"}, {"texto", "No se sabe de qué programa es la ventana, o es parte del escritorio"}, {"icono", "dialog-warning"}}); }
namespace {
std::string nombreDeGrupo(std::string_view s) { // una línea, sin espacios de sobra y corta
    std::string r;
    int letras = 0;
    for (const char c : s) {
        if (sigueLetra(c)) { r += c; continue; }
        const bool hueco = static_cast<unsigned char>(c) <= ' ' || c == suprimir;
        if (hueco && (r.empty() || r.back() == ' ')) continue;
        if (letras == letrasDeGrupo) break;
        r += hueco ? ' ' : c;
        ++letras;
    }
    if (r.ends_with(' ')) r.pop_back();
    return r;
}
}
void Motor::abrirGrupo(const json &p) { // los que faltan los elige la interfaz; acá van al grupo aunque tarden y ya estés en otro
    const auto e = estado_.escritorios.find(p.at("id"));
    if (e == estado_.escritorios.end()) return;
    std::string idos;
    json quedan = ajustes_.todos().value("programas", json::object()).value(e->second.nombre, json::array());
    for (const std::string id : p.at("programas")) {
        if (const auto *a = apps_.porId(id)) { if (reabrir_.pedir(a->id, e->first, Reloj::now())) lanzar(*a); continue; }
        idos += (idos.empty() ? "" : ", ") + id;
        quedan.erase(std::remove_if(quedan.begin(), quedan.end(), [&](const json &x) { return x.value("id", "") == id; }), quedan.end());
    }
    if (idos.empty() || e->second.nombre.empty()) return;
    ajustes_.cambiar({{"programas", {{e->second.nombre, quedan}}}}); decirAjustes();
    decir({{"tipo", "nota"}, {"titulo", "Saqué del grupo lo que ya no está instalado"}, {"texto", idos}, {"icono", "dialog-information"}});
}
void Motor::nombrar(const json &p) { // vacío: vuelve a no tener nombre
    const auto i = estado_.escritorios.find(p.at("id"));
    if (i == estado_.escritorios.end() || i->second.nombre == Estado::cajon) return;
    const json cual{{"Id", i->first}};
    const std::string n = nombreDeGrupo(p.at("nombre").get<std::string>()), parecido = normalizar(n);
    if (n.empty()) { ordenar(ordenes::accion("UnsetWorkspaceName", {{"reference", cual}})); return; }
    // niri no deja repetir nombres y no avisa. "cajon" es el de las ventanas guardadas.
    if (parecido == Estado::cajon || std::ranges::any_of(estado_.escritorios, [&](const auto &x) { return x.first != i->first && normalizar(x.second.nombre) == parecido; }))
        return decir({{"tipo", "nota"}, {"titulo", "Ese nombre ya está usado"}, {"texto", "Probá con otro"}, {"icono", "dialog-warning"}});
    ordenar(ordenes::accion("SetWorkspaceName", {{"name", n}, {"workspace", cual}}));
}
void Motor::acomodar(const json &p) {
    const std::string forma = p.at("dato");
    const Id id = p.value("id", Id{});
    const auto *e = estado_.enfocado();
    if (const bool sin = forma == "sinbordes"; e && (sin || e->lienzo)) { lienzo_.prender(e->id, sin); if (sin) return; }
    if (!ventanas_->acomodar(forma, id)) grupos_.acomodar(forma, id);
}
void Motor::isla(const json &p) { // en un grupo sin bordes: qué hacer con una isla, o con la vista
    const auto *e = estado_.enfocado();
    const std::string que = p.contains("dato") ? p["dato"] : p.at("que"); // dato: con una tecla (horyzon isla todo)
    const Id id = p.contains("id") || !e ? p.at("id").get<Id>() : e->id;  // de la isla; para "nueva", "todo" y "mirar", del grupo
    const auto punto = [&] { return Punto{p.at("x"), p.at("y")}; };
    if (que == "nueva" && !lienzo_.juntar(id, p.value("ventanas", std::set<Id>{}))) decir({{"tipo", "nota"}, {"titulo", "No hay ventanas para juntar"}, {"texto", "Mové la vista hasta que se vean las que querés en la isla"}, {"icono", "dialog-information"}});
    else if (que == "deshacer") lienzo_.deshacer(id);
    else if (que == "nombrar") lienzo_.nombrar(id, nombreDeGrupo(p.at("nombre").get<std::string>()));
    else if (que == "mover") lienzo_.mover(id, punto());
    else if (que == "ver") lienzo_.verIsla(id);
    else if (que == "todo") lienzo_.verTodo(id);
    else if (que == "mirar") lienzo_.mirar(id, punto(), p.value("suave", true));
    cambio_ |= que != "mirar"; // la vista la cuenta niri, y es mucho más corta que mandar todo
}

const Motor::Pedidos &Motor::pedidos() {
    using M = Motor;
    using J = const json;
    // A una ventana se le pide lo mismo que a niri, con su número.
    const auto aVentana = [](const char *accion) { return [accion](M &m, J &p) { m.ordenar(ordenes::accion(accion, {{"id", p.at("id")}})); }; };
    static const Pedidos todos{
        // Buscar y abrir
        {"buscar", &M::buscar}, {"fichas", &M::fichas}, {"reabrir", &M::reabrir},
        {"abrir", [](M &m, J &p) { if (const auto *a = m.apps_.porId(p.at("id"))) m.lanzar(*a); }},
        {"lanzar", [](M &m, J &p) { m.ordenar(ordenes::lanzar(p.at("comando"))); }},
        // Ventanas
        {"enfocar", &M::enfocar}, {"ancho", &M::ancho}, {"seguir", &M::seguir}, {"forzar", &M::forzar},
        {"agrandar", aVentana("MaximizeWindowToEdges")}, {"flotar", aVentana("ToggleWindowFloating")}, {"completa", aVentana("FullscreenWindow")},
        {"acercar", [](M &m, J &p) { m.ordenar(ordenes::accion("ToggleWindowZoom", {{"id", p.contains("id") ? p["id"] : json()}})); }},
        {"cerrar", [](M &m, J &p) { m.ordenar(ordenes::cerrar(p.at("id"))); }},
        {"cierreX11", [](M &m, J &p) { m.cierre_.deX11(p.at("dato"), Reloj::now()); }}, // lo cuenta parches/satelite
        {"miniaturas", [](M &m, J &p) { if (!m.retratista_) m.retratista_ = std::make_unique<Retratista>(m.copias_); m.retratista_->pedir(p.at("ids"), p.value("ancho", Retratista::ancho), p.value("alto", Retratista::alto)); }},
        // El cajón
        {"cajon", [](M &m, J &p) { m.cajon_.alternar(p.at("dato")); }},
        {"guardar", [](M &m, J &) { m.cajon_.guardarEnfocada(); }},
        {"minimizar", [](M &m, J &p) { m.cajon_.minimizar(p.value("id", Id{})); }}, // lo pide parches/satelite cuando un programa aprieta su botón
        // Escritorios y grupos
        {"andar", &M::andar}, {"ordenar", &M::porGrupos}, {"nombrar", &M::nombrar}, {"abrirGrupo", &M::abrirGrupo},
        {"escritorio", [](M &m, J &p) { m.ordenar(ordenes::accion("FocusWorkspace", {{"reference", {{"Id", p.at("id")}}}})); }},
        {"vista", [](M &m, J &) { m.ordenar(ordenes::accion("ToggleOverview")); }},
        {"acomodar", &M::acomodar}, {"isla", &M::isla},
        {"llevar", [](M &m, J &p) { m.grupos_.llevar(p.at("id"), p.contains("escritorio") ? std::optional(p["escritorio"].get<Id>()) : std::nullopt); }},
        {"deshacer", [](M &m, J &) { m.grupos_.deshacer(); }},
        // Lo copiado
        {"copiarImagen", &M::copiarImagen},
        {"copiar", [](M &m, J &p) { if (p.value("secreto", false)) m.copiado_.ponerSecreto(p.at("texto")); else m.copiado_.poner(p.at("texto")); }},
        {"pegar", [](M &m, J &p) { if (const auto *c = m.copiado_.historial.por(p.at("id"))) m.copiado_.poner(std::string(c->texto), std::string(c->tipo)); }},
        {"fijar", [](M &m, J &p) { m.cambioCopiado_ |= m.copiado_.historial.fijar(p.at("id")); }},
        {"borrar", [](M &m, J &p) { m.cambioCopiado_ |= m.copiado_.historial.borrar(p.at("id")); }},
        {"vaciar", [](M &m, J &) { m.copiado_.historial.vaciar(); m.cambioCopiado_ = true; }},
        // Una cuenta suelta, para la calculadora: vuelve con su texto, así cada una sabe cuál es la suya
        {"calcular", [](M &m, J &p) { const std::string t = p.at("texto"); const auto c = calcular(t); m.decir({{"tipo", "calculo"}, {"texto", t}, {"cuenta", c ? c->resultado : ""}}); }},
        // La PC
        {"medir", &M::medir}, {"luz", &M::luz},
        {"pantallas", [](M &m, J &) { m.decirPantallas(); }}, {"probarPantalla", &M::probarPantalla}, {"dejarPantalla", &M::dejarPantalla}, {"teclados", &M::decirTeclados},
        {"volverPantalla", [](M &m, J &) { m.prueba_.volver(); m.decirPantallas(); }},
        {"terminar", [](M &m, J &p) { m.decir({{"tipo", "terminado"}, {"nombre", p.at("nombre")}, {"cuantos", Sistema::cerrar(p.at("nombre"), p.at("procesos"), p.value("fuerza", false))}}); }},
        {"oir", [](M &m, J &p) { if (p.at("dato") != "si") m.dejarDeOir(); else if (!m.oido_) m.oido_ = std::make_unique<Oido>(); }},
        {"apagarPantallas", [](M &m, J &) { m.ordenar(ordenes::accion("PowerOffMonitors")); }},
        {"salir", [](M &m, J &) { m.ordenar(ordenes::accion("Quit", {{"skip_confirmation", true}})); }},
        // Las piezas hechas por otros
        {"complementos", [](M &m, J &p) { m.complementos_.pausar(p.value("pausa", false)); m.complementos_.poner(p.at("puestas")); }},
        {"complementosHay", [](M &m, J &) { m.decir({{"tipo", "complementos"}, {"lista", m.complementos_.lista()}}); }},
        {"complemento", [](M &m, J &p) { m.complementos_.hacer(p.at("id"), p.at("que"), Reloj::now()); }},
        // La interfaz
        {"ajustar", &M::ajustar}, {"mudar", &M::mudar}, {"captura", &M::captura},
        {"vivo", [](M &m, J &) { m.latido_ = Reloj::now(); m.decir({{"tipo", "vivo"}}); utimensat(AT_FDCWD, rutaPropia().c_str(), nullptr, 0); }}, // la puerta tocada: "iniciar" ve que respondemos los dos
        {"dock", [](M &m, J &p) { m.estado_.anchoDock = p.at("ancho"); m.estado_.altoDock = p.at("alto"); m.cambio_ = true; }},
        {"nota", [](M &m, J &p) { m.decir({{"tipo", "nota"}, {"titulo", p.at("titulo")}, {"texto", p.at("texto")}, {"icono", p.at("icono")}}); }},
        {"mostrar", [](M &m, J &p) { m.decir({{"tipo", "mostrar"}, {"que", p.at("dato")}}); }}, // paneles: buscador, copiado, avisos
    };
    return todos;
}

void Motor::hacer(const json &p) {
    try {
        const std::string h = p.at("hace");
        if (const auto i = pedidos().find(h); i != pedidos().end()) i->second(*this, p);
    } catch (const std::exception &x) { std::fprintf(stderr, "horyzon: pedido que no entiendo: %s\n", x.what()); }
}
void Motor::pedido(std::string_view l) {
    if (const json p = json::parse(l, nullptr, false); p.is_object()) hacer(p);
}
}
