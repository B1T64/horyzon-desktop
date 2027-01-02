// SPDX-License-Identifier: GPL-3.0-only
// Fuzzing: le da al motor datos rotos al azar y mira que no se caiga, no se cuelgue y no toque memoria ajena.
// DIFUSO dice qué se prueba: motor, archivos, cuentas o hyprland. Se compila de dos formas:
//  - con libFuzzer (target "difuso"): busca solo, guiado por qué código todavía no recorrió;
//  - sin él (repaso-*, adentro de ctest): repasa los ejemplos guardados y unas mutaciones de cada uno, siempre las mismas.
#include "buscar/calculo.hpp"
#include "motor.hpp"
#include "base/archivos.hpp"
#include "base/texto.hpp"
#include <csignal>
#include <fcntl.h>
#include <fstream>
#include <iterator>
#include <random>
#include <set>
#include <sys/types.h>

// Acá adentro nadie cierra ni abre programas: un pedido inventado al azar podría nombrar uno de verdad.
extern "C" int kill(pid_t, int) noexcept { return 0; }
extern "C" int pidfd_send_signal(int, int, siginfo_t *, unsigned) noexcept { return 0; }
extern "C" pid_t fork() noexcept { return -1; }

using namespace horyzon;
namespace {
const fs::path &casa() { // todo lo que lea y escriba el motor queda en una carpeta propia
    static const fs::path &r = *new fs::path([] { // no se destruye: la usa el borrado del final
        std::string m = entorno("XDG_RUNTIME_DIR", fs::current_path().string()) + "/horyzon-difuso-XXXXXX";
        if (!mkdtemp(m.data())) std::abort();
        for (const char *v : {"WAYLAND_DISPLAY", "WAYLAND_SOCKET", "NIRI_SOCKET", "HYPRLAND_INSTANCE_SIGNATURE"}) unsetenv(v);
        for (const auto &[v, d] : {std::pair{"HOME", ""}, {"XDG_RUNTIME_DIR", ""}, {"XDG_CONFIG_HOME", "/config"}, {"XDG_STATE_HOME", "/estado"}, {"XDG_DATA_HOME", "/datos"}, {"XDG_DATA_DIRS", "/nada"}}) setenv(v, (m + d).c_str(), 1);
        std::atexit([] { std::error_code e; fs::remove_all(casa(), e); });
        return m;
    }());
    return r;
}
struct Mentira final : Compositor { // hace de niri, y de paso traduce cada orden como si fuera Hyprland
    const char *nombre() const override { return "niri"; }
    int fd() const override { return -1; }
    bool atender(const AlLlegar &) override { return true; }
    json ordenar(const json &o) override {
        (void)o.dump();
        if (o == "Outputs") return json::parse(R"({"Ok":{"Outputs":{"winit":{"logical":{"width":1920,"height":1080}}}}})");
        t_.ordenes(o);
        return {{"Ok", "Handled"}};
    }
    hyprland::Traductor t_;
};
Motor nuevo() {
    static const json fabrica = [] { std::ifstream f(HORYZON_FABRICA); json j = json::parse(f); j["buscarArchivos"] = false; return j; }();
    return Motor(fabrica, std::make_unique<Mentira>());
}
void evento(Motor &m, std::string_view l) { if (const json e = json::parse(l, nullptr, false); e.is_object() && !e.empty() && !e.contains("Ok")) m.evento(e); }
template <class F> void porLinea(std::string_view t, F &&f) { while (!t.empty()) { const auto n = std::min(t.find('\n'), t.size()); f(t.substr(0, n)); t.remove_prefix(std::min(n + 1, t.size())); } }

namespace prueba {
// Una línea por mensaje: las que empiezan con {"hace" son pedidos y el resto, cosas que cuenta el motor de ventanas.
[[maybe_unused]] void motor(std::string_view t) {
    std::error_code e;
    for (const char *d : {"config", "estado", "datos"}) fs::remove_all(casa() / d, e);
    Motor m = nuevo();
    porLinea(t, [&](std::string_view l) { if (l.starts_with("{\"hace\"")) m.pedido(l); else evento(m, l); m.avisar(); });
}
// Un archivo guardado que aparece roto. La primera letra dice cuál.
[[maybe_unused]] void archivos(std::string_view t) {
    static const std::map<char, const char *> cual{{'a', "config/horyzon/ajustes.json"}, {'u', "estado/horyzon/uso"}, {'s', "estado/horyzon/sesion.json"}, {'d', "datos/applications/x.desktop"},
        {'g', ".local/share/gnome-shell/application_state"}, {'c', "code/uno/workspace.json"},
        {'m', "datos/horyzon/complementos/uno/pieza.json"}, {'p', "pantalla"}, {'e', "llega.horyzon"}};
    const auto i = t.empty() ? cual.end() : cual.find(t[0]);
    if (i == cual.end()) return;
    std::error_code e;
    for (const char *d : {"config", "estado", "datos", ".local", "code", "pantalla"}) fs::remove_all(casa() / d, e);
    guardarArchivo(casa() / i->second, std::string(t.substr(1)));
    if (i->first == 'e') { // el escritorio de otro: se trae con todo, y no puede haber dejado nada que se ejecute ni aflojado el bloqueo
        Motor m = nuevo();
        for (const char *p : {R"({"hace":"mudar","que":"mirar","ruta":"RUTA","opciones":{"agua":["vasos"],"nota":[],"hora":[]}})", R"({"hace":"mudar","que":"traer","tuyo":true,"opciones":{"agua":["vasos"]}})"}) {
            std::string l = p;
            if (const auto d = l.find("RUTA"); d != std::string::npos) l.replace(d, std::string_view("RUTA").size(), (casa() / i->second).string());
            m.pedido(l);
        }
        const json a = json::parse(leerArchivo(casa() / "config/horyzon/ajustes.json").value_or("{}"), nullptr, false), fabrica = json::parse(std::ifstream(HORYZON_FABRICA));
        std::set<json> comandos;
        for (const auto &g : fabrica["cajon"]) if (g.contains("comando")) comandos.insert(g["comando"]);
        for (const char *k : {"bloquearMinutos", "buscadorWeb", "pantallas"}) if (a.contains(k)) std::abort();
        if (a.contains("cajon")) for (const auto &g : a["cajon"]) if (g.contains("comando") && !comandos.contains(g["comando"])) std::abort();
        return;
    }
    if (i->first == 'c') { proyectosDeCode(casa() / "code"); return; }
    if (i->first == 'p') { PruebaPantalla(casa() / "pantalla", [](const json &) { return json{{"Ok", "Handled"}}; }).volver(); return; }
    if (i->first == 'm') { // de otra persona: lo que se acepta tiene que poder mostrarse
        guardarArchivo(casa() / "datos/horyzon/complementos/uno/a", "#!/bin/sh\n");
        fs::permissions(casa() / "datos/horyzon/complementos/uno/a", fs::perms::owner_all);
        if (const auto f = leerManifiesto(casa() / "datos/horyzon/complementos/uno", "uno"); f && !(nombreDeIcono(f->icono) && std::ranges::all_of(f->internet, direccionBuena))) std::abort();
        guardarArchivo(casa() / "config/horyzon/ajustes.json", R"({"barra":{"derecha":["otro:uno"]}})");
    }
    if (i->first == 's') guardarArchivo(casa() / "config/horyzon/ajustes.json", R"({"reabrir":true})");
    Motor m = nuevo();
    evento(m, R"({"WorkspacesChanged":{"workspaces":[{"id":1,"idx":1,"name":null,"output":"winit","is_active":true,"is_focused":true}]}})");
    evento(m, R"({"WindowsChanged":{"windows":[]}})");
    evento(m, R"({"WindowOpenedOrChanged":{"window":{"id":2,"title":"A","app_id":"x","pid":1,"workspace_id":1,"is_focused":true,"layout":{"pos_in_scrolling_layout":[1,1],"window_size":[942,1010],"tile_pos_in_workspace_view":[12,58]}}}})");
    for (const char *p : {R"({"hace":"buscar","texto":"x"})", R"({"hace":"abrir","id":"x"})", R"({"hace":"ajustar","parche":{"efecto":"x"}})"}) m.pedido(p);
    m.avisar();
}
[[maybe_unused]] void cuentas(std::string_view t) { calcular(t); const Consulta c{std::string(t)}; for (const char *n : {"Programación", "a b c", ""}) c.puntaje({Texto(n), Texto(n), Texto(""), Texto(""), 0}); }
// Cuatro líneas: ventanas, espacios, monitores y la ventana activa, como las cuenta Hyprland.
[[maybe_unused]] void hyprland(std::string_view t) {
    std::vector<json> j;
    porLinea(t, [&](std::string_view l) { j.push_back(json::parse(l, nullptr, false)); });
    j.resize(4);
    try { Estado e; for (const auto &x : hyprland::eventos(j[0], j[1], j[2], j[3])) e.leer(x); (void)e.resumen().dump(-1, ' ', false, json::error_handler_t::replace); }
    catch (const std::exception &) {} // motor.cpp ataja esto y sigue
}
}

using Azar = std::mt19937;
void nodos(json &j, std::vector<json *> &r) { r.push_back(&j); if (j.is_structured()) for (auto &x : j) nodos(x, r); }
// Rompe el significado sin romper la forma: al azar, letra por letra, casi todo moriría en el lector de JSON.
bool retocar(std::string &linea, Azar &g) {
    const size_t i = linea.find_first_of("[{");
    json j = i == std::string::npos ? json() : json::parse(linea.begin() + std::ptrdiff_t(i), linea.end(), nullptr, false);
    if (!j.is_structured() || j.empty()) return false;
    static const json raros = json::array({nullptr, true, false, 0, 1, 2, 3, -1, 1ull << 40, INT64_MIN, UINT64_MAX, INT32_MAX, 1e308, -.5, "", "x", "\xff", "id", std::string(3000, 'a'), json::array(), json::object(), json::array({1, 1}), json::array({nullptr})});
    for (int v = 1 + int(g() % 3); v--;) {
        std::vector<json *> n; nodos(j, n);
        json &x = *n[g() % n.size()];
        switch (g() % 4) {
        case 0: if (x.is_object() && !x.empty()) { x.erase(std::next(x.begin(), long(g() % x.size()))); break; } [[fallthrough]];
        case 1: if (const json otro = *n[g() % n.size()]; &x != n[0]) x = otro; break;
        case 2: if (x.is_array() && !x.empty()) { const json otro = x[g() % x.size()]; x.push_back(otro); break; } [[fallthrough]];
        default: if (&x != n[0]) x = raros[g() % raros.size()];
        }
    }
    std::string s = j.dump(-1, ' ', false, json::error_handler_t::ignore);
    if (const auto h = s.find("\"hace\""); h != std::string::npos && h > 1 && j.contains("hace")) { const json que = j["hace"]; j.erase("hace"); s = "{\"hace\":" + que.dump(-1, ' ', false, json::error_handler_t::ignore) + (j.empty() ? "}" : "," + j.dump(-1, ' ', false, json::error_handler_t::ignore).substr(1)); } // "hace" va primero: así se reconoce un pedido
    linea.replace(i, std::string::npos, s);
    return true;
}
}

