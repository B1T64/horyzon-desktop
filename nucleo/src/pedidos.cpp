// SPDX-License-Identifier: GPL-3.0-only
// Todo lo que se le puede pedir al motor: una línea JSON con "hace" y sus datos.
#include "buscar/calculo.hpp"
#include "motor.hpp"
#include "base/texto.hpp"
#include <csignal>
#include <cstdio>
#include <fcntl.h>
#include <fstream>
#include <set>
#include <sys/stat.h>

namespace horyzon {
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
    for (const auto &x : archivos_.proyectos(c, 2)) { vistos.insert(x.ruta); r.push_back({{"nombre", x.nombre}, {"detalle", "Proyecto en VS Code · " + corta(x.ruta)}, {"icono", "vscode"}, {"comando", {"code", x.ruta}}}); }
    for (const auto &x : archivos_.buscar(c, apps > 4 ? 2 : 5))
        if (!vistos.contains(x.ruta())) r.push_back({{"nombre", x.nombre}, {"detalle", corta(x.carpeta)}, {"icono", x.esCarpeta ? "folder" : "text-x-generic"}, {"archivo", x.ruta()}, {"comando", {"xdg-open", x.ruta()}}});
    std::string q;
    for (const unsigned char x : t) { if (std::isalnum(x)) q += char(x); else { char b[4]; std::snprintf(b, sizeof b, "%%%02X", x); q += b; } }
    r.push_back({{"nombre", "Buscar “" + t + "” en la web"}, {"detalle", ""}, {"icono", "web-browser"}, {"comando", {"xdg-open", ajustes_.todos().value("buscadorWeb", "https://duckduckgo.com/?q=") + q}}});
}

void Motor::pedido(std::string_view l) {
    const json p = json::parse(l, nullptr, false);
    if (!p.is_object()) return;
    try {
        const std::string h = p.at("hace");
        if (h == "vivo") { latido_ = Reloj::now(); decir({{"tipo", "vivo"}}); utimensat(AT_FDCWD, rutaPropia().c_str(), nullptr, 0); } // la puerta tocada: "iniciar" ve que respondemos los dos
        else if (h == "buscar") {
            const std::string t = p.at("texto");
            busqueda_ = t.empty() ? "" : std::string(l);
            if (t.empty()) apps_.actualizar();
            if (ajustes_.todos().value("buscarArchivos", true)) { archivos_.refrescar(); buscando_ = true; buscado_ = Reloj::now(); }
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
        else if (h == "acercar") ordenar(ordenes::accion("ToggleWindowZoom", {{"id", p.contains("id") ? p["id"] : json()}}));
        else if (h == "acomodar") grupos_.acomodar(p.at("dato"), p.value("id", Id{}));
        else if (h == "ancho") {
            const double parte = p.at("dato");
            ordenar(ordenes::accion("UnsetWindowMaximizedToEdges", {{"id", p.at("id")}}));
            if (parte < 100) ordenar(ordenes::accion("SetWindowWidth", {{"id", p.at("id")}, {"change", {{"SetProportion", parte}}}}));
            else ordenar(ordenes::accion("MaximizeWindowToEdges", {{"id", p.at("id")}})); // en los cuadros, el ancho entero aplastaría a las demás
        }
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
            const fs::path r = p.at("ruta").get<std::string>();
            if (std::error_code e; !fs::is_regular_file(r, e) || fs::file_size(r, e) > copiado_.historial.largoImagen) return; // una tubería lo dejaría esperando
            std::ifstream f(r, std::ios::binary);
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
}
