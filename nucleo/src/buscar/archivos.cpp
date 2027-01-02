// SPDX-License-Identifier: GPL-3.0-only
#include "buscar/archivos.hpp"
#include "base/archivos.hpp"
#include <algorithm>
#include <array>
#include <fcntl.h>
#include <malloc.h>
#include <nlohmann/json.hpp>
#include <unistd.h>

namespace horyzon {
namespace fs = std::filesystem;
using namespace std::chrono_literals;
namespace {
constexpr size_t archivosMaximos = 60'000; // se recorre por niveles: al llegar al tope quedan los más cercanos
constexpr int carpetasAdentro = 7;
constexpr auto vigencia = 2min;            // abrirlo de nuevo antes no vuelve a recorrer
constexpr std::string_view local = "file://";
// Entre dos que coinciden igual: primero la carpeta, y después lo que está más cerca. Son menos que cualquier diferencia de puntaje que importe.
constexpr double porCarpeta = .02, porLetraDeRuta = 1e-4;
}

std::vector<Archivo> recorrer(const fs::path &raiz, size_t tope, int hondo, const std::stop_token &parar) {
    // Carpetas que solo tienen cosas generadas: nadie las busca y son miles de archivos.
    static constexpr std::array generadas{"node_modules", "target", "build", "dist", "venv", "__pycache__", "vendor", "obj", "snap"};
    std::vector<Archivo> r;
    std::vector<fs::path> nivel{raiz};
    for (int h = 0; h < hondo && !nivel.empty(); ++h) { // por niveles: si se llega al tope, queda lo más cercano
        std::vector<fs::path> abajo;
        for (const auto &c : nivel) {
            std::error_code e;
            const std::string carpeta = c.string();
            for (fs::directory_iterator i(c, fs::directory_options::skip_permission_denied, e), fin; !e && i != fin; i.increment(e)) {
                if (parar.stop_requested() || r.size() >= tope) return r;
                std::string n = i->path().filename();
                if (n.starts_with(".")) continue;
                std::error_code e2;
                const bool dir = i->is_directory(e2) && !i->is_symlink(e2);
                if (dir && std::ranges::find(generadas, n) != generadas.end()) continue;
                if (dir) abajo.push_back(i->path());
                r.push_back({std::move(n), carpeta, dir});
            }
        }
        nivel = std::move(abajo);
    }
    return r;
}

static std::string sinPorcentajes(std::string_view s) {
    constexpr int hexadecimal = 16;
    std::string r;
    for (size_t i = 0; i < s.size(); ++i)
        if (s[i] == '%' && i + 2 < s.size() && std::isxdigit((unsigned char)s[i + 1]) && std::isxdigit((unsigned char)s[i + 2])) { r += char(std::stoi(std::string(s.substr(i + 1, 2)), nullptr, hexadecimal)); i += 2; }
        else r += s[i];
    return r;
}

std::vector<Proyecto> proyectosDeCode(const fs::path &donde) {
    std::vector<std::pair<fs::file_time_type, Proyecto>> v;
    std::error_code e;
    for (fs::directory_iterator i(donde, e), fin; !e && i != fin; i.increment(e)) {
        const auto j = nlohmann::json::parse(leerArchivo(i->path() / "workspace.json").value_or(""), nullptr, false);
        if (!j.is_object() || !j.contains("folder") || !j["folder"].is_string()) continue;
        const std::string u = j["folder"];
        if (!u.starts_with(local)) continue;
        const std::string ruta = sinPorcentajes(std::string_view(u).substr(local.size()));
        std::error_code e2;
        if (!fs::is_directory(ruta, e2)) continue;
        const std::string n = fs::path(ruta).filename();
        v.push_back({fs::last_write_time(i->path(), e2), {n, ruta, {Texto(n), Texto(""), Texto("proyecto code"), Texto(""), 0}}});
    }
    std::ranges::sort(v, std::greater{}, &decltype(v)::value_type::first);
    std::vector<Proyecto> r;
    for (auto &[t, p] : v) if (std::ranges::find(r, p.ruta, &Proyecto::ruta) == r.end()) r.push_back(std::move(p));
    return r;
}

Archivos::Archivos(fs::path casa) : casa_(std::move(casa)) { if (pipe2(tubo_, O_CLOEXEC | O_NONBLOCK)) tubo_[0] = tubo_[1] = -1; }
Archivos::~Archivos() { hilo_ = {}; for (int f : tubo_) if (f >= 0) close(f); }

void Archivos::refrescar() {
    if (cuando_ != std::chrono::steady_clock::time_point{} && std::chrono::steady_clock::now() - cuando_ < vigencia) return;
    cuando_ = std::chrono::steady_clock::now();
    proyectos_ = proyectosDeCode(casa_ / ".config/Code/User/workspaceStorage");
    hilo_ = std::jthread([this](const std::stop_token &p) { auto l = recorrer(casa_, archivosMaximos, carpetasAdentro, p); { std::scoped_lock k(llave_); if (p.stop_requested()) return; lista_ = std::move(l); } if (write(tubo_[1], "x", 1) < 0) {} });
}
void Archivos::soltar() {
    if (cuando_ == std::chrono::steady_clock::time_point{}) return;
    hilo_ = {};
    { std::scoped_lock k(llave_); std::vector<Archivo>().swap(lista_); }
    proyectos_.clear();
    cuando_ = {};
    malloc_trim(0);
}

std::vector<Archivo> Archivos::buscar(const Consulta &c, size_t maximo) {
    std::vector<std::pair<double, const Archivo *>> v;
    std::scoped_lock k(llave_);
    Ficha f;
    for (const auto &a : lista_) {
        f.nombre = Texto(a.nombre); // sin tolerar errores: entre miles de nombres, todo se parece
        if (const double p = c.puntaje(f); p >= sinErrores) v.push_back({p + (a.esCarpeta ? porCarpeta : 0) - a.carpeta.size() * porLetraDeRuta, &a});
    }
    const size_t n = std::min(maximo, v.size());
    std::partial_sort(v.begin(), v.begin() + n, v.end(), [](auto &a, auto &b) { return a.first > b.first; });
    std::vector<Archivo> r;
    r.reserve(n);
    for (size_t i = 0; i < n; ++i) r.push_back(*v[i].second);
    return r;
}
std::vector<Proyecto> Archivos::proyectos(const Consulta &c, size_t maximo) const {
    std::vector<Proyecto> r;
    for (const auto &p : proyectos_) if (r.size() < maximo && c.puntaje(p.ficha) > 0) r.push_back(p);
    return r;
}
}