#ifndef DIFUSO_REPASO
extern "C" size_t LLVMFuzzerMutate(uint8_t *d, size_t n, size_t tope);
#else
static size_t LLVMFuzzerMutate(uint8_t *d, size_t n, size_t) { static Azar g(7); for (int v = 1 + int(g() % 4); n && v--;) d[g() % n] = uint8_t(g()); return n; }
#endif
extern "C" size_t LLVMFuzzerCustomMutator(uint8_t *d, size_t n, size_t tope, unsigned semilla) {
    Azar g(semilla);
    if (g() % 4 == 0) return LLVMFuzzerMutate(d, n, tope);
    std::vector<std::string> l;
    porLinea({reinterpret_cast<char *>(d), n}, [&](std::string_view x) { l.emplace_back(x); });
    if (l.empty()) return LLVMFuzzerMutate(d, n, tope);
    const size_t k = g() % l.size(), otra = g() % l.size();
    bool hecho = true;
    switch (g() % 6) {
    case 0: l.erase(l.begin() + long(k)); break;
    case 1: { const std::string x = l[k]; l.insert(l.begin() + long(otra), x); break; }
    case 2: std::swap(l[k], l[otra]); break;
    default: hecho = retocar(l[k], g);
    }
    std::string s;
    for (const auto &x : l) s += (s.empty() ? "" : "\n") + x;
    if (!hecho || s.size() > tope) return LLVMFuzzerMutate(d, n, tope);
    std::ranges::copy(s, reinterpret_cast<char *>(d));
    return s.size();
}
extern "C" int LLVMFuzzerTestOneInput(const uint8_t *d, size_t n) { casa(); prueba::DIFUSO({reinterpret_cast<const char *>(d), n}); return 0; }

#ifdef DIFUSO_REPASO
int main(int n, char **v) {
    if (const int nada = open("/dev/null", O_WRONLY); nada >= 0) { dup2(nada, STDOUT_FILENO); close(nada); } // por ahí habla el motor
    constexpr size_t tope = 1 << 16;
    const int vueltas = std::atoi(entorno("HORYZON_MUTACIONES", "150").c_str());
    int cuantos = 0;
    for (int i = 1; i < n; ++i) for (const auto &a : fs::directory_iterator(v[i])) {
        std::ifstream f(a.path(), std::ios::binary);
        std::vector<uint8_t> b((std::istreambuf_iterator<char>(f)), {});
        LLVMFuzzerTestOneInput(b.data(), b.size()); ++cuantos;
        for (int k = 0; k < vueltas; ++k) { auto c = b; c.resize(tope); size_t t = b.size(); for (int z = 0; z <= k % 4; ++z) t = LLVMFuzzerCustomMutator(c.data(), t, tope, unsigned(k * 7 + z)); LLVMFuzzerTestOneInput(c.data(), t); }
    }
    return cuantos == 0; // sin ejemplos no probó nada
}
#endif
