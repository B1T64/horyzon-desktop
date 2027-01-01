// SPDX-License-Identifier: GPL-3.0-only
// IDEA de Vitals y Resources. Propio: habla directo con el núcleo y con NVML, sin abrir nvidia-smi.
#include "equipo/sistema.hpp"
#include <algorithm>
#include <csignal>
#include <dlfcn.h>
#include <filesystem>
#include <fstream>
#include <set>
#include <sstream>
#include <sys/stat.h>
#include <unistd.h>

namespace horyzon {
namespace {
struct Proceso { std::string nombre; unsigned long long cpu = 0; double mb = 0; };
// "stat" pone el nombre entre paréntesis y puede tener espacios: se corta en el último ")".
bool leerProceso(int pid, Proceso &p, bool memoria) {
    const std::string c = "/proc/" + std::to_string(pid);
    struct stat st{};
    if (stat(c.c_str(), &st) || st.st_uid != getuid()) return false;
    std::string l;
    if (std::ifstream f(c + "/stat"); !std::getline(f, l)) return false;
    const auto a = l.find('('), b = l.rfind(')');
    if (a == l.npos || b == l.npos || b < a) return false;
    p.nombre = l.substr(a + 1, b - a - 1);
    std::istringstream r(l.substr(b + 2));
    std::string x;
    for (int i = 0; i < 11 && r >> x; ++i) {}
    unsigned long long u = 0, s = 0;
    r >> u >> s;
    p.cpu = u + s;
    if (memoria) { double t, todo = 0, junto = 0; std::ifstream m(c + "/statm"); m >> t >> todo >> junto; p.mb = std::max(0., todo - junto) * double(sysconf(_SC_PAGESIZE)) / 1048576; }
    return true;
}
bool propio(const std::string &n) { // del escritorio: cerrarlo sería cerrar todo
    static const std::set<std::string> propios{"niri", "Hyprland", "horyzon", "quickshell", ".quickshell-wra", "systemd", "pipewire", "pipewire-pulse", "wireplumber", "dbus-daemon", "dbus-broker", "Xwayland", "xwayland-satell", "gnome-shell", "bash", "iniciar"};
    return propios.contains(n);
}
double ocupa(int pid) { // MB que se liberan al cerrarlo, también lo que ya fue a parar al disco
    std::ifstream f("/proc/" + std::to_string(pid) + "/status");
    double kb = 0;
    for (std::string l; std::getline(f, l);) if (l.starts_with("RssAnon:") || l.starts_with("VmSwap:")) kb += std::strtod(l.c_str() + l.find(':') + 1, nullptr);
    return kb / 1024;
}
}
Sistema::Sistema() {
    std::error_code e;
    for (const auto &d : std::filesystem::directory_iterator("/sys/class/hwmon", e)) {
        std::string n; std::ifstream(d.path() / "name") >> n;
        if (n == "k10temp" || n == "coretemp" || n == "zenpower") sensor_ = d.path() / "temp1_input";
    }
    if ((nvml_ = dlopen("libnvidia-ml.so.1", RTLD_LAZY))) {
        const auto iniciar = reinterpret_cast<int (*)()>(dlsym(nvml_, "nvmlInit_v2"));
        const auto placa = reinterpret_cast<int (*)(unsigned, void **)>(dlsym(nvml_, "nvmlDeviceGetHandleByIndex_v2"));
        temperatura_ = reinterpret_cast<decltype(temperatura_)>(dlsym(nvml_, "nvmlDeviceGetTemperature"));
        uso_ = reinterpret_cast<decltype(uso_)>(dlsym(nvml_, "nvmlDeviceGetUtilizationRates"));
        if (!iniciar || !placa || iniciar() || placa(0, &placa_)) placa_ = nullptr;
    }
    medir();
}
Sistema::~Sistema() {
    if (!nvml_) return;
    if (const auto f = reinterpret_cast<int (*)()>(dlsym(nvml_, "nvmlShutdown"))) f();
    dlclose(nvml_);
}

nlohmann::json Sistema::medir() {
    nlohmann::json r{{"tipo", "sistema"}};
    std::string p; unsigned long long v[8]{}, t = 0;
    if (std::ifstream f("/proc/stat"); f >> p) for (auto &x : v) { f >> x; t += x; }
    const auto l = v[3] + v[4];
    r["cpu"] = t > total_ ? double((t - total_) - (l - libre_)) / double(t - total_) : 0.;
    total_ = t; libre_ = l;
    double todo = 1, queda = 0; std::ifstream m("/proc/meminfo");
    for (std::string k, u; m >> k;) { double x; m >> x; std::getline(m, u); if (k == "MemTotal:") todo = x; if (k == "MemAvailable:") { queda = x; break; } }
    r["memoria"] = 1 - queda / todo; r["memoriaGB"] = (todo - queda) / 1048576;
    double c = 0; if (!sensor_.empty() && std::ifstream(sensor_) >> c) r["temp"] = c / 1000;
    unsigned g = 0, u[2]{};
    if (placa_ && temperatura_ && !temperatura_(placa_, 0, &g)) r["tempPlaca"] = g;
    if (placa_ && uso_ && !uso_(placa_, u)) r["placa"] = u[0] / 100.;
    return r;
}

void Sistema::red(nlohmann::json &r, double seg) {
    unsigned long long baja = 0, sube = 0;
    std::ifstream f("/proc/net/dev");
    for (std::string l; std::getline(f, l);) {
        const auto d = l.find(':');
        if (d == l.npos) continue;
        std::istringstream n(l.substr(0, d)), v(l.substr(d + 1));
        std::string placa; n >> placa;
        std::error_code e;
        if (!std::filesystem::exists("/sys/class/net/" + placa + "/device", e)) continue; // solo placas de verdad: ni lo, ni docker, ni vpn
        unsigned long long x[9]{};
        for (auto &y : x) v >> y;
        baja += x[0]; sube += x[8];
    }
    r["baja"] = seg > 0 && baja >= baja_ ? double(baja - baja_) / seg : 0.;
    r["sube"] = seg > 0 && sube >= sube_ ? double(sube - sube_) / seg : 0.;
    baja_ = baja; sube_ = sube;
}

// IDEA de Astra Monitor, TopHat y del monitor de Plasma. Los procesos de un mismo programa van juntos: "brave" es uno, no treinta.
void Sistema::programas(nlohmann::json &r, double seg) {
    struct Grupo { double cpu = 0, mb = 0; std::vector<int> pids; };
    std::map<std::string, Grupo> grupos;
    std::map<int, Medida> nuevo;
    const double tics = double(sysconf(_SC_CLK_TCK)) * double(sysconf(_SC_NPROCESSORS_ONLN));
    std::error_code e;
    for (const auto &d : std::filesystem::directory_iterator("/proc", e)) {
        const int pid = int(std::strtol(d.path().filename().c_str(), nullptr, 10));
        Proceso p;
        if (pid <= 0 || !leerProceso(pid, p, true)) continue;
        nuevo[pid] = {p.cpu};
        auto &g = grupos[p.nombre];
        if (const auto a = antes_.find(pid); seg > 0 && a != antes_.end() && p.cpu >= a->second.cpu) g.cpu += double(p.cpu - a->second.cpu) / tics / seg;
        g.mb += p.mb;
        g.pids.push_back(pid);
    }
    antes_ = std::move(nuevo);
    std::vector<std::pair<std::string, Grupo>> l(grupos.begin(), grupos.end());
    // Pesa lo que más molesta: 1 % de procesador vale como 60 MB.
    std::ranges::partial_sort(l, l.begin() + std::min<size_t>(6, l.size()), [](const auto &a, const auto &b) { return a.second.cpu * 6000 + a.second.mb > b.second.cpu * 6000 + b.second.mb; });
    l.resize(std::min<size_t>(6, l.size()));
    r["programas"] = nlohmann::json::array();
    for (const auto &[n, g] : l) r["programas"].push_back({{"nombre", n}, {"cpu", g.cpu}, {"mb", g.mb}, {"procesos", g.pids}, {"cerrable", !propio(n)}});
}

nlohmann::json Sistema::detalle() {
    const auto ahora = std::chrono::steady_clock::now();
    double seg = std::chrono::duration<double>(ahora - cuando_).count(); // desde la medida anterior; 0 si no hay con qué comparar
    if (!cuando_.time_since_epoch().count() || seg >= 10) seg = 0;
    cuando_ = ahora;
    nlohmann::json r;
    red(r, seg);
    programas(r, seg);
    return r;
}

nlohmann::json Sistema::masPesado() {
    struct Grupo { double mb = 0; std::vector<int> pids; };
    std::map<std::string, Grupo> grupos;
    std::error_code e;
    for (const auto &d : std::filesystem::directory_iterator("/proc", e)) {
        const int pid = int(std::strtol(d.path().filename().c_str(), nullptr, 10));
        Proceso p;
        if (pid <= 0 || !leerProceso(pid, p, false) || propio(p.nombre)) continue;
        auto &g = grupos[p.nombre];
        g.mb += ocupa(pid);
        g.pids.push_back(pid);
    }
    const auto m = std::ranges::max_element(grupos, {}, [](const auto &x) { return x.second.mb; });
    if (m == grupos.end()) return nullptr;
    return {{"nombre", m->first}, {"mb", m->second.mb}, {"procesos", m->second.pids}};
}

int Sistema::cerrar(const std::string &programa, const std::vector<int> &pids, bool fuerte) {
    int n = 0;
    for (const int pid : pids) {
        Proceso p; // el número pudo pasar a otro programa: tiene que seguir siendo el mismo, y del usuario
        if (pid > 1 && pid != getpid() && leerProceso(pid, p, false) && p.nombre == programa && !kill(pid, fuerte ? SIGKILL : SIGTERM)) ++n;
    }
    return n;
}
}
