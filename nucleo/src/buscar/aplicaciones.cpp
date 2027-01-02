// SPDX-License-Identifier: GPL-3.0-only
// IDEA de caelestia (Models/appdb.cpp, GPL-3.0): ordenar por frecuencia. MEJORADO: el uso viejo pesa menos
// (se reduce a la mitad cada 14 días), sin SQLite y sin volver a ordenar todo en cada consulta.
#include "buscar/aplicaciones.hpp"
#include "base/texto.hpp"
#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <ctime>
#include <fstream>
#include <libintl.h>
#include <sstream>
#include <tuple>
#include <unordered_set>

namespace fs = std::filesystem;
namespace horyzon {
namespace {
constexpr double dia = 86400, mediaVida = 14 * dia; // en segundos
constexpr double puntosDeGnome = 30; // lo que recibe la más usada en GNOME: en pocos días manda el uso nuevo
constexpr double casiNada = 1e-9;    // para no dividir por cero si no se usó ninguna
constexpr size_t letrasDelNucleo = 15, letrasParaAdivinar = 4; // Linux corta ahí el nombre de un proceso; con menos de 4, muchas empiezan igual
double envejecer(double puntos, long long cuando, long long ahora) { return puntos * std::exp2(-double(std::max(0LL, ahora - cuando)) / mediaVida); }
std::string sinFinal(std::string s, std::string_view f) { if (s.ends_with(f)) s.resize(s.size() - f.size()); return s; }

// Los códigos con % de un .desktop. Los de archivos y direcciones no van: acá se abre sin ninguno. false = no agregó nada.
bool codigo(char k, const std::string &nombre, const std::string &icono, std::vector<std::string> &r, std::string &a) {
    if (k == '%') a += '%';
    else if (k == 'c') a += nombre;
    else if (k == 'i' && !icono.empty()) { r.push_back("--icon"); a += icono; }
    else return false;
    return true;
}
}

std::vector<std::string> separarExec(const std::string &e, const std::string &nombre, const std::string &icono) {
    std::vector<std::string> r;
    std::string a;
    bool hay = false, comillas = false;
    for (size_t i = 0; i < e.size(); ++i) {
        const char c = e[i];
        if (comillas) {
            if (c == '\\' && i + 1 < e.size()) a += e[++i];
            else if (c == '"') comillas = false;
            else a += c;
        } else if (c == '"') comillas = hay = true;
        else if (c == ' ') { if (hay) r.push_back(std::move(a)); a.clear(); hay = false; }
        else if (c == '%' && i + 1 < e.size()) { if (codigo(e[++i], nombre, icono, r, a)) hay = true; }
        else { a += c; hay = true; }
    }
    if (hay) r.push_back(std::move(a));
    // Las de flatpak envuelven el archivo en @@ @@: sin archivo no van.
    std::erase_if(r, [](const std::string &x) { return x == "@@" || x == "@@u"; });
    return r;
}

std::vector<fs::path> Aplicaciones::carpetasDelSistema() {
    std::vector<fs::path> r;
    const char *casa = std::getenv("HOME"), *d = std::getenv("XDG_DATA_HOME"), *ds = std::getenv("XDG_DATA_DIRS");
    if (d && *d) r.emplace_back(fs::path(d) / "applications");
    else if (casa) r.emplace_back(fs::path(casa) / ".local/share/applications");
    std::istringstream s(ds && *ds ? ds : "/usr/local/share:/usr/share");
    for (std::string x; std::getline(s, x, ':');) if (!x.empty()) r.emplace_back(fs::path(x) / "applications");
    // Aunque la sesión no las declare, flatpak y snap dejan ahí sus aplicaciones.
    if (casa) r.emplace_back(fs::path(casa) / ".local/share/flatpak/exports/share/applications");
    r.emplace_back("/var/lib/flatpak/exports/share/applications");
    r.emplace_back("/var/lib/snapd/desktop/applications");
    std::vector<fs::path> unicas;
    for (auto &p : r) if (std::ranges::find(unicas, p.lexically_normal()) == unicas.end()) unicas.push_back(p.lexically_normal());
    return unicas;
}

Aplicaciones::Aplicaciones(std::vector<fs::path> carpetas, fs::path uso, std::string idioma)
    : carpetas_(std::move(carpetas)), uso_(std::move(uso)), idioma_(std::move(idioma)) {
    std::ifstream f(uso_);
    for (std::string l; std::getline(f, l);) {
        std::istringstream s(l);
        Uso u; std::string id;
        if (s >> u.puntos >> u.cuando && std::getline(s >> std::ws, id) && std::isfinite(u.puntos)) usos_[id] = u;
    }
    actualizar();
}

bool Aplicaciones::actualizar() {
    std::vector<fs::file_time_type> f;
    std::error_code e;
    for (const auto &c : carpetas_) { auto t = fs::last_write_time(c, e); f.push_back(e ? fs::file_time_type::min() : t); }
    if (f == fechas_) return false;
    fechas_ = std::move(f);
    apps_.clear(); indice_.clear(); ventana_.clear();
    std::unordered_set<std::string> vistas;
    for (const auto &c : carpetas_) {
        for (fs::recursive_directory_iterator i(c, fs::directory_options::skip_permission_denied, e), fin; !e && i != fin; i.increment(e)) {
            if (i->path().extension() != ".desktop") continue;
            std::string id = i->path().lexically_relative(c).string();
            std::ranges::replace(id, '/', '-');
            id = sinFinal(id, ".desktop");
            if (vistas.insert(id).second) leer(i->path(), id); // la primera carpeta tapa a las demás
        }
        e.clear();
    }
    for (size_t i = 0; i < apps_.size(); ++i) {
        indice_[apps_[i].id] = i;
        ventana_.try_emplace(normalizar(apps_[i].id), i);
    }
    for (size_t i = 0; i < apps_.size(); ++i) if (!apps_[i].clase.empty()) ventana_.try_emplace(normalizar(apps_[i].clase), i);
    pesar();
    return true;
}

namespace {
bool esSi(const std::string &v) { return v == "true" || v == "1"; }
struct Lanzador { // un .desktop: de cada dato repetido vale el último; esconderlo, con una vez alcanza
    std::unordered_map<std::string, std::string> datos;
    bool escondido = false;
    std::string idioma; // "[es]"

