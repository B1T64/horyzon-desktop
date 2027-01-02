// SPDX-License-Identifier: GPL-3.0-only
// El encierro y los topes de verdad: necesita bwrap y el systemd de una sesión, así que no corre en un contenedor.
#include "complementos/complementos.hpp"
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <poll.h>
#include <unistd.h>

using namespace horyzon;
using namespace std::chrono_literals;
namespace fs = std::filesystem;
namespace {
int fallas = 0;
fs::path carpeta;
// Lo que dice una pieza encerrada con este guion, hasta que termina o se cansa de esperar.
std::string dice(const std::string &guion, std::chrono::seconds tope = 15s) {
    const auto f = carpeta / "pieza";
    std::ofstream(f) << "#!/bin/sh\n" << guion << "\n";
    fs::permissions(f, fs::perms::owner_all);
    const Proceso p(Complementos::encerrada(carpeta, "pieza"));
    std::string r;
    for (const auto hasta = std::chrono::steady_clock::now() + tope; std::chrono::steady_clock::now() < hasta;) {
        pollfd x{p.salida(), POLLIN, 0};
        char b[4096];
        if (poll(&x, 1, 100) <= 0) continue;
        const ssize_t n = read(p.salida(), b, sizeof b);
        if (n <= 0) break;
        r.append(b, size_t(n));
    }
    while (!r.empty() && r.back() == '\n') r.pop_back();
    return r;
}
void ver(const char *que, const std::string &dijo, const std::string &esperaba) {
    const bool bien = dijo == esperaba;
    fallas += !bien;
    std::printf("%s %s: «%s»%s\n", bien ? "bien " : "MAL  ", que, dijo.c_str(), bien ? "" : (" (esperaba «" + esperaba + "»)").c_str());
}
}

int main() {
    carpeta = fs::current_path() / ("encierro-" + std::to_string(getpid()));
    fs::create_directory(carpeta);
    ver("corre", dice("echo hola"), "hola");
    ver("no ve carpetas personales", dice("ls -d /home /root /run /var /tmp 2>/dev/null; ls /etc 2>/dev/null | grep -v '^alternatives$'; echo fin"), "fin");
    ver("no le llega nada del entorno", dice("env | grep -v '^PWD=\\|^_=\\|^SHLVL=\\|^OLDPWD='; echo fin"), "fin");
    ver("no ve a los demás programas", dice("for p in /proc/[0-9]*; do read n < $p/comm; echo $n; done"), "bwrap\npieza"); // ella y quien la encierra
    ver("no tiene red", dice("tail -n +3 /proc/net/dev | grep -v lo: ; cat /proc/net/route | tail -n +2; echo fin"), "fin");
    ver("no puede escribir en su carpeta", dice("(echo x > /pieza/x) 2>/dev/null && echo pudo || echo no"), "no");
    ver("no puede armar otro encierro", dice("unshare -Ur true 2>/dev/null && echo pudo || echo no"), "no");
    ver("no hereda archivos abiertos", dice("ls /proc/self/fd | wc -l"), "4"); // entrada, salida, errores y el de ls
    for (const std::string l : {"python3 -c", "lua -e"}) // los topes alcanzan para abrirlos; el que no está instalado se saltea
        if (fs::exists("/usr/bin/" + l.substr(0, l.find(' ')))) ver(("anda " + l).c_str(), dice(l + " 'print(\"hola\")'"), "hola");
    ver("20 MB sí", dice("x=$(head -c 20000000 /dev/zero | tr '\\0' a); echo ${#x}"), "20000000");
    ver("200 MB no", dice("x=$(head -c 200000000 /dev/zero | tr '\\0' a); echo ${#x}"), "");
    ver("5 procesos sí", dice("for i in $(seq 5); do sleep 1 & done 2>/dev/null; echo vivo"), "vivo");
    ver("no más de 16 procesos", dice("for i in $(seq 40); do sleep 3 & done 2>/dev/null; echo vivo"), "");
    // Dando vueltas cuatro segundos de reloj, con un 5% le tocan unas 20 centésimas de procesador.
    const auto gasto = dice("read a _ < /proc/uptime; a=${a%.*}; b=$a; while [ $((b-a)) -lt 4 ]; do read b _ < /proc/uptime; b=${b%.*}; done; read _ _ _ _ _ _ _ _ _ _ _ _ _ u s _ < /proc/$$/stat; [ $((u+s)) -lt 40 ] && echo poco || echo $((u+s))", 20s);
    ver("no pasa del 5% del procesador", gasto, "poco");
    fs::remove_all(carpeta);
    std::printf("fallas: %d\n%s\n", fallas, fallas ? "ERROR" : "LISTO");
    return fallas != 0;
}