    Lanzador(const fs::path &archivo, const std::string &i) : idioma("[" + i + "]") {
        std::ifstream f(archivo);
        bool dentro = false;
        for (std::string l; std::getline(f, l);) {
            if (!l.empty() && l.back() == '\r') l.pop_back();
            if (!l.starts_with('[')) { if (dentro) anotar(l); continue; }
            if (dentro) break;
            dentro = l == "[Desktop Entry]";
        }
    }
    void anotar(const std::string &l) {
        const size_t p = l.find('=');
        if (p == std::string::npos || l[0] == '#') return;
        std::string k = l.substr(0, p);
        while (!k.empty() && k.back() == ' ') k.pop_back();
        if (k.ends_with(']') && !k.ends_with(idioma)) return; // los demás idiomas no se guardan
        std::string v = l.substr(std::min(l.find_first_not_of(' ', p + 1), l.size()));
        if (k == "NoDisplay" || k == "Hidden") escondido = escondido || esSi(v);
        if (k == "OnlyShowIn") escondido = escondido || !(";" + v + ";").contains(";GNOME;");
        datos[std::move(k)] = std::move(v);
    }
    std::string dato(const std::string &k) const { const auto i = datos.find(k); return i == datos.end() ? "" : i->second; }
    // Vacío si no hay. Los programas de Ubuntu traen el texto solo en inglés y dicen en qué catálogo de gettext está el resto:
    // IDEA de GLib (gkeyfile.c, LGPL-2.1-or-later), que mira estas mismas tres claves y también prefiere lo que diga el archivo.
    std::string traduccion(const std::string &k) const {
        if (auto v = dato(k + idioma); !v.empty()) return v;
        const std::string original = dato(k);
        if (original.empty()) return ""; // al texto vacío, gettext contesta con los datos del catálogo
        for (const char *clave : {"X-GNOME-Gettext-Domain", "X-Ubuntu-Gettext-Domain", "X-Debian-Gettext-Domain"}) {
            const std::string catalogo = dato(clave);
            if (catalogo.empty()) continue;
            bind_textdomain_codeset(catalogo.c_str(), "UTF-8");
            const char *v = dgettext(catalogo.c_str(), original.c_str());
            return v == original ? "" : v;
        }
        return "";
    }
    std::string traducido(const std::string &k) const { const auto v = traduccion(k); return v.empty() ? dato(k) : v; }
};
}

void Aplicaciones::leer(const fs::path &archivo, const std::string &id) {
    const Lanzador l(archivo, idioma_);
    Aplicacion a;
    a.id = id;
    a.icono = l.dato("Icon");
    const std::string exec = l.dato("Exec");
    if (l.dato("Type") != "Application" || l.escondido || exec.empty()) return; // antes de traducir: de los escondidos no hace falta abrir el catálogo
    a.nombre = l.traducido("Name");
    if (a.nombre.empty()) return;
    a.comando = separarExec(exec, a.nombre, a.icono);
    if (a.comando.empty()) return;
    a.clase = l.dato("StartupWMClass");
    a.terminal = esSi(l.dato("Terminal"));
    a.tipo = tipoDe(l.dato("Categories"));
    a.juego = a.tipo == "Juegos";
    const std::string generico = l.traducido("GenericName"), nombre = l.dato("Name");
    a.detalle = !generico.empty() && generico != a.nombre ? generico : l.traducido("Comment");
    a.ficha.nombre = Texto(a.nombre);
    a.ficha.generico = Texto(generico);
    a.ficha.claves = Texto(l.traduccion("Keywords") + ";" + l.dato("Keywords") + (nombre != a.nombre ? ";" + nombre : "")); // también por el nombre en inglés
    a.ficha.id = Texto(id);
    apps_.push_back(std::move(a));
}

std::string tipoDe(const std::string &categorias) {
    const std::string c = ";" + categorias + ";";
    const auto hay = [&](std::initializer_list<const char *> l) { return std::ranges::any_of(l, [&](const char *x) { return c.contains(";" + std::string(x) + ";"); }); };
    if (hay({"Game"})) return "Juegos";
    if (hay({"Development", "IDE", "TerminalEmulator"})) return "Programar";
    if (hay({"AudioVideo", "Audio", "Video", "Graphics", "Player"})) return "Multimedia";
    if (hay({"Network", "WebBrowser", "InstantMessaging", "Chat", "Email"}) && !hay({"System", "Settings"})) return "Internet";
    return "Varios";
}

void Aplicaciones::pesar() {
    const long long ahora = std::time(nullptr);
    double mayor = casiNada;
    for (auto &a : apps_) {
        const auto u = usos_.find(a.id);
        a.ficha.uso = u == usos_.end() ? 0 : std::log1p(envejecer(u->second.puntos, u->second.cuando, ahora));
        mayor = std::max(mayor, a.ficha.uso);
    }
    for (auto &a : apps_) a.ficha.uso /= mayor;
}

void Aplicaciones::usar(const std::string &id) {
    const long long ahora = std::time(nullptr);
    auto &u = usos_[id];
    u = {envejecer(u.puntos, u.cuando, ahora) + 1, ahora};
    pesar(); guardar();
}

void Aplicaciones::importarGnome(const fs::path &estado) {
    if (!usos_.empty()) return;
    std::ifstream f(estado);
    const auto atributo = [](const std::string &l, std::string_view n) {
        const size_t p = l.find(std::string(n) + "=\"");
        if (p == std::string::npos) return std::string();
        const size_t i = p + n.size() + 2;
        return l.substr(i, l.find('"', i) - i);
    };
    double mayor = 0;
    for (std::string l; std::getline(f, l);) {
        const std::string id = sinFinal(atributo(l, "application id"), ".desktop");
        const double p = std::strtod(atributo(l, "score").c_str(), nullptr);
        if (!id.empty() && p > 0) { usos_[id] = {p, std::time(nullptr)}; mayor = std::max(mayor, p); }
    }
    for (auto &[k, u] : usos_) u.puntos *= puntosDeGnome / mayor;
    pesar();
    if (!usos_.empty()) guardar();
}

void Aplicaciones::guardar() const {
    std::error_code e;
    fs::create_directories(uso_.parent_path(), e);
    const fs::path nuevo = uso_.string() + ".nuevo";
    { std::ofstream f(nuevo); for (const auto &[id, u] : usos_) f << u.puntos << ' ' << u.cuando << ' ' << id << '\n'; if (!f) return; }
    fs::rename(nuevo, uso_, e);
}

const Aplicacion *Aplicaciones::porId(const std::string &id) const {
    const auto i = indice_.find(id);
    return i == indice_.end() ? nullptr : &apps_[i->second];
}
const Aplicacion *Aplicaciones::porVentana(const std::string &appId) const {
    const auto i = ventana_.find(normalizar(appId));
    return i == ventana_.end() ? nullptr : &apps_[i->second];
}

// El núcleo de Linux corta los nombres en 15 letras, y a veces el comando agrega algo: "brave" es brave-browser-stable.
const Aplicacion *Aplicaciones::porProceso(const std::string &nombre) const {
    if (const auto *a = porVentana(nombre)) return a;
    if (nombre.size() < letrasParaAdivinar) return nullptr;
    const Aplicacion *parecida = nullptr;
    for (const auto &a : apps_) {
        if (a.comando.empty()) continue;
        const std::string c = std::filesystem::path(a.comando[0]).filename().string();
        if (c == nombre) return &a;
        if (!parecida && c.starts_with(nombre) && (nombre.size() >= letrasDelNucleo || c[nombre.size()] == '-')) parecida = &a;
    }
    return parecida;
}

std::vector<const Aplicacion *> Aplicaciones::buscar(std::string_view texto, size_t maximo) const {
    const Consulta c(texto);
    std::vector<std::pair<double, const Aplicacion *>> v;
    for (const auto &a : apps_) if (const double p = c.puntaje(a.ficha); p > 0) v.emplace_back(p, &a);
    const size_t n = std::min(maximo, v.size());
    std::ranges::partial_sort(v, v.begin() + n, [](const auto &a, const auto &b) { return a.first != b.first ? a.first > b.first : a.second->nombre < b.second->nombre; });
    std::vector<const Aplicacion *> r;
    r.reserve(n);
    for (size_t i = 0; i < n; ++i) r.push_back(v[i].second);
    return r;
}

std::vector<const Aplicacion *> Aplicaciones::porNombre() const {
    std::vector<const Aplicacion *> r;
    r.reserve(apps_.size());
    for (const auto &a : apps_) r.push_back(&a);
    std::ranges::sort(r, {}, [](const Aplicacion *a) { return std::tie(a->ficha.nombre.t, a->id); }); // sin mayúsculas ni acentos: "Ámbar" va con la A
    return r;
}
}
